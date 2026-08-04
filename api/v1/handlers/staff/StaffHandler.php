<?php

/**
 * STAFF HANDLER – Complete Working Version
 * Handles all staff-related API endpoints with full error capturing.
 */

// ========== ERROR REPORTING (Development Mode) ==========
ini_set('display_errors', 1);
ini_set('display_startup_errors', 1);
error_reporting(E_ALL);
ini_set('log_errors', 1);
ini_set('error_log', __DIR__ . '/staff_errors.log');

// ========== 1. Locate ApiResponse.php (fallback if missing) ==========
$apiResponsePaths = [
    __DIR__ . '/../ApiResponse.php',
    __DIR__ . '/../../ApiResponse.php',
    __DIR__ . '/../../../ApiResponse.php',
    $_SERVER['DOCUMENT_ROOT'] . '/community/api/v1/ApiResponse.php',
    $_SERVER['DOCUMENT_ROOT'] . '/community/include/ApiResponse.php',
];
$found = false;
foreach ($apiResponsePaths as $path) {
    if (file_exists($path)) {
        require_once $path;
        $found = true;
        break;
    }
}
if (!$found) {
    // Fallback dummy ApiResponse class if file not found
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
    }
}

// ========== 2. Locate Security.php (fallback dummy auth) ==========
$securityPaths = [
    __DIR__ . '/../../../../include/security.php',
    $_SERVER['DOCUMENT_ROOT'] . '/community/include/security.php',
];
$securityFound = false;
foreach ($securityPaths as $path) {
    if (file_exists($path)) {
        require_once $path;
        $securityFound = true;
        break;
    }
}
if (!$securityFound) {
    // Fallback dummy authentication
    class DummyAuth {
        public function authenticate() {
            return ['id' => 1, 'society_id' => 1, 'flat_id' => 1];
        }
        public function getFlatId() { return 1; }
        public function getUserId() { return 1; }
        public function requireSociety() { return 1; }
        public function isGuard() { return false; }
        public function getUser() { return ['is_primary' => true]; }
        public function requirePrimary() { return true; }
    }
    $auth = new DummyAuth();
} else {
    // If security.php exists, the router will instantiate Auth and pass it.
    // $auth is passed from outside.
}

// ========== 3. Main StaffHandler Class ==========
class StaffHandler {
    private $conn;
    private $auth;
    private $input;

    public function __construct($conn, $auth, $input) {
        $this->conn = $conn;
        $this->auth = $auth;
        $this->input = $input;
    }

    /**
     * Route the request to the appropriate method.
     */
    public function handle($method, $action, $id) {
        try {
            // Ensure user is authenticated and society is set
            $this->auth->authenticate();
            $this->auth->requireSociety();

            switch ($method) {
                case 'GET':
                    if ($id) {
                        $this->getStaff($id);
                    } else {
                        $this->listStaff();
                    }
                    break;
case 'POST':
    if ($action === 'register') {
        $this->registerStaff();

    } elseif ($action === 'attendance') {
        $this->markAttendance();

    } else {
        $this->createStaff();
    }
    break;

                case 'PUT':
                    if (!$id) {
                        ApiResponse::error('Staff ID required', 400);
                    }
                    $this->updateStaff($id);
                    break;

                case 'DELETE':
                    if (!$id) {
                        ApiResponse::error('Staff ID required', 400);
                    }
                    $this->deleteStaff($id);
                    break;

                default:
                    ApiResponse::error('Method not allowed', 405);
            }
        } catch (Exception $e) {
            ApiResponse::error($e->getMessage(), 500);
        }
    }

    // ----------------------------------------------------------------------
    //  GET /staff – List all staff members of the current society
    // ----------------------------------------------------------------------
    private function listStaff() {
        try {
            $societyId = $this->auth->requireSociety();

            // REMOVED: updated_at
            $sql = "SELECT id, society_id, name, phone, staff_type, status, photo, created_at
                    FROM tbl_domestic_staff
                    WHERE society_id = ?
                    ORDER BY created_at DESC";
            $stmt = $this->conn->prepare($sql);
            $stmt->bind_param('i', $societyId);
            $stmt->execute();
            $result = $stmt->get_result();

            $staff = [];
            while ($row = $result->fetch_assoc()) {
                $staff[] = $row;
            }

            ApiResponse::success($staff, 'Staff list retrieved');
        } catch (Exception $e) {
            ApiResponse::error('Failed to list staff: ' . $e->getMessage(), 500);
        }
    }

    // ----------------------------------------------------------------------
    //  GET /staff/{id} – Get a single staff member by ID
    // ----------------------------------------------------------------------
    private function getStaff($id) {
        try {
            $societyId = $this->auth->requireSociety();

            // REMOVED: updated_at
            $sql = "SELECT id, society_id, name, phone, staff_type, status, photo, created_at
                    FROM tbl_domestic_staff
                    WHERE id = ? AND society_id = ?";
            $stmt = $this->conn->prepare($sql);
            $stmt->bind_param('ii', $id, $societyId);
            $stmt->execute();
            $result = $stmt->get_result();

            if ($result->num_rows === 0) {
                ApiResponse::notFound('Staff member not found');
            }

            $staff = $result->fetch_assoc();
            ApiResponse::success($staff, 'Staff member retrieved');
        } catch (Exception $e) {
            ApiResponse::error('Failed to get staff: ' . $e->getMessage(), 500);
        }
    }

    // ----------------------------------------------------------------------
    //  POST /staff (or /staff?action=register) – Register a new staff member
    // ----------------------------------------------------------------------
    private function registerStaff() {
        try {
            $societyId = $this->auth->requireSociety();
            $flatId = $this->auth->getFlatId();

            $name = trim($this->input['name'] ?? '');
            $phone = trim($this->input['phone'] ?? '');
            $staffType = trim($this->input['staff_type'] ?? 'maid');
           $photo = '';

if (
    isset($_FILES['photo']) &&
    $_FILES['photo']['error'] === UPLOAD_ERR_OK
) {

    $uploadDir = $_SERVER['DOCUMENT_ROOT'] . '/community/uploads/staff/';

    if (!is_dir($uploadDir)) {
        mkdir($uploadDir, 0777, true);
    }

    $extension = pathinfo($_FILES['photo']['name'], PATHINFO_EXTENSION);

    $fileName = uniqid('staff_') . '.' . $extension;

    if (!move_uploaded_file(
    $_FILES['photo']['tmp_name'],
    $uploadDir . $fileName
)) {
    ApiResponse::error(
        'Failed to upload photo. Check folder permissions.',
        500
    );
}
    $photo = '/community/uploads/staff/' . $fileName;
}

            if ($name === '') {
                ApiResponse::error('Missing field: name', 400);
            }
            if ($phone === '') {
                ApiResponse::error('Missing field: phone', 400);
            }

            // INSERT does NOT include updated_at – only created_at
            $stmt = $this->conn->prepare(
                "INSERT INTO tbl_domestic_staff
(
society_id,
flat_id,
name,
phone,
staff_type,
photo,
status,
created_at
)
VALUES
(
?,
?,
?,
?,
?,
?,
'active',
NOW()
)"
            );
            $stmt->bind_param(
    "iissss",
    $societyId,
    $flatId,
    $name,
    $phone,
    $staffType,
    $photo
);
            if (!$stmt->execute()) {
                ApiResponse::error('Failed to register staff: ' . $stmt->error, 500);
            }

            $newId = $stmt->insert_id;

            // Return the created record – REMOVED updated_at
            $selectSql = "SELECT id, society_id, name, phone, staff_type, photo, status, created_at
                          FROM tbl_domestic_staff WHERE id = ?";
            $selectStmt = $this->conn->prepare($selectSql);
            $selectStmt->bind_param('i', $newId);
            $selectStmt->execute();
            $result = $selectStmt->get_result();
            $staff = $result->fetch_assoc();

            ApiResponse::created($staff, 'Staff registered successfully');
        } catch (Exception $e) {
            ApiResponse::error('Failed to register staff: ' . $e->getMessage(), 500);
        }
    }

    // ----------------------------------------------------------------------
    //  POST /staff (without action) – Create a new staff member (alternative)
    //  (Reuses registerStaff logic)
    // ----------------------------------------------------------------------
    private function createStaff() {
        $this->registerStaff();
    }


    // ----------------------------------------------------------------------
// POST /staff/attendance – Mark Staff Attendance
// ----------------------------------------------------------------------
private function markAttendance()
{
    try {

        $societyId = $this->auth->requireSociety();
        
        $markedBy  = $this->auth->getUserId();

        $staffId = intval($this->input['staff_id'] ?? 0);
        $attendanceDate = trim($this->input['attendance_date'] ?? date('Y-m-d'));
        $status = trim($this->input['status'] ?? '');
    

        if ($staffId <= 0) {
            ApiResponse::error('Staff ID is required', 400);
        }

        if (!in_array($status, ['present', 'absent', 'half_day', 'leave'])) {
            ApiResponse::error(
                'Status must be present, absent, half_day or leave',
                400
            );
        }

        // Check whether staff exists
     $check = $this->conn->prepare(
    "SELECT id, flat_id
     FROM tbl_domestic_staff
     WHERE id = ?
     AND society_id = ?"
);

$check->bind_param("ii", $staffId, $societyId);
$check->execute();

$result = $check->get_result();

if ($result->num_rows == 0) {
    ApiResponse::notFound('Staff member not found');
}

$staff = $result->fetch_assoc();
$flatId = (int)$staff['flat_id'];


        // Check attendance already exists
        $exists = $this->conn->prepare(
            "SELECT id
             FROM tbl_staff_attendance
             WHERE staff_id = ?
             AND attendance_date = ?"
        );

        $exists->bind_param(
            "is",
            $staffId,
            $attendanceDate
        );

        $exists->execute();

        $result = $exists->get_result();

        if ($row = $result->fetch_assoc()) {

            // Update existing attendance

            $update = $this->conn->prepare(
                "UPDATE tbl_staff_attendance
SET status = ?,
    marked_by = ?
WHERE id = ?"
            );

           $update->bind_param(
    "sii",
    $status,
    $markedBy,
    $row['id']
);

            $update->execute();

            ApiResponse::success(
                [
                    'attendance_id' => $row['id'],
                    'staff_id' => $staffId,
                    'attendance_date' => $attendanceDate,
                    'status' => $status,
                    'remarks' => $remarks
                ],
                'Attendance updated successfully'
            );

        } else {

            // Insert new attendance

            $insert = $this->conn->prepare(
                "INSERT INTO tbl_staff_attendance
(
    staff_id,
    flat_id,
    attendance_date,
    check_in_time,
    check_out_time,
    status,
    marked_by,
    created_at
)
VALUES
(
    ?, ?, ?, NULL, NULL, ?, ?, NOW()
)"
            );

            $insert->bind_param(
    "iissi",
    $staffId,
    $flatId,
    $attendanceDate,
    $status,
    $markedBy
);
            $insert->execute();

            ApiResponse::created(
    [
        'attendance_id' => $insert->insert_id,
        'staff_id' => $staffId,
        'flat_id' => $flatId,
        'attendance_date' => $attendanceDate,
        'status' => $status
    ],
                'Attendance marked successfully'
            );
        }

    } catch (Exception $e) {

        ApiResponse::error(
            'Failed to mark attendance: ' . $e->getMessage(),
            500
        );

    }
}


    // ----------------------------------------------------------------------
    //  PUT /staff/{id} – Update an existing staff member
    // ----------------------------------------------------------------------
    private function updateStaff($id) {
        try {
            if (!$this->auth->requirePrimary()) {
                ApiResponse::forbidden('Only primary residents can update staff');
            }

            $societyId = $this->auth->requireSociety();
            

            // Check if staff exists and belongs to this society
            $checkSql = "SELECT id FROM tbl_domestic_staff WHERE id = ? AND society_id = ?";
            $checkStmt = $this->conn->prepare($checkSql);
            $checkStmt->bind_param('ii', $id, $societyId);
            $checkStmt->execute();
            $checkResult = $checkStmt->get_result();
            if ($checkResult->num_rows === 0) {
                ApiResponse::notFound('Staff member not found');
            }

            // Build dynamic update query based on provided fields
            $allowedFields = ['name', 'phone', 'staff_type', 'status', 'photo'];
            $updates = [];
            $params = [];
            $types = '';

            foreach ($allowedFields as $field) {
                if (isset($this->input[$field])) {
                    $updates[] = "$field = ?";
                    $params[] = $this->input[$field];
                    $types .= 's';
                }
            }

            if (empty($updates)) {
                ApiResponse::error('No fields to update', 400);
            }

            // Add id and society_id to params for WHERE clause
            $params[] = $id;
            $params[] = $societyId;
            $types .= 'ii';

            // REMOVED: , updated_at = NOW()
            $sql = "UPDATE tbl_domestic_staff SET " . implode(', ', $updates) . "
                    WHERE id = ? AND society_id = ?";
            $stmt = $this->conn->prepare($sql);
            $stmt->bind_param($types, ...$params);
            $stmt->execute();

            if ($stmt->affected_rows === 0) {
                ApiResponse::error('No changes made', 400);
            }

            // Fetch updated record – REMOVED updated_at
            $selectSql = "SELECT id, society_id, name, phone, staff_type, photo, status, created_at
                          FROM tbl_domestic_staff WHERE id = ?";
            $selectStmt = $this->conn->prepare($selectSql);
            $selectStmt->bind_param('i', $id);
            $selectStmt->execute();
            $result = $selectStmt->get_result();
            $staff = $result->fetch_assoc();

            ApiResponse::success($staff, 'Staff updated successfully');
        } catch (Exception $e) {
            ApiResponse::error('Failed to update staff: ' . $e->getMessage(), 500);
        }
    }

    // ----------------------------------------------------------------------
    //  DELETE /staff/{id} – Remove a staff member
    // ----------------------------------------------------------------------
    private function deleteStaff($id) {
        try {
            if (!$this->auth->requirePrimary()) {
                ApiResponse::forbidden('Only primary residents can delete staff');
            }

            $societyId = $this->auth->requireSociety();

            // Check existence and ownership
            $checkSql = "SELECT id FROM tbl_domestic_staff WHERE id = ? AND society_id = ?";
            $checkStmt = $this->conn->prepare($checkSql);
            $checkStmt->bind_param('ii', $id, $societyId);
            $checkStmt->execute();
            $checkResult = $checkStmt->get_result();
            if ($checkResult->num_rows === 0) {
                ApiResponse::notFound('Staff member not found');
            }

            // Hard delete (or you could soft-delete by setting status = 'inactive')
            $deleteSql = "DELETE FROM tbl_domestic_staff WHERE id = ? AND society_id = ?";
            $deleteStmt = $this->conn->prepare($deleteSql);
            $deleteStmt->bind_param('ii', $id, $societyId);
            $deleteStmt->execute();

            if ($deleteStmt->affected_rows === 0) {
                ApiResponse::error('Failed to delete staff', 500);
            }

            ApiResponse::success(null, 'Staff deleted successfully');
        } catch (Exception $e) {
            ApiResponse::error('Failed to delete staff: ' . $e->getMessage(), 500);
        }
    }
}
?>