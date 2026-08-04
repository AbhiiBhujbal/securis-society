<?php
/**
 * Resident Handler – Family, Vehicles, Move-in
 * FIXED: Syntax errors, method signatures, and manual ID generation.
 */

// Ensure ApiResponse exists
if (!class_exists('ApiResponse')) {
    require_once __DIR__ . '/../ApiResponse.php';
}

// Inline helper functions (if helpers.php missing)
if (!function_exists('sanitizeInput')) {
    function sanitizeInput($input) {
        return htmlspecialchars(strip_tags(trim($input)), ENT_QUOTES, 'UTF-8');
    }
}
if (!function_exists('validatePhone')) {
    function validatePhone($phone) {
        return preg_match('/^[0-9]{10}$/', $phone);
    }
}

class ResidentHandler {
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
            // If action is empty, default to 'move-requests'
            if (empty($action)) {
                $action = 'move-requests';
            }

            // Get resident_id for family/vehicle operations
            $user = $this->auth->authenticate();
            $residentId = $this->getDefaultResidentId($user);

            switch ($action) {

            
                case 'family':
                    $this->handleFamily($method, $id, $residentId);
                    break;
                case 'vehicles':
                    $this->handleVehicles($method, $id, $residentId);
                    break;
                case 'move-in':
                    if ($method !== 'POST') ApiResponse::error('Method not allowed', 405);
                    $this->moveInRequest();
                    break;
                case 'move-requests':
                    if ($method === 'POST') {
                        $this->moveInRequest();
                    } elseif ($method === 'GET') {
                        $this->listMoveRequests();
                    } else {
                        ApiResponse::error('Method not allowed', 405);
                    }
                    break;

                    

                    case 'my-flats':

    if ($method != 'GET') {

        ApiResponse::error('Method not allowed',405);

    }

    $this->getMyFlats();

    break;

    case 'select-flat':

    if ($method != 'POST') {
        ApiResponse::error('Method not allowed',405);
    }

    $this->selectFlat();

    break;
                case 'status':
                    if ($method !== 'PUT') ApiResponse::error('Method not allowed', 405); 
                    if (!$id) ApiResponse::error('Request ID is required', 400);
                    $this->updateMoveRequestStatus($id);
                    break;
                default:
                    ApiResponse::notFound('Resident endpoint not found');
            }
        } catch (Exception $e) {
            http_response_code(500);
            echo json_encode([
                'success' => false,
                'message' => 'Internal server error: ' . $e->getMessage(),
                'file' => $e->getFile(),
                'line' => $e->getLine()
            ]);
            exit;
        }
    }

    private function getDefaultResidentId($user){
        // Check if resident_id already exists in auth user
        if (isset($user['resident_id']) && $user['resident_id']) {
            return (int)$user['resident_id'];
        }
        $userId = $user['id'] ?? 0;
        if (!$userId) return null;
        $stmt = $this->conn->prepare("SELECT id FROM tbl_resident WHERE user_id = ? AND status = 'approved' LIMIT 1");
        if (!$stmt) return null;
        $stmt->bind_param('i', $userId);
        $stmt->execute();
        $res = $stmt->get_result();
        if ($row = $res->fetch_assoc()) {
            return (int)$row['id'];
        }
        return null;
    }

    // ─── FAMILY ─────────────────────────────────────────────────────

    private function handleFamily($method, $id, $residentId) {
        if (!$residentId) {
            ApiResponse::error('You must be an approved resident to manage family members', 403);
            return;
        }
        switch ($method) {
            case 'GET':
                $this->listFamily($residentId);
                break;
            case 'POST':
                $this->addFamily($residentId);
                break;
            case 'PUT':
                if (!$id) ApiResponse::error('Family member ID is required', 400);
                $this->updateFamily($id, $residentId);
                break;
            case 'DELETE':
                if (!$id) ApiResponse::error('Family member ID is required', 400);
                $this->deleteFamily($id, $residentId);
                break;
            default:
                ApiResponse::error('Method not allowed', 405);
        }
    }

    private function listFamily($residentId) {
        $stmt = $this->conn->prepare("SELECT id, resident_id, name, relation, phone, age FROM tbl_family_member WHERE resident_id = ? ORDER BY name ASC");
        $stmt->bind_param('i', $residentId);
        $stmt->execute();
        $result = $stmt->get_result();
        $members = [];
        while ($row = $result->fetch_assoc()) {
            $row['id'] = (int)$row['id'];
            $row['resident_id'] = (int)$row['resident_id'];
            $row['age'] = $row['age'] !== null ? (int)$row['age'] : null;
            $members[] = $row;
        }
        ApiResponse::success($members, 'Family members retrieved');
    }

    private function addFamily($residentId) {
        $name = sanitizeInput($this->input['name'] ?? '');
        $relation = sanitizeInput($this->input['relation'] ?? '');
        $phone = sanitizeInput($this->input['phone'] ?? '');
        $age = isset($this->input['age']) ? (int)$this->input['age'] : null;

        if (empty($name)) ApiResponse::error('Name is required', 400);
        if (empty($relation)) ApiResponse::error('Relation is required', 400);
        if (!empty($phone) && !validatePhone($phone)) ApiResponse::error('Invalid phone number (10 digits required)', 400);
        if ($age !== null && ($age < 0 || $age > 150)) ApiResponse::error('Invalid age (0-150)', 400);

        $this->conn->begin_transaction();
        try {
            // Manual ID generation
            $maxStmt = $this->conn->query("SELECT MAX(id) AS max_id FROM tbl_family_member");
            $row = $maxStmt->fetch_assoc();
            $newId = ($row['max_id'] ?? 0) + 1;

            $stmt = $this->conn->prepare(
                "INSERT INTO tbl_family_member (id, resident_id, name, relation, phone, age)
                 VALUES (?, ?, ?, ?, ?, ?)"
            );
            if (!$stmt) throw new Exception('Prepare error: ' . $this->conn->error);
            $stmt->bind_param('iisssi', $newId, $residentId, $name, $relation, $phone, $age);
            if (!$stmt->execute()) throw new Exception('Execute error: ' . $stmt->error);
            $stmt->close();
            $this->conn->commit();

            ApiResponse::created([
                'id' => $newId,
                'resident_id' => $residentId,
                'name' => $name,
                'relation' => $relation,
                'phone' => $phone,
                'age' => $age
            ], 'Family member added successfully');

        } catch (Exception $e) {
            $this->conn->rollback();
            ApiResponse::error('Failed to add family member: ' . $e->getMessage(), 500);
        }
    }

    private function updateFamily($memberId, $residentId) {
        $member = $this->verifyFamilyOwnership($memberId, $residentId);
        $name = sanitizeInput($this->input['name'] ?? $member['name']);
        $relation = sanitizeInput($this->input['relation'] ?? $member['relation']);
        $phone = sanitizeInput($this->input['phone'] ?? $member['phone']);
        $age = isset($this->input['age']) ? (int)$this->input['age'] : $member['age'];

        if (empty($name)) ApiResponse::error('Name is required', 400);
        if (empty($relation)) ApiResponse::error('Relation is required', 400);
        if (!empty($phone) && !validatePhone($phone)) ApiResponse::error('Invalid phone number', 400);
        if ($age !== null && ($age < 0 || $age > 150)) ApiResponse::error('Invalid age', 400);

        $stmt = $this->conn->prepare("UPDATE tbl_family_member SET name = ?, relation = ?, phone = ?, age = ? WHERE id = ? AND resident_id = ?");
        if (!$stmt) ApiResponse::error('Prepare error: ' . $this->conn->error, 500);
        $stmt->bind_param('sssiii', $name, $relation, $phone, $age, $memberId, $residentId);
        if (!$stmt->execute()) ApiResponse::error('Execute error: ' . $stmt->error, 500);
        ApiResponse::success([
            'id' => (int)$memberId,
            'resident_id' => $residentId,
            'name' => $name,
            'relation' => $relation,
            'phone' => $phone,
            'age' => $age
        ], 'Family member updated successfully');
    }

    private function deleteFamily($memberId, $residentId) {
        $this->verifyFamilyOwnership($memberId, $residentId);
        $stmt = $this->conn->prepare("DELETE FROM tbl_family_member WHERE id = ? AND resident_id = ?");
        if (!$stmt) ApiResponse::error('Prepare error: ' . $this->conn->error, 500);
        $stmt->bind_param('ii', $memberId, $residentId);
        if (!$stmt->execute()) ApiResponse::error('Execute error: ' . $stmt->error, 500);
        if ($stmt->affected_rows === 0) ApiResponse::notFound('Family member not found');
        ApiResponse::success(null, 'Family member deleted successfully');
    }

    private function verifyFamilyOwnership($memberId, $residentId) {
        $stmt = $this->conn->prepare("SELECT id, name, relation, phone, age FROM tbl_family_member WHERE id = ? AND resident_id = ?");
        $stmt->bind_param('ii', $memberId, $residentId);
        $stmt->execute();
        $result = $stmt->get_result();
        if ($result->num_rows === 0) ApiResponse::notFound('Family member not found or access denied');
        return $result->fetch_assoc();
    }

    // ─── VEHICLES ──────────────────────────────────────────────────

    private function handleVehicles($method, $id, $residentId) {
        if (!$residentId) {
            ApiResponse::error('You must be an approved resident to manage vehicles', 403);
            return;
        }
        switch ($method) {
            case 'GET':
                $this->listVehicles($residentId);
                break;
            case 'POST':
                $this->addVehicle($residentId);
                break;
            case 'PUT':
                if (!$id) ApiResponse::error('Vehicle ID is required', 400);
                $this->updateVehicle($id, $residentId);
                break;
            case 'DELETE':
                if (!$id) ApiResponse::error('Vehicle ID is required', 400);
                $this->deleteVehicle($id, $residentId);
                break;
            default:
                ApiResponse::error('Method not allowed', 405);
        }
    }

    private function listVehicles($residentId) {
        $stmt = $this->conn->prepare(
            "SELECT id, resident_id, vehicle_type, vehicle_number, model, color, created_at
             FROM tbl_vehicle
             WHERE resident_id = ?
             ORDER BY vehicle_number ASC"
        );
        $stmt->bind_param('i', $residentId);
        $stmt->execute();
        $result = $stmt->get_result();
        $vehicles = [];
        while ($row = $result->fetch_assoc()) {
            $row['id'] = (int)$row['id'];
            $row['resident_id'] = (int)$row['resident_id'];
            $vehicles[] = $row;
        }
        ApiResponse::success($vehicles, 'Vehicles retrieved');
    }

    private function addVehicle($residentId) {
        $vehicleType = sanitizeInput($this->input['vehicle_type'] ?? '');
        $vehicleNumber = sanitizeInput($this->input['vehicle_number'] ?? '');
        $model = sanitizeInput($this->input['model'] ?? '');
        $color = sanitizeInput($this->input['color'] ?? '');

        $allowedTypes = ['car', 'bike', 'scooter', 'bicycle', 'other'];
        if (empty($vehicleType) || !in_array($vehicleType, $allowedTypes)) {
            ApiResponse::error('Valid vehicle type is required (' . implode(', ', $allowedTypes) . ')', 400);
        }
        if (empty($vehicleNumber)) {
            ApiResponse::error('Vehicle number is required', 400);
        }

        $dupStmt = $this->conn->prepare("SELECT id FROM tbl_vehicle WHERE vehicle_number = ?");
        $dupStmt->bind_param('s', $vehicleNumber);
        $dupStmt->execute();
        if ($dupStmt->get_result()->num_rows > 0) {
            ApiResponse::error('Vehicle number already registered', 400);
        }

        $this->conn->begin_transaction();
        try {
            $maxStmt = $this->conn->query("SELECT MAX(id) AS max_id FROM tbl_vehicle");
            $row = $maxStmt->fetch_assoc();
            $newId = ($row['max_id'] ?? 0) + 1;

            $stmt = $this->conn->prepare(
                "INSERT INTO tbl_vehicle (id, resident_id, vehicle_type, vehicle_number, model, color)
                 VALUES (?, ?, ?, ?, ?, ?)"
            );
            $stmt->bind_param('iissss', $newId, $residentId, $vehicleType, $vehicleNumber, $model, $color);
            if (!$stmt->execute()) throw new Exception('Execute error: ' . $stmt->error);
            $stmt->close();
            $this->conn->commit();

            ApiResponse::created([
                'id' => $newId,
                'resident_id' => $residentId,
                'vehicle_type' => $vehicleType,
                'vehicle_number' => $vehicleNumber,
                'model' => $model,
                'color' => $color
            ], 'Vehicle added successfully');

        } catch (Exception $e) {
            $this->conn->rollback();
            ApiResponse::error('Failed to add vehicle: ' . $e->getMessage(), 500);
        }
    }

    private function updateVehicle($vehicleId, $residentId) {
        $checkStmt = $this->conn->prepare("SELECT id FROM tbl_vehicle WHERE id = ? AND resident_id = ?");
        $checkStmt->bind_param('ii', $vehicleId, $residentId);
        $checkStmt->execute();
        if ($checkStmt->get_result()->num_rows === 0) {
            ApiResponse::notFound('Vehicle not found or access denied');
        }

        $vehicleType = sanitizeInput($this->input['vehicle_type'] ?? '');
        $vehicleNumber = sanitizeInput($this->input['vehicle_number'] ?? '');
        $model = sanitizeInput($this->input['model'] ?? '');
        $color = sanitizeInput($this->input['color'] ?? '');

        $allowedTypes = ['car', 'bike', 'scooter', 'bicycle', 'other'];
        if (!empty($vehicleType) && !in_array($vehicleType, $allowedTypes)) {
            ApiResponse::error('Valid vehicle type required (' . implode(', ', $allowedTypes) . ')', 400);
        }
        if (empty($vehicleNumber)) {
            ApiResponse::error('Vehicle number is required', 400);
        }

        $dupStmt = $this->conn->prepare("SELECT id FROM tbl_vehicle WHERE vehicle_number = ? AND id != ?");
        $dupStmt->bind_param('si', $vehicleNumber, $vehicleId);
        $dupStmt->execute();
        if ($dupStmt->get_result()->num_rows > 0) {
            ApiResponse::error('Vehicle number already registered to another vehicle', 400);
        }

        $updates = [];
        $params = [];
        $types = '';
        if (!empty($vehicleType)) { $updates[] = 'vehicle_type = ?'; $params[] = $vehicleType; $types .= 's'; }
        if (!empty($vehicleNumber)) { $updates[] = 'vehicle_number = ?'; $params[] = $vehicleNumber; $types .= 's'; }
        if (!empty($model)) { $updates[] = 'model = ?'; $params[] = $model; $types .= 's'; }
        if (!empty($color)) { $updates[] = 'color = ?'; $params[] = $color; $types .= 's'; }

        if (empty($updates)) {
            ApiResponse::error('No fields to update', 400);
        }

        $params[] = $vehicleId;
        $params[] = $residentId;
        $types .= 'ii';

        $sql = "UPDATE tbl_vehicle SET " . implode(', ', $updates) . " WHERE id = ? AND resident_id = ?";
        $stmt = $this->conn->prepare($sql);
        $stmt->bind_param($types, ...$params);
        if (!$stmt->execute()) {
            ApiResponse::error('Failed to update vehicle: ' . $stmt->error, 500);
        }

        ApiResponse::success([
            'id' => (int)$vehicleId,
            'resident_id' => $residentId,
            'vehicle_type' => $vehicleType,
            'vehicle_number' => $vehicleNumber,
            'model' => $model,
            'color' => $color
        ], 'Vehicle updated successfully');
    }

    private function deleteVehicle($vehicleId, $residentId) {
        $checkStmt = $this->conn->prepare("SELECT id FROM tbl_vehicle WHERE id = ? AND resident_id = ?");
        $checkStmt->bind_param('ii', $vehicleId, $residentId);
        $checkStmt->execute();
        if ($checkStmt->get_result()->num_rows === 0) {
            ApiResponse::notFound('Vehicle not found or access denied');
        }

        $stmt = $this->conn->prepare("DELETE FROM tbl_vehicle WHERE id = ? AND resident_id = ?");
        $stmt->bind_param('ii', $vehicleId, $residentId);
        if (!$stmt->execute()) {
            ApiResponse::error('Failed to delete vehicle: ' . $stmt->error, 500);
        }
        ApiResponse::success(null, 'Vehicle deleted successfully');
    }

    // ─── MOVE-IN REQUESTS ──────────────────────────────────────────

    private function moveInRequest() {
        $user = $this->auth->authenticate();
        $userId = $this->auth->getUserId();
        $societyId = $this->auth->requireSociety();

        $flatId = intval($this->input['flat_id'] ?? 0);
        $residentType = sanitizeInput($this->input['resident_type'] ?? 'owner');
        $isPrimary = isset($this->input['is_primary']) ? (int)$this->input['is_primary'] : 1;

        if (!$flatId) ApiResponse::error('Flat ID is required', 400);
        $allowedTypes = ['owner', 'tenant'];
        if (!in_array($residentType, $allowedTypes)) {
            ApiResponse::error('Invalid resident type. Allowed: owner, tenant', 400);
        }

        $checkFlat = $this->conn->prepare("SELECT id FROM tbl_flat WHERE id = ?");
        if (!$checkFlat) ApiResponse::error('Failed to prepare flat check: ' . $this->conn->error, 500);
        $checkFlat->bind_param('i', $flatId);
        $checkFlat->execute();
        if ($checkFlat->get_result()->num_rows === 0) ApiResponse::error('Invalid flat selected', 400);
        // Check if flat is already assigned or requested

$checkResident = $this->conn->prepare("
SELECT id, status
FROM tbl_resident
WHERE flat_id = ?
AND status IN ('pending','approved')
LIMIT 1
");

$checkResident->bind_param("i", $flatId);
$checkResident->execute();

if ($checkResident->get_result()->num_rows > 0) {

    ApiResponse::error(
        "This flat has already been selected by another resident.",
        400
    );

}

        if ($isPrimary) {
            $checkPrimary = $this->conn->prepare("SELECT id FROM tbl_resident WHERE flat_id = ? AND is_primary = 1 AND status = 'approved'");
            if (!$checkPrimary) ApiResponse::error('Failed to prepare primary check: ' . $this->conn->error, 500);
            $checkPrimary->bind_param('i', $flatId);
            $checkPrimary->execute();
            if ($checkPrimary->get_result()->num_rows > 0) {
                ApiResponse::error('This flat already has a primary resident', 400);
            }
        }

        $stmt = $this->conn->prepare(
            "INSERT INTO tbl_resident (user_id, society_id, flat_id, resident_type, is_primary, is_guard, move_in_date, status, created_at, updated_at)
             VALUES (?, ?, ?, ?, ?, 0, NOW(), 'pending', NOW(), NOW())"
        );
        if (!$stmt) ApiResponse::error('Failed to prepare insert: ' . $this->conn->error, 500);
        $stmt->bind_param('iiisi', $userId, $societyId, $flatId, $residentType, $isPrimary);
        if (!$stmt->execute()) ApiResponse::error('Failed to execute insert: ' . $stmt->error, 500);
        $newResidentId = $stmt->insert_id;

        ApiResponse::created([
            'resident_id' => $newResidentId,
            'flat_id' => $flatId,
            'resident_type' => $residentType,
            'is_primary' => $isPrimary,
            'status' => 'pending',
            'message' => 'Move-in request submitted successfully.'
        ], 'Move-in request sent');
    }

    private function listMoveRequests() {
        $user = $this->auth->authenticate();
        $userId = $this->auth->getUserId();

        $stmt = $this->conn->prepare(
            "SELECT r.id, r.flat_id, r.resident_type, r.is_primary, r.status, r.created_at,
                    f.flat_number, t.name as tower_name
             FROM tbl_resident r
             LEFT JOIN tbl_flat f ON f.id = r.flat_id
             LEFT JOIN tbl_tower t ON t.id = f.tower_id
             WHERE r.user_id = ?
             ORDER BY r.created_at DESC"
        );
        if (!$stmt) ApiResponse::error('Failed to prepare list query: ' . $this->conn->error, 500);
        $stmt->bind_param('i', $userId);
        $stmt->execute();
        $result = $stmt->get_result();
        $requests = [];
        while ($row = $result->fetch_assoc()) {
            $requests[] = [
                'id' => (int)$row['id'],
                'flat_id' => (int)$row['flat_id'],
                'flat_number' => $row['flat_number'],
                'tower_name' => $row['tower_name'],
                'resident_type' => $row['resident_type'],
                'is_primary' => (bool)$row['is_primary'],
                'status' => $row['status'],
                'created_at' => $row['created_at'],
            ];
        }
        ApiResponse::success($requests, 'Move-in requests retrieved');
    }

    private function updateMoveRequestStatus($requestId) {
        $user = $this->auth->authenticate();
        $userId = $this->auth->getUserId();
        $societyId = $this->auth->requireSociety();

        $stmt = $this->conn->prepare("SELECT flat_id, status FROM tbl_resident WHERE id = ? AND society_id = ?");
        $stmt->bind_param('ii', $requestId, $societyId);
        $stmt->execute();
        $result = $stmt->get_result();
        if ($result->num_rows === 0) ApiResponse::notFound('Request not found');
        $request = $result->fetch_assoc();


if (!in_array($user['role'], ['committee_member', 'society_admin', 'super_admin'])) {
    ApiResponse::forbidden('Only committee members can approve/reject requests');
}

        $newStatus = sanitizeInput($this->input['status'] ?? '');
        if (!in_array($newStatus, ['approved', 'rejected'])) {
            ApiResponse::error('Invalid status. Allowed: approved, rejected', 400);
        }
        if ($request['status'] !== 'pending') {
            ApiResponse::error('Request already processed', 400);
        }

        $updateStmt = $this->conn->prepare("UPDATE tbl_resident SET status = ? WHERE id = ?");
        $updateStmt->bind_param('si', $newStatus, $requestId);
        if (!$updateStmt->execute()) {
            ApiResponse::error('Failed to update request: ' . $updateStmt->error, 500);
        }
        ApiResponse::success(['status' => $newStatus], 'Request ' . $newStatus . ' successfully');
    }

   private function getMyFlats()
{
    $userId = $this->auth->getUserId();

    $stmt = $this->conn->prepare("
        SELECT
            r.id AS resident_id,
            r.flat_id,
            r.society_id,
            r.status,
            r.resident_type,
            r.is_primary,

            f.flat_number,

            t.name AS tower_name,

            s.name AS society_name

        FROM tbl_resident r

        INNER JOIN tbl_flat f
            ON f.id = r.flat_id

        LEFT JOIN tbl_tower t
            ON t.id = f.tower_id

        LEFT JOIN tbl_society s
            ON s.id = r.society_id

        WHERE
            r.user_id = ?
            AND r.status = 'approved'

        ORDER BY
            s.name,
            t.name,
            f.flat_number
    ");


    if (!$stmt) {
    ApiResponse::error(
        'Failed to prepare query: ' . $this->conn->error,
        500
    );
}


    $stmt->bind_param("i", $userId);

$stmt->execute();

$result = $stmt->get_result();
$flats = [];
while ($row = $result->fetch_assoc()) {

    $flats[] = [

        'resident_id' => (int)$row['resident_id'],

        'flat_id' => (int)$row['flat_id'],

        'society_id' => (int)$row['society_id'],

        'flat_number' => $row['flat_number'],

        'tower_name' => $row['tower_name'],

        'society_name' => $row['society_name'],

        'resident_type' => $row['resident_type'],

        'is_primary' => (bool)$row['is_primary'],

        'status' => $row['status']

    ];

}
ApiResponse::success(
    $flats,
    'Flats retrieved successfully'
);
}

private function selectFlat()
{
    $userId = $this->auth->getUserId();

    $residentId = (int)($this->input['resident_id'] ?? 0);

    if (!$residentId) {
        ApiResponse::error('Resident ID is required',400);
    }

    $stmt = $this->conn->prepare("
    SELECT

        r.id,

        r.flat_id,

        r.society_id,

        f.flat_number,

        t.name AS tower_name,

        s.name AS society_name

    FROM tbl_resident r

    INNER JOIN tbl_flat f
        ON f.id = r.flat_id

    LEFT JOIN tbl_tower t
        ON t.id = f.tower_id

    LEFT JOIN tbl_society s
        ON s.id = r.society_id

    WHERE

        r.id = ?

        AND r.user_id = ?

        AND r.status = 'approved'

    LIMIT 1
");

    if (!$stmt) {
        ApiResponse::error(
            'Prepare failed : ' . $this->conn->error,
            500
        );
    }

    $stmt->bind_param("ii", $residentId, $userId);

    $stmt->execute();

    $result = $stmt->get_result();

    if ($result->num_rows == 0) {

        ApiResponse::error(
            'Invalid resident selected',
            403
        );

    }

    $row = $result->fetch_assoc();

    ApiResponse::success(
    [
        "resident_id" => (int)$row['id'],

        "flat_id" => (int)$row['flat_id'],

        "society_id" => (int)$row['society_id'],

        "society_name" => $row['society_name'],

        "tower_name" => $row['tower_name'],

        "flat_number" => $row['flat_number']

    ],
    "Flat selected successfully"
);
}
}
?>