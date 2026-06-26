<?php
/**
 * Visitor Handler – No bind_param, uses escaped values with sprintf
 * Works without AUTO_INCREMENT – manual ID generation via MAX(id)+1
 */

ini_set('display_errors', 1);
ini_set('display_startup_errors', 1);
error_reporting(E_ALL);
ini_set('log_errors', 1);
ini_set('error_log', __DIR__ . '/visitor_errors.log');

require_once __DIR__ . '/../../../../include/security.php';

// ---------- Fallback helpers ----------
if (file_exists(__DIR__ . '/../../../../include/helpers.php')) {
    require_once __DIR__ . '/../../../../include/helpers.php';
} else {
    if (!function_exists('getPage')) {
        function getPage($input) { return isset($input['page']) ? (int)$input['page'] : 1; }
    }
    if (!function_exists('getPerPage')) {
        function getPerPage($input) { return isset($input['per_page']) ? (int)$input['per_page'] : 15; }
    }
    if (!function_exists('getOffset')) {
        function getOffset($page, $perPage) { return ($page - 1) * $perPage; }
    }
    if (!function_exists('sanitizeInput')) {
        function sanitizeInput($input) { return htmlspecialchars(strip_tags(trim($input)), ENT_QUOTES, 'UTF-8'); }
    }
    if (!function_exists('validatePhone')) {
        function validatePhone($phone) { return preg_match('/^[0-9]{10}$/', $phone); }
    }
}

// ---------- ApiResponse ----------
if (!class_exists('ApiResponse')) {
    class ApiResponse {
        public static function error($msg, $code = 500, $extra = null) {
            http_response_code($code);
            echo json_encode(['success' => false, 'message' => $msg, 'extra' => $extra, 'timestamp' => date('c')]);
            exit;
        }
        public static function success($data, $msg = 'Success', $code = 200) {
            http_response_code($code);
            echo json_encode(['success' => true, 'message' => $msg, 'data' => $data, 'timestamp' => date('c')]);
            exit;
        }
        public static function created($data, $msg = 'Created') { self::success($data, $msg, 201); }
        public static function notFound($msg = 'Not found') { self::error($msg, 404); }
        public static function unauthorized($msg = 'Unauthorized') { self::error($msg, 401); }
        public static function forbidden($msg = 'Forbidden') { self::error($msg, 403); }
        public static function internalError($msg = 'Internal error') { self::error($msg, 500); }
        public static function paginated($data, $total, $page, $perPage, $message = 'Success') {
            http_response_code(200);
            echo json_encode([
                'success' => true,
                'message' => $message,
                'data' => $data,
                'pagination' => [
                    'total' => (int)$total,
                    'per_page' => (int)$perPage,
                    'current_page' => (int)$page,
                    'last_page' => ceil($total / $perPage)
                ],
                'timestamp' => date('c')
            ]);
            exit;
        }
    }
} else {
    if (!method_exists('ApiResponse', 'paginated')) {
        class VisitorApiResponse extends ApiResponse {
            public static function paginated($data, $total, $page, $perPage, $message = 'Success') {
                http_response_code(200);
                echo json_encode([
                    'success' => true,
                    'message' => $message,
                    'data' => $data,
                    'pagination' => [
                        'total' => (int)$total,
                        'per_page' => (int)$perPage,
                        'current_page' => (int)$page,
                        'last_page' => ceil($total / $perPage)
                    ],
                    'timestamp' => date('c')
                ]);
                exit;
            }
        }
    }
}

// ---------- Main Handler ----------
class VisitorHandler {
    private $conn;
    private $auth;
    private $input;

    public function __construct($conn, $auth, $input) {
        $this->conn = $conn;
        $this->auth = $auth;
        $this->input = $input;
    }

    private function uploadFile($file, $folder = 'visitors') {
        if (function_exists('uploadFile')) return uploadFile($file, $folder);
        $uploadDir = $_SERVER['DOCUMENT_ROOT'] . '/community/uploads/' . $folder . '/';
        if (!file_exists($uploadDir)) mkdir($uploadDir, 0777, true);
        $ext = pathinfo($file['name'], PATHINFO_EXTENSION);
        $fileName = uniqid() . '.' . $ext;
        $targetPath = $uploadDir . $fileName;
        if (move_uploaded_file($file['tmp_name'], $targetPath)) {
            return ['path' => '/community/uploads/' . $folder . '/' . $fileName, 'name' => $fileName];
        }
        return ['error' => 'Failed to upload file'];
    }

    public function handle($method, $action, $id) {
        error_log("VisitorHandler: method=$method, action=$action, id=$id");

        switch ($method) {
            case 'GET':
                if ($action === 'blacklist') $this->listBlacklist();
                elseif ($action === 'staff-entries') $this->listStaffEntries();
                elseif ($action === 'logs') $this->getVisitorLogs();
                elseif ($action === 'analytics') $this->getAnalytics();
                elseif ($action === 'pending') $this->getPendingVisitors();
                elseif ($id && !$action) $this->getVisitorDetail($id);
                elseif (!$action && !$id) $this->listVisitors();
                else ApiResponse::notFound('Visitor endpoint not found');
                break;

            case 'POST':
                if (stripos($action, 'register') !== false) {
                    $this->preRegister();
                } elseif ($action === 'walk-in') {
                    $this->walkIn();
                } elseif ($action === 'blacklist') {
                    $this->addToBlacklist();
                } elseif ($action === 'staff-entry') {
                    $this->logStaffEntry();
                } else {
                    ApiResponse::error('Method not allowed', 405);
                }
                break;

            case 'PUT':
                if ($id && $action === 'approve') $this->approveVisitor($id);
                elseif ($id && $action === 'reject') $this->rejectVisitor($id);
                elseif ($id && $action === 'checkin') $this->checkInVisitor($id);
                elseif ($id && $action === 'checkout') $this->checkOutVisitor($id);
                elseif ($action === 'staff-entry' && $id) {
                    $requestUri = parse_url($_SERVER['REQUEST_URI'], PHP_URL_PATH);
                    if (preg_match('/\/staff-entry\/\d+\/checkout\/?$/', $requestUri)) $this->checkOutStaff($id);
                    else ApiResponse::notFound('Visitor endpoint not found');
                } else {
                    ApiResponse::error('Method not allowed', 405);
                }
                break;

            case 'DELETE':
                if ($action === 'blacklist' && $id) $this->removeFromBlacklist($id);
                else ApiResponse::error('Method not allowed', 405);
                break;

            default:
                ApiResponse::error('Method not allowed', 405);
        }
    }

    // ---------- Pending Visitors ----------
    private function getPendingVisitors() {
        $user = $this->auth->authenticate();
        $flatId = $this->auth->getFlatId();
        if (empty($flatId)) { ApiResponse::success([], 'No pending visitors'); return; }
        $stmt = $this->conn->prepare(
            "SELECT v.id, v.name, v.phone, v.purpose, v.visitor_type, v.vehicle_number, 
                    v.valid_from, v.valid_until, v.status, v.created_at,
                    f.flat_number, t.name as tower_name
             FROM tbl_visitor v
             LEFT JOIN tbl_flat f ON f.id = v.flat_id
             LEFT JOIN tbl_tower t ON t.id = f.tower_id
             WHERE v.flat_id = ? AND v.status = 'expected'
             ORDER BY v.created_at DESC"
        );
        $stmt->bind_param('i', $flatId);
        $stmt->execute();
        $result = $stmt->get_result();
        $visitors = [];
        while ($row = $result->fetch_assoc()) { $row['id'] = (int)$row['id']; $visitors[] = $row; }
        ApiResponse::success($visitors, 'Pending visitors retrieved');
    }

    // ---------- PRE-REGISTER – NO bind_param ----------
    private function preRegister() {
        try {
            $user = $this->auth->authenticate();
            $societyId = $this->auth->requireSociety();
            $userId = $this->auth->getUserId();
            $flatId = $this->auth->getFlatId();

            if (!$flatId) ApiResponse::error('No flat assigned to this user', 400);

            $name = trim($this->input['name'] ?? '');
            $phone = trim($this->input['phone'] ?? '');
            $purpose = trim($this->input['purpose'] ?? '');
            $vehicleNumber = trim($this->input['vehicle_number'] ?? '');
            $visitorType = $this->input['visitor_type'] ?? 'guest';
            $validFrom = $this->input['valid_from'] ?? date('Y-m-d H:i:s');
            $validUntil = $this->input['valid_until'] ?? '';
            $validHours = isset($this->input['valid_hours']) ? (int)$this->input['valid_hours'] : 0;

            if (empty($name)) ApiResponse::error('Visitor name is required', 400);
            if (empty($phone) || !preg_match('/^[0-9]{10}$/', $phone)) ApiResponse::error('Valid 10-digit phone number is required', 400);

            $allowedTypes = ['guest', 'delivery', 'staff', 'vendor', 'cab'];
            if (!in_array($visitorType, $allowedTypes)) ApiResponse::error('Invalid visitor type. Allowed: ' . implode(', ', $allowedTypes), 400);

            if (empty($validUntil) && $validHours > 0) {
                $validUntil = date('Y-m-d H:i:s', strtotime($validFrom) + ($validHours * 3600));
            }
            if (empty($validUntil)) $validUntil = date('Y-m-d H:i:s', strtotime($validFrom) + 86400);

            // Blacklist check
            $blStmt = $this->conn->prepare("SELECT id FROM tbl_visitor_blacklist WHERE society_id = ? AND phone = ?");
            $blStmt->bind_param('is', $societyId, $phone);
            $blStmt->execute();
            if ($blStmt->get_result()->num_rows > 0) ApiResponse::error('This person has been blacklisted', 403);

            // Optional photo upload
            $photo = null;
            if (isset($_FILES['photo']) && $_FILES['photo']['error'] === UPLOAD_ERR_OK) {
                $upload = $this->uploadFile($_FILES['photo'], 'visitors');
                if (isset($upload['path'])) $photo = $upload['path'];
            }

            $qrCode = $this->generateRandomString(16);
            $pinCode = rand(1000, 9999);
            $preRegistered = 1;
            $status = 'expected';

            // ---------- MANUAL ID (no AUTO_INCREMENT) ----------
            $this->conn->begin_transaction();

            try {
                $maxStmt = $this->conn->query("SELECT MAX(id) AS max_id FROM tbl_visitor");
                $row = $maxStmt->fetch_assoc();
                $newId = ($row['max_id'] ?? 0) + 1;

                // 🔥 Build query with escaped values – NO bind_param
                $esc = function($str) {
                    return $this->conn->real_escape_string($str);
                };

                $sql = sprintf(
                    "INSERT INTO tbl_visitor
                     (id, society_id, flat_id, name, phone, purpose, vehicle_number, visitor_type,
                      photo, pre_registered, qr_code, pin_code,
                      valid_from, valid_until, status, created_by)
                     VALUES (%d, %d, %d, '%s', '%s', '%s', '%s', '%s',
                             %s, %d, '%s', '%s',
                             '%s', '%s', '%s', %d)",
                    $newId,
                    $societyId,
                    $flatId,
                    $esc($name),
                    $esc($phone),
                    $esc($purpose),
                    $esc($vehicleNumber),
                    $esc($visitorType),
                    $photo !== null ? "'" . $esc($photo) . "'" : "NULL",
                    $preRegistered,
                    $esc($qrCode),
                    $esc($pinCode),
                    $esc($validFrom),
                    $esc($validUntil),
                    $esc($status),
                    $userId
                );

                if (!$this->conn->query($sql)) {
                    throw new Exception('Insert failed: ' . $this->conn->error);
                }

                $this->conn->commit();

                ApiResponse::created([
                    'id' => $newId,
                    'name' => $name,
                    'phone' => $phone,
                    'qr_code' => $qrCode,
                    'pin_code' => $pinCode,
                    'valid_from' => $validFrom,
                    'valid_until' => $validUntil,
                    'status' => $status
                ], 'Visitor pre-registered successfully');

            } catch (Exception $e) {
                $this->conn->rollback();
                throw $e;
            }

        } catch (Exception $e) {
            ApiResponse::error('Server error: ' . $e->getMessage(), 500);
        }
    }

    private function generateRandomString($length = 16) {
        return substr(str_shuffle('ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789'), 0, $length);
    }

    // ---------- LIST VISITORS ----------
    private function listVisitors() {
        $user = $this->auth->authenticate();
        $societyId = $this->auth->requireSociety();
        $flatId = $this->auth->getFlatId();
        $isGuard = $this->auth->isGuard();

        $page = getPage($this->input);
        $perPage = getPerPage($this->input);
        $offset = getOffset($page, $perPage);

        $statusFilter = sanitizeInput($this->input['status'] ?? '');
        $typeFilter = sanitizeInput($this->input['visitor_type'] ?? '');
        $dateFrom = sanitizeInput($this->input['date_from'] ?? '');
        $dateTo = sanitizeInput($this->input['date_to'] ?? '');

        $where = "WHERE v.society_id = ?";
        $params = [$societyId];
        $types = 'i';

        if (!empty($statusFilter)) {
            switch ($statusFilter) {
                case 'expected': $where .= " AND v.status = 'expected'"; break;
                case 'approved': $where .= " AND v.status = 'approved'"; break;
                case 'checked_in': $where .= " AND v.status = 'checked_in'"; break;
                case 'checked_out': $where .= " AND v.status = 'checked_out'"; break;
                case 'rejected': $where .= " AND v.status = 'rejected'"; break;
                case 'expired': $where .= " AND v.status = 'expired'"; break;
                case 'pending': $where .= " AND v.status = 'expected'"; break;
                default: $where .= " AND v.status = ?"; $params[] = $statusFilter; $types .= 's'; break;
            }
        } else {
            if ($isGuard) {
                $where .= " AND v.status IN ('expected', 'approved', 'checked_in')";
            } else {
                $where .= " AND v.flat_id = ?"; $params[] = $flatId; $types .= 'i';
                $where .= " AND v.status IN ('expected', 'approved', 'checked_in')";
            }
        }
        if (!$isGuard && !empty($statusFilter)) { $where .= " AND v.flat_id = ?"; $params[] = $flatId; $types .= 'i'; }
        if (!empty($typeFilter)) { $where .= " AND v.visitor_type = ?"; $params[] = $typeFilter; $types .= 's'; }
        if (!empty($dateFrom)) { $where .= " AND v.created_at >= ?"; $params[] = $dateFrom . ' 00:00:00'; $types .= 's'; }
        if (!empty($dateTo)) { $where .= " AND v.created_at <= ?"; $params[] = $dateTo . ' 23:59:59'; $types .= 's'; }

        $countStmt = $this->conn->prepare("SELECT COUNT(*) AS total FROM tbl_visitor v $where");
        $countStmt->bind_param($types, ...$params);
        $countStmt->execute();
        $total = $countStmt->get_result()->fetch_assoc()['total'];

        $fetchParams = array_merge($params, [$perPage, $offset]);
        $fetchTypes = $types . 'ii';

        $stmt = $this->conn->prepare(
            "SELECT v.id, v.society_id, v.flat_id, v.name, v.phone, v.purpose,
                    v.vehicle_number, v.visitor_type, v.photo, v.pre_registered,
                    v.qr_code, v.pin_code, v.valid_from, v.valid_until, v.status,
                    v.checked_in_at, v.checked_out_at, v.created_at,
                    f.flat_number, t.name AS tower_name
             FROM tbl_visitor v
             LEFT JOIN tbl_flat f ON f.id = v.flat_id
             LEFT JOIN tbl_tower t ON t.id = f.tower_id
             $where
             ORDER BY v.created_at DESC
             LIMIT ? OFFSET ?"
        );
        $stmt->bind_param($fetchTypes, ...$fetchParams);
        $stmt->execute();
        $result = $stmt->get_result();
        $visitors = [];
        while ($row = $result->fetch_assoc()) {
            $row['id'] = (int)$row['id'];
            $row['society_id'] = (int)$row['society_id'];
            $row['flat_id'] = $row['flat_id'] !== null ? (int)$row['flat_id'] : null;
            $row['pre_registered'] = (bool)$row['pre_registered'];
            $visitors[] = $row;
        }
        if (class_exists('VisitorApiResponse')) {
            VisitorApiResponse::paginated($visitors, $total, $page, $perPage, 'Visitors retrieved');
        } else {
            ApiResponse::paginated($visitors, $total, $page, $perPage, 'Visitors retrieved');
        }
    }

    // ---------- GET VISITOR DETAIL ----------
    private function getVisitorDetail($id) {
        $user = $this->auth->authenticate();
        $societyId = $this->auth->requireSociety();
        $stmt = $this->conn->prepare(
            "SELECT v.id, v.society_id, v.flat_id, v.name, v.phone, v.purpose,
                    v.vehicle_number, v.visitor_type, v.photo, v.pre_registered,
                    v.qr_code, v.pin_code, v.valid_from, v.valid_until, v.status,
                    v.approved_by, v.checked_in_at, v.checked_out_at,
                    v.created_by, v.created_at,
                    f.flat_number, t.name AS tower_name,
                    creator.name AS created_by_name,
                    approver.name AS approved_by_name
             FROM tbl_visitor v
             LEFT JOIN tbl_flat f ON f.id = v.flat_id
             LEFT JOIN tbl_tower t ON t.id = f.tower_id
             LEFT JOIN tbl_user creator ON creator.id = v.created_by
             LEFT JOIN tbl_user approver ON approver.id = v.approved_by
             WHERE v.id = ? AND v.society_id = ?"
        );
        $stmt->bind_param('ii', $id, $societyId);
        $stmt->execute();
        $result = $stmt->get_result();
        if ($result->num_rows === 0) ApiResponse::notFound('Visitor not found');
        $visitor = $result->fetch_assoc();
        $visitor['id'] = (int)$visitor['id'];
        $visitor['society_id'] = (int)$visitor['society_id'];
        $visitor['flat_id'] = $visitor['flat_id'] !== null ? (int)$visitor['flat_id'] : null;
        $visitor['pre_registered'] = (bool)$visitor['pre_registered'];
        ApiResponse::success($visitor, 'Visitor details retrieved');
    }

    // ---------- APPROVE / REJECT / WALK-IN / CHECK-IN / CHECK-OUT ----------
    private function approveVisitor($id) {
        $user = $this->auth->authenticate();
        $societyId = $this->auth->requireSociety();
        $userId = $this->auth->getUserId();
        $flatId = $this->auth->getFlatId();
        $visitor = $this->getVisitorRecord($id, $societyId);
        if ((int)$visitor['flat_id'] !== $flatId && !$this->auth->getUser()['is_primary']) ApiResponse::forbidden('Only the flat resident or primary owner can approve visitors');
        if ($visitor['status'] !== 'expected') ApiResponse::error('Only visitors with status "expected" can be approved');
        $qrCode = $visitor['qr_code'] ?: $this->generateRandomString(16);
        $pinCode = $visitor['pin_code'] ?: rand(1000, 9999);
        $stmt = $this->conn->prepare("UPDATE tbl_visitor SET status = 'approved', approved_by = ?, qr_code = ?, pin_code = ? WHERE id = ? AND society_id = ?");
        $stmt->bind_param('issii', $userId, $qrCode, $pinCode, $id, $societyId);
        if (!$stmt->execute()) ApiResponse::error('Failed to approve visitor', 500);
        ApiResponse::success(['id' => (int)$id, 'status' => 'approved', 'qr_code' => $qrCode, 'pin_code' => $pinCode], 'Visitor approved successfully');
    }

    private function rejectVisitor($id) {
        $user = $this->auth->authenticate();
        $societyId = $this->auth->requireSociety();
        $userId = $this->auth->getUserId();
        $flatId = $this->auth->getFlatId();
        $visitor = $this->getVisitorRecord($id, $societyId);
        if ((int)$visitor['flat_id'] !== $flatId && !$this->auth->getUser()['is_primary']) ApiResponse::forbidden('Only the flat resident or primary owner can reject visitors');
        if (!in_array($visitor['status'], ['expected', 'approved'])) ApiResponse::error('Only visitors with status "expected" or "approved" can be rejected');
        $stmt = $this->conn->prepare("UPDATE tbl_visitor SET status = 'rejected', approved_by = ? WHERE id = ? AND society_id = ?");
        $stmt->bind_param('iii', $userId, $id, $societyId);
        if (!$stmt->execute()) ApiResponse::error('Failed to reject visitor', 500);
        ApiResponse::success(['id' => (int)$id, 'status' => 'rejected'], 'Visitor rejected successfully');
    }

    private function walkIn() {
        $user = $this->auth->authenticate();
        $societyId = $this->auth->requireSociety();
        $userId = $this->auth->getUserId();
        if (!$this->auth->isGuard()) ApiResponse::forbidden('Only guards can register walk-in visitors');
        $name = sanitizeInput($this->input['name'] ?? '');
        $phone = sanitizeInput($this->input['phone'] ?? '');
        $purpose = sanitizeInput($this->input['purpose'] ?? '');
        $flatId = isset($this->input['flat_id']) ? (int)$this->input['flat_id'] : 0;
        $visitorType = sanitizeInput($this->input['visitor_type'] ?? 'guest');
        if (empty($name)) ApiResponse::error('Visitor name is required');
        if (empty($phone) || !validatePhone($phone)) ApiResponse::error('Valid phone number is required');
        if ($flatId <= 0) ApiResponse::error('Valid flat ID is required');
        $allowedTypes = ['guest', 'delivery', 'staff', 'vendor', 'cab'];
        if (!in_array($visitorType, $allowedTypes)) ApiResponse::error('Invalid visitor type. Allowed: ' . implode(', ', $allowedTypes));
        $blStmt = $this->conn->prepare("SELECT id FROM tbl_visitor_blacklist WHERE society_id = ? AND phone = ?");
        $blStmt->bind_param('is', $societyId, $phone);
        $blStmt->execute();
        if ($blStmt->get_result()->num_rows > 0) ApiResponse::error('This person has been blacklisted', 403);
        $flatStmt = $this->conn->prepare("SELECT f.id FROM tbl_flat f INNER JOIN tbl_tower t ON t.id = f.tower_id WHERE f.id = ? AND t.society_id = ?");
        $flatStmt->bind_param('ii', $flatId, $societyId);
        $flatStmt->execute();
        if ($flatStmt->get_result()->num_rows === 0) ApiResponse::error('Flat does not belong to this society');
        $preRegistered = 0;
        $status = 'expected';
        $stmt = $this->conn->prepare("INSERT INTO tbl_visitor (society_id, flat_id, name, phone, purpose, visitor_type, pre_registered, status, created_by) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)");
        $stmt->bind_param('iissssisi', $societyId, $flatId, $name, $phone, $purpose, $visitorType, $preRegistered, $status, $userId);
        if (!$stmt->execute()) ApiResponse::error('Failed to register walk-in visitor', 500);
        $visitorId = $stmt->insert_id;
        ApiResponse::created(['id' => $visitorId, 'name' => $name, 'phone' => $phone, 'purpose' => $purpose, 'flat_id' => $flatId, 'visitor_type' => $visitorType, 'status' => $status], 'Walk-in visitor registered successfully');
    }

    private function checkInVisitor($id) {
        $user = $this->auth->authenticate();
        $societyId = $this->auth->requireSociety();
        $userId = $this->auth->getUserId();
        if (!$this->auth->isGuard()) ApiResponse::forbidden('Only guards can check in visitors');
        $visitor = $this->getVisitorRecord($id, $societyId);
        if (!in_array($visitor['status'], ['approved', 'expected'])) ApiResponse::error('Visitor must be in "approved" or "expected" status to check in');
        $stmt = $this->conn->prepare("UPDATE tbl_visitor SET status = 'checked_in', checked_in_at = NOW(), verified_by = ? WHERE id = ? AND society_id = ?");
        $stmt->bind_param('iii', $userId, $id, $societyId);
        if (!$stmt->execute()) ApiResponse::error('Failed to check in visitor', 500);
        ApiResponse::success(['id' => (int)$id, 'status' => 'checked_in', 'checked_in_at' => date('Y-m-d H:i:s')], 'Visitor checked in successfully');
    }

    private function checkOutVisitor($id) {
        $user = $this->auth->authenticate();
        $societyId = $this->auth->requireSociety();
        if (!$this->auth->isGuard()) ApiResponse::forbidden('Only guards can check out visitors');
        $visitor = $this->getVisitorRecord($id, $societyId);
        if ($visitor['status'] !== 'checked_in') ApiResponse::error('Visitor must be in "checked_in" status to check out');
        $stmt = $this->conn->prepare("UPDATE tbl_visitor SET status = 'checked_out', checked_out_at = NOW() WHERE id = ? AND society_id = ?");
        $stmt->bind_param('ii', $id, $societyId);
        if (!$stmt->execute()) ApiResponse::error('Failed to check out visitor', 500);
        ApiResponse::success(['id' => (int)$id, 'status' => 'checked_out', 'checked_out_at' => date('Y-m-d H:i:s')], 'Visitor checked out successfully');
    }

    // ---------- BLACKLIST ----------
    private function addToBlacklist() {
        $user = $this->auth->authenticate();
        $societyId = $this->auth->requireSociety();
        $this->auth->requirePrimary();
        $userId = $this->auth->getUserId();
        $phone = sanitizeInput($this->input['phone'] ?? '');
        $name = sanitizeInput($this->input['name'] ?? '');
        $reason = sanitizeInput($this->input['reason'] ?? '');
        if (empty($phone) || !validatePhone($phone)) ApiResponse::error('Valid phone number is required');
        if (empty($name)) ApiResponse::error('Name is required');
        $checkStmt = $this->conn->prepare("SELECT id FROM tbl_visitor_blacklist WHERE society_id = ? AND phone = ?");
        $checkStmt->bind_param('is', $societyId, $phone);
        $checkStmt->execute();
        if ($checkStmt->get_result()->num_rows > 0) ApiResponse::error('This phone number is already blacklisted');
        $stmt = $this->conn->prepare("INSERT INTO tbl_visitor_blacklist (society_id, phone, name, reason, blacklisted_by) VALUES (?, ?, ?, ?, ?)");
        $stmt->bind_param('isssi', $societyId, $phone, $name, $reason, $userId);
        if (!$stmt->execute()) ApiResponse::error('Failed to blacklist visitor', 500);
        ApiResponse::created(['id' => $stmt->insert_id, 'phone' => $phone, 'name' => $name, 'reason' => $reason], 'Visitor blacklisted successfully');
    }

    private function listBlacklist() {
        $user = $this->auth->authenticate();
        $societyId = $this->auth->requireSociety();
        $page = getPage($this->input);
        $perPage = getPerPage($this->input);
        $offset = getOffset($page, $perPage);
        $countStmt = $this->conn->prepare("SELECT COUNT(*) AS total FROM tbl_visitor_blacklist WHERE society_id = ?");
        $countStmt->bind_param('i', $societyId);
        $countStmt->execute();
        $total = $countStmt->get_result()->fetch_assoc()['total'];
        $stmt = $this->conn->prepare(
            "SELECT bl.id, bl.phone, bl.name, bl.reason, bl.blacklisted_by, bl.created_at,
                    u.name AS blacklisted_by_name
             FROM tbl_visitor_blacklist bl
             LEFT JOIN tbl_user u ON u.id = bl.blacklisted_by
             WHERE bl.society_id = ?
             ORDER BY bl.created_at DESC
             LIMIT ? OFFSET ?"
        );
        $stmt->bind_param('iii', $societyId, $perPage, $offset);
        $stmt->execute();
        $result = $stmt->get_result();
        $entries = [];
        while ($row = $result->fetch_assoc()) {
            $row['id'] = (int)$row['id'];
            $row['blacklisted_by'] = (int)$row['blacklisted_by'];
            $entries[] = $row;
        }
        if (class_exists('VisitorApiResponse')) VisitorApiResponse::paginated($entries, $total, $page, $perPage, 'Blacklist retrieved');
        else ApiResponse::paginated($entries, $total, $page, $perPage, 'Blacklist retrieved');
    }

    private function removeFromBlacklist($id) {
        $user = $this->auth->authenticate();
        $societyId = $this->auth->requireSociety();
        $this->auth->requirePrimary();
        $checkStmt = $this->conn->prepare("SELECT id FROM tbl_visitor_blacklist WHERE id = ? AND society_id = ?");
        $checkStmt->bind_param('ii', $id, $societyId);
        $checkStmt->execute();
        if ($checkStmt->get_result()->num_rows === 0) ApiResponse::notFound('Blacklist entry not found');
        $stmt = $this->conn->prepare("DELETE FROM tbl_visitor_blacklist WHERE id = ? AND society_id = ?");
        $stmt->bind_param('ii', $id, $societyId);
        if (!$stmt->execute()) ApiResponse::error('Failed to remove from blacklist', 500);
        ApiResponse::success(null, 'Removed from blacklist successfully');
    }

    // ---------- STAFF ENTRIES ----------
    private function listStaffEntries() {
        $user = $this->auth->authenticate();
        $societyId = $this->auth->requireSociety();
        $page = getPage($this->input);
        $perPage = getPerPage($this->input);
        $offset = getOffset($page, $perPage);
        $staffType = sanitizeInput($this->input['staff_type'] ?? '');
        $dateFilter = sanitizeInput($this->input['date'] ?? '');
        $where = "WHERE se.society_id = ?";
        $params = [$societyId];
        $types = 'i';
        if (!empty($staffType)) { $where .= " AND se.staff_type = ?"; $params[] = $staffType; $types .= 's'; }
        if (!empty($dateFilter)) { $where .= " AND DATE(se.check_in) = ?"; $params[] = $dateFilter; $types .= 's'; }
        $countStmt = $this->conn->prepare("SELECT COUNT(*) AS total FROM tbl_staff_entry se $where");
        $countStmt->bind_param($types, ...$params);
        $countStmt->execute();
        $total = $countStmt->get_result()->fetch_assoc()['total'];
        $fetchParams = array_merge($params, [$perPage, $offset]);
        $fetchTypes = $types . 'ii';
        $stmt = $this->conn->prepare(
            "SELECT se.id, se.society_id, se.staff_name, se.staff_type, se.phone,
                    se.flat_id, se.photo, se.check_in, se.check_out, se.approved_by,
                    f.flat_number, t.name AS tower_name
             FROM tbl_staff_entry se
             LEFT JOIN tbl_flat f ON f.id = se.flat_id
             LEFT JOIN tbl_tower t ON t.id = f.tower_id
             $where
             ORDER BY se.check_in DESC
             LIMIT ? OFFSET ?"
        );
        $stmt->bind_param($fetchTypes, ...$fetchParams);
        $stmt->execute();
        $result = $stmt->get_result();
        $entries = [];
        while ($row = $result->fetch_assoc()) {
            $row['id'] = (int)$row['id'];
            $row['society_id'] = (int)$row['society_id'];
            $row['flat_id'] = $row['flat_id'] !== null ? (int)$row['flat_id'] : null;
            $entries[] = $row;
        }
        if (class_exists('VisitorApiResponse')) VisitorApiResponse::paginated($entries, $total, $page, $perPage, 'Staff entries retrieved');
        else ApiResponse::paginated($entries, $total, $page, $perPage, 'Staff entries retrieved');
    }

    private function logStaffEntry() {
        $user = $this->auth->authenticate();
        $societyId = $this->auth->requireSociety();
        if (!$this->auth->isGuard()) ApiResponse::forbidden('Only guards can log staff entries');
        $staffName = sanitizeInput($this->input['staff_name'] ?? '');
        $staffType = sanitizeInput($this->input['staff_type'] ?? '');
        $phone = sanitizeInput($this->input['phone'] ?? '');
        $flatId = isset($this->input['flat_id']) ? (int)$this->input['flat_id'] : 0;
        if (empty($staffName)) ApiResponse::error('Staff name is required');
        if (empty($staffType)) ApiResponse::error('Staff type is required');
        if ($flatId <= 0) ApiResponse::error('Valid flat ID is required');
        $flatStmt = $this->conn->prepare("SELECT f.id FROM tbl_flat f INNER JOIN tbl_tower t ON t.id = f.tower_id WHERE f.id = ? AND t.society_id = ?");
        $flatStmt->bind_param('ii', $flatId, $societyId);
        $flatStmt->execute();
        if ($flatStmt->get_result()->num_rows === 0) ApiResponse::error('Flat does not belong to this society');
        $stmt = $this->conn->prepare("INSERT INTO tbl_staff_entry (society_id, staff_name, staff_type, phone, flat_id, check_in) VALUES (?, ?, ?, ?, ?, NOW())");
        $stmt->bind_param('isssi', $societyId, $staffName, $staffType, $phone, $flatId);
        if (!$stmt->execute()) ApiResponse::error('Failed to log staff entry', 500);
        $entryId = $stmt->insert_id;
        ApiResponse::created([
            'id' => $entryId,
            'staff_name' => $staffName,
            'staff_type' => $staffType,
            'phone' => $phone,
            'flat_id' => $flatId,
            'check_in' => date('Y-m-d H:i:s')
        ], 'Staff entry logged successfully');
    }

    private function checkOutStaff($id) {
        $user = $this->auth->authenticate();
        $societyId = $this->auth->requireSociety();
        if (!$this->auth->isGuard()) ApiResponse::forbidden('Only guards can check out staff');
        $checkStmt = $this->conn->prepare("SELECT id, check_out FROM tbl_staff_entry WHERE id = ? AND society_id = ?");
        $checkStmt->bind_param('ii', $id, $societyId);
        $checkStmt->execute();
        $result = $checkStmt->get_result();
        if ($result->num_rows === 0) ApiResponse::notFound('Staff entry not found');
        $entry = $result->fetch_assoc();
        if (!empty($entry['check_out'])) ApiResponse::error('Staff member has already been checked out');
        $stmt = $this->conn->prepare("UPDATE tbl_staff_entry SET check_out = NOW() WHERE id = ? AND society_id = ?");
        $stmt->bind_param('ii', $id, $societyId);
        if (!$stmt->execute()) ApiResponse::error('Failed to check out staff', 500);
        ApiResponse::success(['id' => (int)$id, 'check_out' => date('Y-m-d H:i:s')], 'Staff checked out successfully');
    }

    // ---------- LOGS ----------
    private function getVisitorLogs() {
        $user = $this->auth->authenticate();
        $societyId = $this->auth->requireSociety();
        $page = getPage($this->input);
        $perPage = getPerPage($this->input);
        $offset = getOffset($page, $perPage);
        $dateFrom = sanitizeInput($this->input['date_from'] ?? '');
        $dateTo = sanitizeInput($this->input['date_to'] ?? '');
        $status = sanitizeInput($this->input['status'] ?? '');
        $where = "WHERE v.society_id = ?";
        $params = [$societyId];
        $types = 'i';
        if (!empty($dateFrom)) { $where .= " AND DATE(v.created_at) >= ?"; $params[] = $dateFrom; $types .= 's'; }
        if (!empty($dateTo)) { $where .= " AND DATE(v.created_at) <= ?"; $params[] = $dateTo; $types .= 's'; }
        if (!empty($status)) { $where .= " AND v.status = ?"; $params[] = $status; $types .= 's'; }
        $countStmt = $this->conn->prepare("SELECT COUNT(*) AS total FROM tbl_visitor v $where");
        $countStmt->bind_param($types, ...$params);
        $countStmt->execute();
        $total = $countStmt->get_result()->fetch_assoc()['total'];
        $fetchParams = array_merge($params, [$perPage, $offset]);
        $fetchTypes = $types . 'ii';
        $stmt = $this->conn->prepare(
            "SELECT v.id, v.name, v.phone, v.purpose, v.visitor_type, v.status,
                    v.valid_from, v.valid_until, v.checked_in_at, v.checked_out_at,
                    v.created_at, f.flat_number, t.name AS tower_name
             FROM tbl_visitor v
             LEFT JOIN tbl_flat f ON f.id = v.flat_id
             LEFT JOIN tbl_tower t ON t.id = f.tower_id
             $where
             ORDER BY v.created_at DESC
             LIMIT ? OFFSET ?"
        );
        $stmt->bind_param($fetchTypes, ...$fetchParams);
        $stmt->execute();
        $result = $stmt->get_result();
        $logs = [];
        while ($row = $result->fetch_assoc()) { $row['id'] = (int)$row['id']; $logs[] = $row; }
        if (class_exists('VisitorApiResponse')) VisitorApiResponse::paginated($logs, $total, $page, $perPage, 'Visitor logs retrieved');
        else ApiResponse::paginated($logs, $total, $page, $perPage, 'Visitor logs retrieved');
    }

    // ---------- ANALYTICS ----------
    private function getAnalytics() {
        $user = $this->auth->authenticate();
        $societyId = $this->auth->requireSociety();
        $dateFrom = sanitizeInput($this->input['date_from'] ?? date('Y-m-d', strtotime('-30 days')));
        $dateTo = sanitizeInput($this->input['date_to'] ?? date('Y-m-d'));
        $totalStmt = $this->conn->prepare("SELECT COUNT(*) as total FROM tbl_visitor WHERE society_id = ? AND DATE(created_at) BETWEEN ? AND ?");
        $totalStmt->bind_param('iss', $societyId, $dateFrom, $dateTo);
        $totalStmt->execute();
        $total = $totalStmt->get_result()->fetch_assoc()['total'];
        $statusStmt = $this->conn->prepare("SELECT status, COUNT(*) as count FROM tbl_visitor WHERE society_id = ? AND DATE(created_at) BETWEEN ? AND ? GROUP BY status");
        $statusStmt->bind_param('iss', $societyId, $dateFrom, $dateTo);
        $statusStmt->execute();
        $statusResult = $statusStmt->get_result();
        $statusBreakdown = [];
        while ($row = $statusResult->fetch_assoc()) { $statusBreakdown[$row['status']] = (int)$row['count']; }
        $typeStmt = $this->conn->prepare("SELECT visitor_type, COUNT(*) as count FROM tbl_visitor WHERE society_id = ? AND DATE(created_at) BETWEEN ? AND ? GROUP BY visitor_type");
        $typeStmt->bind_param('iss', $societyId, $dateFrom, $dateTo);
        $typeStmt->execute();
        $typeResult = $typeStmt->get_result();
        $typeBreakdown = [];
        while ($row = $typeResult->fetch_assoc()) { $typeBreakdown[$row['visitor_type']] = (int)$row['count']; }
        $trendStmt = $this->conn->prepare("SELECT DATE(created_at) as date, COUNT(*) as count FROM tbl_visitor WHERE society_id = ? AND DATE(created_at) BETWEEN DATE_SUB(NOW(), INTERVAL 7 DAY) AND NOW() GROUP BY DATE(created_at) ORDER BY date ASC");
        $trendStmt->bind_param('i', $societyId);
        $trendStmt->execute();
        $trendResult = $trendStmt->get_result();
        $dailyTrend = [];
        while ($row = $trendResult->fetch_assoc()) { $dailyTrend[] = $row; }
        ApiResponse::success([
            'total_visitors' => (int)$total,
            'status_breakdown' => $statusBreakdown,
            'visitor_type_breakdown' => $typeBreakdown,
            'daily_trend' => $dailyTrend,
            'date_range' => ['from' => $dateFrom, 'to' => $dateTo]
        ], 'Analytics retrieved');
    }

    // ---------- HELPER ----------
    private function getVisitorRecord($id, $societyId) {
        $stmt = $this->conn->prepare("SELECT * FROM tbl_visitor WHERE id = ? AND society_id = ?");
        $stmt->bind_param('ii', $id, $societyId);
        $stmt->execute();
        $result = $stmt->get_result();
        if ($result->num_rows === 0) ApiResponse::notFound('Visitor not found');
        return $result->fetch_assoc();
    }
}
?>