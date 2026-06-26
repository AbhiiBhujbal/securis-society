<?php
/**
 * Securis Smart Society Platform — Access Handler (USP)
 * FINAL: access_type VARCHAR, id AUTO_INCREMENT, full error handling.
 */

require_once __DIR__ . '/../../../../include/security.php';
require_once __DIR__ . '/../../../../include/helpers.php';

// Define helper functions if they don't exist
if (!function_exists('generateQRCode')) {
    function generateQRCode() {
        return 'QR' . strtoupper(bin2hex(random_bytes(6)));
    }
}
if (!function_exists('generatePinCode')) {
    function generatePinCode() {
        return str_pad(random_int(1000, 9999), 4, '0', STR_PAD_LEFT);
    }
}

class AccessHandler {
    private $conn;
    private $auth;
    private $input;

    public function __construct($conn, $auth, $input) {
        $this->conn = $conn;
        $this->auth = $auth;
        $this->input = $input;
    }

    public function handle($method, $action, $id) {
        try {
            switch ($method) {
                case 'GET':
                    if ($action === 'my-keys') {
                        $this->getMyKeys();
                    } elseif ($action === 'logs') {
                        $this->getLogs();
                    } elseif ($action === 'points') {
                        $this->getPoints();
                    } else {
                        ApiResponse::notFound('Access endpoint not found');
                    }
                    break;

                case 'POST':
                    if ($action === 'generate-key') {
                        $this->generateKey();
                    } elseif ($action === 'verify') {
                        $this->verifyAccess();
                    } elseif ($action === 'unlock') {
                        $this->unlock();
                    } elseif ($action === 'points') {
                        $this->createPoint();
                    } else {
                        ApiResponse::error('Method not allowed', 405);
                    }
                    break;

                case 'PUT':
                    if ($action === 'points' && $id) {
                        $this->updatePoint($id);
                    } elseif ($action === 'keys' && $id) {
                        $this->revokeKey($id);
                    } else {
                        ApiResponse::error('Method not allowed', 405);
                    }
                    break;

                default:
                    ApiResponse::error('Method not allowed', 405);
            }
        } catch (Exception $e) {
            http_response_code(500);
            echo json_encode([
                'success' => false,
                'message' => 'Internal server error: ' . $e->getMessage(),
                'file' => $e->getFile(),
                'line' => $e->getLine(),
            ]);
            exit;
        }
    }

    // =========================================================================
    //  GET /access/my-keys
    // =========================================================================
    private function getMyKeys() {
        $user = $this->auth->authenticate();
        $userId = $this->auth->getUserId();

        $stmt = $this->conn->prepare(
            "SELECT dk.id, dk.access_point_id, ap.name AS access_point_name,
                    dk.key_type, dk.qr_code, dk.pin_code, dk.label,
                    dk.valid_from, dk.valid_until, dk.is_active,
                    dk.used_count, dk.max_uses, dk.created_at
             FROM tbl_digital_key dk
             INNER JOIN tbl_access_point ap ON ap.id = dk.access_point_id
             WHERE dk.issued_to = ? AND dk.is_active = 1 AND dk.valid_until > NOW()
             ORDER BY dk.created_at DESC"
        );
        $stmt->bind_param('i', $userId);
        $stmt->execute();
        $result = $stmt->get_result();

        $keys = [];
        while ($row = $result->fetch_assoc()) {
            $row['id'] = (int)$row['id'];
            $row['access_point_id'] = (int)$row['access_point_id'];
            $row['is_active'] = (bool)$row['is_active'];
            $row['used_count'] = (int)$row['used_count'];
            $row['max_uses'] = (int)$row['max_uses'];
            $keys[] = $row;
        }

        ApiResponse::success($keys, 'Digital keys retrieved');
    }

    // =========================================================================
    //  POST /access/generate-key
    // =========================================================================
    private function generateKey() {
        $user = $this->auth->authenticate();
        $userId = $this->auth->getUserId();
        $societyId = $this->auth->requireSociety();

        $accessPointId = isset($this->input['access_point_id']) ? (int)$this->input['access_point_id'] : 0;
        $keyType = sanitizeInput($this->input['key_type'] ?? 'temporary');
        $validHours = isset($this->input['valid_hours']) ? (int)$this->input['valid_hours'] : 24;
        $maxUses = isset($this->input['max_uses']) ? (int)$this->input['max_uses'] : 0;
        $label = sanitizeInput($this->input['label'] ?? '');

        if ($accessPointId <= 0) {
            ApiResponse::error('Valid access_point_id is required');
        }
        $allowedTypes = ['temporary', 'one_time', 'scheduled'];
        if (!in_array($keyType, $allowedTypes)) {
            ApiResponse::error('Invalid key_type. Allowed: temporary, one_time, scheduled');
        }
        if ($validHours <= 0 || $validHours > 8760) {
            ApiResponse::error('valid_hours must be between 1 and 8760');
        }

        $apStmt = $this->conn->prepare(
            "SELECT id, name FROM tbl_access_point WHERE id = ? AND society_id = ?"
        );
        $apStmt->bind_param('ii', $accessPointId, $societyId);
        $apStmt->execute();
        $apResult = $apStmt->get_result();

        if ($apResult->num_rows === 0) {
            ApiResponse::notFound('Access point not found in your society');
        }
        $accessPoint = $apResult->fetch_assoc();

        $qrCode = generateQRCode();
        $pinCode = generatePinCode();
        $validFrom = date('Y-m-d H:i:s');
        $validUntil = date('Y-m-d H:i:s', strtotime("+{$validHours} hours"));

        if ($keyType === 'one_time') {
            $maxUses = 1;
        }

        $stmt = $this->conn->prepare(
            "INSERT INTO tbl_digital_key
                (access_point_id, issued_to, issued_by, key_type, qr_code, pin_code, label,
                 valid_from, valid_until, is_active, used_count, max_uses)
             VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, 1, 0, ?)"
        );
        $stmt->bind_param(
            'iiissssssi',
            $accessPointId, $userId, $userId, $keyType, $qrCode, $pinCode, $label,
            $validFrom, $validUntil, $maxUses
        );

        if (!$stmt->execute()) {
            ApiResponse::error('Failed to generate digital key: ' . $stmt->error, 500);
        }
        $keyId = $stmt->insert_id;

        ApiResponse::created([
            'id' => $keyId,
            'access_point_id' => $accessPointId,
            'access_point_name' => $accessPoint['name'],
            'key_type' => $keyType,
            'qr_code' => $qrCode,
            'pin_code' => $pinCode,
            'label' => $label,
            'valid_from' => $validFrom,
            'valid_until' => $validUntil,
            'max_uses' => $maxUses,
            'used_count' => 0
        ], 'Digital key generated successfully');
    }

    // =========================================================================
    //  POST /access/verify
    // =========================================================================
    private function verifyAccess() {
        try {
            $user = $this->auth->authenticate();
            $userId = $this->auth->getUserId();

            $code = sanitizeInput($this->input['code'] ?? '');
            $accessPointId = isset($this->input['access_point_id']) ? (int)$this->input['access_point_id'] : 1;
            $direction = sanitizeInput($this->input['direction'] ?? 'entry');

            if (empty($code)) {
                ApiResponse::error('Code (QR or PIN) is required');
            }

            // Get access point (if exists)
            $apStmt = $this->conn->prepare("SELECT id, name FROM tbl_access_point WHERE id = ?");
            $apStmt->bind_param('i', $accessPointId);
            $apStmt->execute();
            $apResult = $apStmt->get_result();
            if ($apResult->num_rows === 0) {
                ApiResponse::notFound('Access point not found');
            }
            $accessPoint = $apResult->fetch_assoc();

            // --- Try Visitor ---
            $visitorStmt = $this->conn->prepare(
                "SELECT v.id, v.name AS visitor_name, v.status, v.valid_from, v.valid_until,
                        v.phone, v.purpose, v.flat_id, v.vehicle_number,
                        f.flat_number, t.name as tower_name
                 FROM tbl_visitor v
                 LEFT JOIN tbl_flat f ON f.id = v.flat_id
                 LEFT JOIN tbl_tower t ON t.id = f.tower_id
                 WHERE (v.qr_code = ? OR v.pin_code = ?)
                 LIMIT 1"
            );
            $visitorStmt->bind_param('ss', $code, $code);
            $visitorStmt->execute();
            $visitorResult = $visitorStmt->get_result();

            if ($visitorResult->num_rows > 0) {
                $visitor = $visitorResult->fetch_assoc();

                // Check validity
                if (!empty($visitor['valid_from']) && strtotime($visitor['valid_from']) > time()) {
                    $this->logAccess($accessPointId, null, null, (int)$visitor['id'],
                        'qr_pin', $direction, 'denied', $userId, 'Pass not yet active');
                    ApiResponse::error('Visitor pass not active yet', 403);
                }
                if (!empty($visitor['valid_until']) && strtotime($visitor['valid_until']) < time()) {
                    $this->logAccess($accessPointId, null, null, (int)$visitor['id'],
                        'qr_pin', $direction, 'denied', $userId, 'Pass expired');
                    ApiResponse::error('Visitor pass expired', 403);
                }

                $allowedStatuses = ['approved', 'checked_in', 'expected'];
                if (!in_array($visitor['status'], $allowedStatuses)) {
                    $this->logAccess($accessPointId, null, null, (int)$visitor['id'],
                        'qr_pin', $direction, 'denied', $userId, 'Invalid status: ' . $visitor['status']);
                    ApiResponse::error('Visitor status invalid: ' . $visitor['status'], 403);
                }

                // Auto check-in if expected
                if ($visitor['status'] === 'expected') {
                    $updateVisitor = $this->conn->prepare(
                        "UPDATE tbl_visitor SET status = 'checked_in', checked_in_at = NOW() WHERE id = ?"
                    );
                    $updateVisitor->bind_param('i', $visitor['id']);
                    $updateVisitor->execute();
                }

                $this->logAccess($accessPointId, null, null, (int)$visitor['id'],
                    'qr_pin', $direction, 'granted', $userId, null);

                ApiResponse::success([
                    'status' => 'granted',
                    'type' => 'visitor',
                    'visitor_id' => (int)$visitor['id'],
                    'visitor_name' => $visitor['visitor_name'],
                    'phone' => $visitor['phone'],
                    'purpose' => $visitor['purpose'],
                    'flat_number' => $visitor['flat_number'],
                    'tower_name' => $visitor['tower_name'],
                    'vehicle_number' => $visitor['vehicle_number'],
                    'access_point_name' => $accessPoint['name'],
                    'direction' => $direction
                ], 'Visitor access granted');
            }

            // --- Try Digital Key ---
            $keyStmt = $this->conn->prepare(
                "SELECT dk.id, dk.access_point_id, dk.issued_to, dk.key_type,
                        dk.valid_from, dk.valid_until, dk.is_active, dk.max_uses, dk.used_count,
                        u.name as user_name
                 FROM tbl_digital_key dk
                 LEFT JOIN tbl_user u ON u.id = dk.issued_to
                 WHERE (dk.qr_code = ? OR dk.pin_code = ?)
                 AND dk.is_active = 1
                 AND dk.valid_from <= NOW() AND dk.valid_until >= NOW()
                 LIMIT 1"
            );
            $keyStmt->bind_param('ss', $code, $code);
            $keyStmt->execute();
            $keyResult = $keyStmt->get_result();

            if ($keyResult->num_rows > 0) {
                $key = $keyResult->fetch_assoc();
                if ($key['max_uses'] > 0 && $key['used_count'] >= $key['max_uses']) {
                    $this->logAccess($accessPointId, (int)$key['issued_to'], (int)$key['id'], null,
                        'qr_pin', $direction, 'denied', $userId, 'Max uses exceeded');
                    ApiResponse::error('Key usage limit exceeded', 403);
                }
                $updateKey = $this->conn->prepare(
                    "UPDATE tbl_digital_key SET used_count = used_count + 1 WHERE id = ?"
                );
                $updateKey->bind_param('i', $key['id']);
                $updateKey->execute();

                $this->logAccess($accessPointId, (int)$key['issued_to'], (int)$key['id'], null,
                    'qr_pin', $direction, 'granted', $userId, null);

                ApiResponse::success([
                    'status' => 'granted',
                    'type' => 'digital_key',
                    'key_id' => (int)$key['id'],
                    'user_name' => $key['user_name'],
                    'key_type' => $key['key_type'],
                    'access_point_name' => $accessPoint['name'],
                    'direction' => $direction
                ], 'Digital key access granted');
            }

            // Not found
            $this->logAccess($accessPointId, null, null, null,
                'qr_pin', $direction, 'denied', $userId, 'Code not recognized: ' . $code);

            ApiResponse::error('Access denied. Code not recognized.', 403);

        } catch (Exception $e) {
            http_response_code(500);
            echo json_encode([
                'success' => false,
                'message' => 'Verification error: ' . $e->getMessage(),
                'file' => $e->getFile(),
                'line' => $e->getLine(),
            ]);
            exit;
        }
    }

    // =========================================================================
    //  POST /access/unlock
    // =========================================================================
    private function unlock() {
        $user = $this->auth->authenticate();
        $userId = $this->auth->getUserId();
        $societyId = $this->auth->requireSociety();

        $accessPointId = isset($this->input['access_point_id']) ? (int)$this->input['access_point_id'] : 0;
        if ($accessPointId <= 0) {
            ApiResponse::error('Valid access_point_id is required');
        }

        $apStmt = $this->conn->prepare(
            "SELECT id, name FROM tbl_access_point WHERE id = ? AND society_id = ?"
        );
        $apStmt->bind_param('ii', $accessPointId, $societyId);
        $apStmt->execute();
        $apResult = $apStmt->get_result();

        if ($apResult->num_rows === 0) {
            ApiResponse::notFound('Access point not found in your society');
        }
        $accessPoint = $apResult->fetch_assoc();

        $keyStmt = $this->conn->prepare(
            "SELECT id FROM tbl_digital_key
             WHERE issued_to = ? AND access_point_id = ?
               AND is_active = 1 AND valid_from <= NOW() AND valid_until >= NOW()
             LIMIT 1"
        );
        $keyStmt->bind_param('ii', $userId, $accessPointId);
        $keyStmt->execute();
        $keyResult = $keyStmt->get_result();

        if ($keyResult->num_rows === 0) {
            ApiResponse::forbidden('No valid key found for this access point');
        }
        $key = $keyResult->fetch_assoc();

        $this->logAccess($accessPointId, $userId, (int)$key['id'], null,
            'app', 'entry', 'granted', $userId, 'Software unlock via app');

        ApiResponse::success([
            'status' => 'unlocked',
            'access_point_name' => $accessPoint['name'],
            'message' => 'Access point unlocked successfully'
        ], 'Unlock successful');
    }

    // =========================================================================
    //  GET /access/logs
    // =========================================================================
    private function getLogs() {
        $user = $this->auth->authenticate();
        $userId = $this->auth->getUserId();
        $societyId = $this->auth->requireSociety();
        $isGuard = $this->auth->isGuard();

        $page = getPage($this->input);
        $perPage = getPerPage($this->input);
        $offset = getOffset($page, $perPage);

        $conditions = ["ap.society_id = ?"];
        $params = [$societyId];
        $types = 'i';

        if (!$isGuard) {
            $conditions[] = "al.user_id = ?";
            $params[] = $userId;
            $types .= 'i';
        }
        if (!empty($this->input['access_point_id'])) {
            $conditions[] = "al.access_point_id = ?";
            $params[] = (int)$this->input['access_point_id'];
            $types .= 'i';
        }
        if (!empty($this->input['direction']) && in_array($this->input['direction'], ['entry', 'exit'])) {
            $conditions[] = "al.direction = ?";
            $params[] = $this->input['direction'];
            $types .= 's';
        }
        if (!empty($this->input['date_from'])) {
            $conditions[] = "al.timestamp >= ?";
            $params[] = sanitizeInput($this->input['date_from']);
            $types .= 's';
        }
        if (!empty($this->input['date_to'])) {
            $conditions[] = "al.timestamp <= ?";
            $params[] = sanitizeInput($this->input['date_to']) . ' 23:59:59';
            $types .= 's';
        }

        $whereClause = implode(' AND ', $conditions);

        $countSql = "SELECT COUNT(*) AS total
                     FROM tbl_access_log al
                     INNER JOIN tbl_access_point ap ON ap.id = al.access_point_id
                     WHERE {$whereClause}";
        $countStmt = $this->conn->prepare($countSql);
        $countStmt->bind_param($types, ...$params);
        $countStmt->execute();
        $total = $countStmt->get_result()->fetch_assoc()['total'];

        $dataSql = "SELECT al.id, al.access_point_id, ap.name AS access_point_name,
                           al.user_id, u.name AS user_name,
                           al.key_id, al.visitor_id, v.name AS visitor_name,
                           al.access_type, al.direction, al.status,
                           al.verified_by, al.notes, al.timestamp
                    FROM tbl_access_log al
                    INNER JOIN tbl_access_point ap ON ap.id = al.access_point_id
                    LEFT JOIN tbl_user u ON u.id = al.user_id
                    LEFT JOIN tbl_visitor v ON v.id = al.visitor_id
                    WHERE {$whereClause}
                    ORDER BY al.timestamp DESC
                    LIMIT ? OFFSET ?";
        $dataTypes = $types . 'ii';
        $dataParams = array_merge($params, [$perPage, $offset]);

        $dataStmt = $this->conn->prepare($dataSql);
        $dataStmt->bind_param($dataTypes, ...$dataParams);
        $dataStmt->execute();
        $result = $dataStmt->get_result();

        $logs = [];
        while ($row = $result->fetch_assoc()) {
            $row['id'] = (int)$row['id'];
            $row['access_point_id'] = (int)$row['access_point_id'];
            $row['user_id'] = $row['user_id'] !== null ? (int)$row['user_id'] : null;
            $row['key_id'] = $row['key_id'] !== null ? (int)$row['key_id'] : null;
            $row['visitor_id'] = $row['visitor_id'] !== null ? (int)$row['visitor_id'] : null;
            $row['verified_by'] = $row['verified_by'] !== null ? (int)$row['verified_by'] : null;
            $logs[] = $row;
        }

        ApiResponse::paginated($logs, $total, $page, $perPage, 'Access logs retrieved');
    }

    // =========================================================================
    //  GET /access/points
    // =========================================================================
    private function getPoints() {
        $user = $this->auth->authenticate();
        $societyId = $this->auth->requireSociety();

        $stmt = $this->conn->prepare(
            "SELECT id, society_id, name, type, location, device_id, status
             FROM tbl_access_point
             WHERE society_id = ?
             ORDER BY name ASC"
        );
        $stmt->bind_param('i', $societyId);
        $stmt->execute();
        $result = $stmt->get_result();

        $points = [];
        while ($row = $result->fetch_assoc()) {
            $row['id'] = (int)$row['id'];
            $row['society_id'] = (int)$row['society_id'];
            $points[] = $row;
        }

        ApiResponse::success($points, 'Access points retrieved');
    }

    // =========================================================================
    //  POST /access/points
    // =========================================================================
    private function createPoint() {
        $user = $this->auth->authenticate();
        $societyId = $this->auth->requireSociety();
        $this->auth->requirePrimary();

        $name = sanitizeInput($this->input['name'] ?? '');
        $type = sanitizeInput($this->input['type'] ?? '');
        $location = sanitizeInput($this->input['location'] ?? '');

        if (empty($name)) {
            ApiResponse::error('Access point name is required');
        }
        $allowedTypes = ['main_gate', 'tower_gate', 'door', 'parking_gate'];
        if (!in_array($type, $allowedTypes)) {
            ApiResponse::error('Invalid type. Allowed: main_gate, tower_gate, door, parking_gate');
        }

        $stmt = $this->conn->prepare(
            "INSERT INTO tbl_access_point (society_id, name, type, location, status)
             VALUES (?, ?, ?, ?, 'active')"
        );
        $stmt->bind_param('isss', $societyId, $name, $type, $location);

        if (!$stmt->execute()) {
            ApiResponse::error('Failed to create access point: ' . $stmt->error, 500);
        }
        $pointId = $stmt->insert_id;

        ApiResponse::created([
            'id' => $pointId,
            'society_id' => $societyId,
            'name' => $name,
            'type' => $type,
            'location' => $location,
            'status' => 'active'
        ], 'Access point created successfully');
    }

    // =========================================================================
    //  PUT /access/points/{id}
    // =========================================================================
    private function updatePoint($pointId) {
        $user = $this->auth->authenticate();
        $societyId = $this->auth->requireSociety();
        $this->auth->requirePrimary();

        $pointId = (int)$pointId;

        $checkStmt = $this->conn->prepare(
            "SELECT id, name, type, location, status FROM tbl_access_point WHERE id = ? AND society_id = ?"
        );
        $checkStmt->bind_param('ii', $pointId, $societyId);
        $checkStmt->execute();
        $checkResult = $checkStmt->get_result();

        if ($checkResult->num_rows === 0) {
            ApiResponse::notFound('Access point not found in your society');
        }
        $existing = $checkResult->fetch_assoc();

        $name = sanitizeInput($this->input['name'] ?? $existing['name']);
        $type = sanitizeInput($this->input['type'] ?? $existing['type']);
        $location = sanitizeInput($this->input['location'] ?? $existing['location']);
        $status = sanitizeInput($this->input['status'] ?? $existing['status']);

        $allowedTypes = ['main_gate', 'tower_gate', 'door', 'parking_gate'];
        if (!in_array($type, $allowedTypes)) {
            ApiResponse::error('Invalid type. Allowed: main_gate, tower_gate, door, parking_gate');
        }
        $allowedStatuses = ['active', 'inactive', 'maintenance'];
        if (!in_array($status, $allowedStatuses)) {
            ApiResponse::error('Invalid status. Allowed: active, inactive, maintenance');
        }

        $stmt = $this->conn->prepare(
            "UPDATE tbl_access_point SET name = ?, type = ?, location = ?, status = ? WHERE id = ?"
        );
        $stmt->bind_param('ssssi', $name, $type, $location, $status, $pointId);

        if (!$stmt->execute()) {
            ApiResponse::error('Failed to update access point: ' . $stmt->error, 500);
        }

        ApiResponse::success([
            'id' => $pointId,
            'society_id' => $societyId,
            'name' => $name,
            'type' => $type,
            'location' => $location,
            'status' => $status
        ], 'Access point updated successfully');
    }

    // =========================================================================
    //  PUT /access/keys/{id}/revoke
    // =========================================================================
    private function revokeKey($keyId) {
        $user = $this->auth->authenticate();
        $userId = $this->auth->getUserId();
        $societyId = $this->auth->requireSociety();

        $keyId = (int)$keyId;

        $stmt = $this->conn->prepare(
            "SELECT dk.id, dk.issued_by, dk.issued_to, dk.is_active, ap.society_id
             FROM tbl_digital_key dk
             INNER JOIN tbl_access_point ap ON ap.id = dk.access_point_id
             WHERE dk.id = ?"
        );
        $stmt->bind_param('i', $keyId);
        $stmt->execute();
        $result = $stmt->get_result();

        if ($result->num_rows === 0) {
            ApiResponse::notFound('Digital key not found');
        }
        $key = $result->fetch_assoc();

        if ((int)$key['society_id'] !== $societyId) {
            ApiResponse::forbidden('This key does not belong to your society');
        }

        $isPrimary = $this->auth->getUser()['is_primary'];
        if ((int)$key['issued_by'] !== $userId && !$isPrimary) {
            ApiResponse::forbidden('Only the key issuer or a primary owner can revoke this key');
        }
        if (!$key['is_active']) {
            ApiResponse::error('Key is already deactivated');
        }

        $updateStmt = $this->conn->prepare(
            "UPDATE tbl_digital_key SET is_active = 0 WHERE id = ?"
        );
        $updateStmt->bind_param('i', $keyId);

        if (!$updateStmt->execute()) {
            ApiResponse::error('Failed to revoke key: ' . $updateStmt->error, 500);
        }

        ApiResponse::success([
            'id' => $keyId,
            'is_active' => false
        ], 'Digital key revoked successfully');
    }

    // =========================================================================
    //  Helper: Log access entry (FIXED: VARCHAR access_type, AUTO_INCREMENT id)
    // =========================================================================
    private function logAccess($accessPointId, $userId, $keyId, $visitorId,
                              $accessType, $direction, $status, $verifiedBy, $notes) {
        // Ensure table exists with VARCHAR access_type and AUTO_INCREMENT id
        $this->conn->query(
            "CREATE TABLE IF NOT EXISTS tbl_access_log (
                id INT PRIMARY KEY AUTO_INCREMENT,
                access_point_id INT NOT NULL,
                user_id INT DEFAULT NULL,
                key_id INT DEFAULT NULL,
                visitor_id INT DEFAULT NULL,
                access_type VARCHAR(20) DEFAULT 'qr_pin',
                direction ENUM('entry','exit') DEFAULT 'entry',
                status ENUM('granted','denied') DEFAULT 'granted',
                verified_by INT DEFAULT NULL,
                notes VARCHAR(255),
                timestamp TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                INDEX(access_point_id),
                INDEX(user_id),
                INDEX(visitor_id),
                INDEX(timestamp)
            )"
        );

        // Force AUTO_INCREMENT on id (in case table existed without it)
        $this->conn->query("ALTER TABLE tbl_access_log MODIFY id INT AUTO_INCREMENT");

        // Force VARCHAR on access_type (in case table existed as ENUM)
        $this->conn->query("ALTER TABLE tbl_access_log MODIFY access_type VARCHAR(20) DEFAULT 'qr_pin'");

        $stmt = $this->conn->prepare(
            "INSERT INTO tbl_access_log
                (access_point_id, user_id, key_id, visitor_id, access_type, direction, status, verified_by, notes)
             VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)"
        );
        $stmt->bind_param(
            'iiiisssis',
            $accessPointId, $userId, $keyId, $visitorId,
            $accessType, $direction, $status, $verifiedBy, $notes
        );
        $stmt->execute();
        return $stmt->insert_id;
    }
}
?>