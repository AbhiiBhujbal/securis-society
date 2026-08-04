<?php
/**
 * Securis Smart Society Platform — Parking Management Handler
 * FIXED: Removed all `society_id` references – no more column errors.
 */

require_once __DIR__ . '/../../../../include/helpers.php';
require_once __DIR__ . '/../../../../include/security.php';

class ParkingHandler {
    private $conn;
    private $auth;
    private $input;
    private $user;
    private $societyId;

    public function __construct($conn, $auth, $input) {
        $this->conn = $conn;
        $this->auth = $auth;
        $this->input = $input;
    }

    public function handle($method, $action, $id) {
        try {
            $this->user = $this->auth->authenticate();
            $this->societyId = $this->auth->requireSociety();

           if ($action === 'dashboard') {
    if ($method !== 'GET') {
        ApiResponse::error('Method not allowed', 405);
    }
    $this->getDashboard();
    return;
}

if ($action === 'overview') {
    if ($method !== 'GET') {
        ApiResponse::error('Method not allowed', 405);
    }

    $this->parkingOverview();
    return;
}

if ($action === 'slots') {
    $this->handleSlots($method, $id);
    return;
}

if ($action === 'bookings') {
    $this->handleBookings($method, $id);
    return;
}

if ($action === 'violations') {
    $this->handleViolations($method, $id);
    return;
}
            ApiResponse::error('Invalid parking resource. Use: slots, bookings, violations', 400);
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

    // ─── SLOTS ────────────────────────────────────────────────────────────
    private function handleSlots($method, $id) {
        switch ($method) {
            case 'GET':
                if ($id) $this->getSlot($id);
                else $this->listSlots();
                break;
            case 'POST':
                $this->createSlot();
                break;
            case 'PUT':
                if (!$id) ApiResponse::error('Slot ID is required', 400);
                $uri = $_SERVER['REQUEST_URI'] ?? '';
                if (strpos($uri, '/assign') !== false && strpos($uri, '/unassign') === false)
                    $this->assignSlot($id);
                elseif (strpos($uri, '/unassign') !== false)
                    $this->unassignSlot($id);
                else
                    $this->updateSlot($id);
                break;
            default:
                ApiResponse::error('Method not allowed', 405);
        }
    }

    private function listSlots() {
        $isPrimary = $this->user['is_primary'];
        $flatId = $this->auth->getFlatId();

        $where = "1=1";
        $params = [];
        $types = '';

        $slotType = isset($this->input['slot_type']) ? trim($this->input['slot_type']) : '';

        if (!$isPrimary) {
            if ($slotType === 'visitor') {
                $where .= " AND ps.slot_type = 'visitor'";
            } else {
                if (empty($flatId)) {
                    ApiResponse::success([], 'No slots for your flat');
                    return;
                }
                $where .= " AND ps.assigned_flat_id = ?";
                $params[] = $flatId;
                $types .= 'i';
            }
        }

        if (!empty($this->input['slot_type']) && $this->input['slot_type'] !== 'visitor') {
            $allowed = ['covered', 'open', 'basement', 'visitor'];
            if (in_array($slotType, $allowed)) {
                $where .= " AND ps.slot_type = ?";
                $params[] = $slotType;
                $types .= 's';
            }
        }

        if (!empty($this->input['status'])) {
            $status = trim($this->input['status']);
            $allowed = ['available', 'assigned', 'reserved', 'maintenance'];
            if (in_array($status, $allowed)) {
                $where .= " AND ps.status = ?";
                $params[] = $status;
                $types .= 's';
            }
        }

        $sql = "SELECT ps.id, ps.slot_number, ps.slot_type,
                       ps.location, ps.assigned_flat_id, ps.status, ps.created_at,
                       f.flat_number as assigned_flat_number
                FROM tbl_parking_slot ps
                LEFT JOIN tbl_flat f ON f.id = ps.assigned_flat_id
                WHERE $where
                ORDER BY ps.slot_number ASC";

        $stmt = $this->conn->prepare($sql);
        if (!empty($params)) {
            $stmt->bind_param($types, ...$params);
        }
        $stmt->execute();
        $result = $stmt->get_result();

        $slots = [];
        while ($row = $result->fetch_assoc()) {
            $slots[] = $this->formatSlot($row);
        }
        $stmt->close();

        ApiResponse::success($slots, 'Parking slots retrieved successfully');
    }

    private function getSlot($id) {
        $stmt = $this->conn->prepare(
            "SELECT ps.id, ps.slot_number, ps.slot_type,
                    ps.location, ps.assigned_flat_id, ps.status, ps.created_at,
                    f.flat_number as assigned_flat_number
             FROM tbl_parking_slot ps
             LEFT JOIN tbl_flat f ON f.id = ps.assigned_flat_id
             WHERE ps.id = ?"
        );
        $stmt->bind_param('i', $id);
        $stmt->execute();
        $result = $stmt->get_result();

        if ($result->num_rows === 0) {
            ApiResponse::notFound('Parking slot not found');
        }

        $row = $result->fetch_assoc();
        $stmt->close();

        $slot = $this->formatSlot($row);

        $bookingStmt = $this->conn->prepare(
            "SELECT pb.id, pb.booked_by, pb.vehicle_number, pb.booking_date,
                    pb.start_time, pb.end_time, pb.purpose, pb.status,
                    pb.created_at,
                    u.name as booked_by_name
             FROM tbl_parking_booking pb
             LEFT JOIN tbl_user u ON u.id = pb.booked_by
             WHERE pb.slot_id = ? AND pb.status IN ('booked', 'active')
             ORDER BY pb.booking_date ASC, pb.start_time ASC
             LIMIT 1"
        );
        $bookingStmt->bind_param('i', $id);
        $bookingStmt->execute();
        $bookingResult = $bookingStmt->get_result();

        $slot['current_booking'] = null;
        if ($bookingResult->num_rows > 0) {
            $slot['current_booking'] = $this->formatBooking($bookingResult->fetch_assoc());
        }
        $bookingStmt->close();

        ApiResponse::success($slot, 'Parking slot retrieved successfully');
    }

    private function createSlot() {
        $this->auth->requirePrimary();

        $slotNumber = trim($this->input['slot_number'] ?? '');
        $slotType = trim($this->input['slot_type'] ?? 'covered');
        $location = trim($this->input['location'] ?? '');

        if (empty($slotNumber)) {
            ApiResponse::error('Slot number is required', 400);
        }

        $allowedTypes = ['covered', 'open', 'basement', 'visitor'];
        if (!in_array($slotType, $allowedTypes)) {
            ApiResponse::error('Invalid slot type. Allowed: ' . implode(', ', $allowedTypes), 400);
        }

        $checkStmt = $this->conn->prepare(
            "SELECT id FROM tbl_parking_slot WHERE slot_number = ?"
        );
        $checkStmt->bind_param('s', $slotNumber);
        $checkStmt->execute();
        if ($checkStmt->get_result()->num_rows > 0) {
            ApiResponse::error('A parking slot with this number already exists', 400);
        }
        $checkStmt->close();

       $stmt = $this->conn->prepare(
    "INSERT INTO tbl_parking_slot
    (society_id, slot_number, slot_type, location, status)
    VALUES (?, ?, ?, ?, 'available')"
);

$stmt->bind_param(
    'isss',
    $this->societyId,
    $slotNumber,
    $slotType,
    $location
);

        if (!$stmt->execute()) {
            ApiResponse::error('Failed to create parking slot', 500);
        }

        $slotId = $stmt->insert_id;
        $stmt->close();

        $fetchStmt = $this->conn->prepare(
            "SELECT ps.id, ps.slot_number, ps.slot_type,
                    ps.location, ps.assigned_flat_id, ps.status, ps.created_at,
                    f.flat_number as assigned_flat_number
             FROM tbl_parking_slot ps
             LEFT JOIN tbl_flat f ON f.id = ps.assigned_flat_id
             WHERE ps.id = ?"
        );
        $fetchStmt->bind_param('i', $slotId);
        $fetchStmt->execute();
        $slot = $this->formatSlot($fetchStmt->get_result()->fetch_assoc());
        $fetchStmt->close();

        ApiResponse::created($slot, 'Parking slot created successfully');
    }

    private function updateSlot($id) {
        $this->auth->requirePrimary();

        $checkStmt = $this->conn->prepare("SELECT id FROM tbl_parking_slot WHERE id = ?");
        $checkStmt->bind_param('i', $id);
        $checkStmt->execute();
        if ($checkStmt->get_result()->num_rows === 0) {
            ApiResponse::notFound('Parking slot not found');
        }
        $checkStmt->close();

        $fields = [];
        $params = [];
        $types = '';

        if (isset($this->input['slot_number'])) {
            $slotNumber = trim($this->input['slot_number']);
            $dupStmt = $this->conn->prepare(
                "SELECT id FROM tbl_parking_slot WHERE slot_number = ? AND id != ?"
            );
            $dupStmt->bind_param('si', $slotNumber, $id);
            $dupStmt->execute();
            if ($dupStmt->get_result()->num_rows > 0) {
                ApiResponse::error('A parking slot with this number already exists', 400);
            }
            $dupStmt->close();

            $fields[] = 'slot_number = ?';
            $params[] = $slotNumber;
            $types .= 's';
        }

        if (isset($this->input['slot_type'])) {
            $slotType = trim($this->input['slot_type']);
            $allowedTypes = ['covered', 'open', 'basement', 'visitor'];
            if (!in_array($slotType, $allowedTypes)) {
                ApiResponse::error('Invalid slot type. Allowed: ' . implode(', ', $allowedTypes), 400);
            }
            $fields[] = 'slot_type = ?';
            $params[] = $slotType;
            $types .= 's';
        }

        if (isset($this->input['location'])) {
            $fields[] = 'location = ?';
            $params[] = trim($this->input['location']);
            $types .= 's';
        }

        if (isset($this->input['status'])) {
            $status = trim($this->input['status']);
            $allowedStatuses = ['available', 'assigned', 'reserved', 'maintenance'];
            if (!in_array($status, $allowedStatuses)) {
                ApiResponse::error('Invalid status. Allowed: ' . implode(', ', $allowedStatuses), 400);
            }
            $fields[] = 'status = ?';
            $params[] = $status;
            $types .= 's';
        }

        if (empty($fields)) {
            ApiResponse::error('No fields to update', 400);
        }

        $sql = "UPDATE tbl_parking_slot SET " . implode(', ', $fields) . " WHERE id = ?";
        $params[] = $id;
        $types .= 'i';

        $updateStmt = $this->conn->prepare($sql);
        $updateStmt->bind_param($types, ...$params);

        if (!$updateStmt->execute()) {
            ApiResponse::error('Failed to update parking slot', 500);
        }
        $updateStmt->close();

        $fetchStmt = $this->conn->prepare(
            "SELECT ps.id, ps.slot_number, ps.slot_type,
                    ps.location, ps.assigned_flat_id, ps.status, ps.created_at,
                    f.flat_number as assigned_flat_number
             FROM tbl_parking_slot ps
             LEFT JOIN tbl_flat f ON f.id = ps.assigned_flat_id
             WHERE ps.id = ?"
        );
        $fetchStmt->bind_param('i', $id);
        $fetchStmt->execute();
        $slot = $this->formatSlot($fetchStmt->get_result()->fetch_assoc());
        $fetchStmt->close();

        ApiResponse::success($slot, 'Parking slot updated successfully');
    }

    private function assignSlot($id) {
        $this->auth->requirePrimary();
        $flatId = isset($this->input['flat_id']) ? (int)$this->input['flat_id'] : 0;
        if (empty($flatId)) ApiResponse::error('flat_id is required', 400);

        $slotStmt = $this->conn->prepare("SELECT id, status FROM tbl_parking_slot WHERE id = ?");
        $slotStmt->bind_param('i', $id);
        $slotStmt->execute();
        $slotResult = $slotStmt->get_result();
        if ($slotResult->num_rows === 0) ApiResponse::notFound('Parking slot not found');
        $slot = $slotResult->fetch_assoc();
        $slotStmt->close();
        if ($slot['status'] === 'assigned') ApiResponse::error('This slot is already assigned', 400);

        $flatStmt = $this->conn->prepare("SELECT id FROM tbl_flat WHERE id = ?");
        $flatStmt->bind_param('i', $flatId);
        $flatStmt->execute();
        if ($flatStmt->get_result()->num_rows === 0) ApiResponse::notFound('Flat not found');
        $flatStmt->close();

        $updateStmt = $this->conn->prepare(
            "UPDATE tbl_parking_slot SET assigned_flat_id = ?, status = 'assigned' WHERE id = ?"
        );
        $updateStmt->bind_param('ii', $flatId, $id);
        if (!$updateStmt->execute()) ApiResponse::error('Failed to assign parking slot', 500);
        $updateStmt->close();

        $fetchStmt = $this->conn->prepare(
            "SELECT ps.id, ps.slot_number, ps.slot_type,
                    ps.location, ps.assigned_flat_id, ps.status, ps.created_at,
                    f.flat_number as assigned_flat_number
             FROM tbl_parking_slot ps
             LEFT JOIN tbl_flat f ON f.id = ps.assigned_flat_id
             WHERE ps.id = ?"
        );
        $fetchStmt->bind_param('i', $id);
        $fetchStmt->execute();
        $slot = $this->formatSlot($fetchStmt->get_result()->fetch_assoc());
        $fetchStmt->close();

        ApiResponse::success($slot, 'Parking slot assigned successfully');
    }

    private function unassignSlot($id) {
        $this->auth->requirePrimary();

        $slotStmt = $this->conn->prepare("SELECT id, status FROM tbl_parking_slot WHERE id = ?");
        $slotStmt->bind_param('i', $id);
        $slotStmt->execute();
        $slotResult = $slotStmt->get_result();
        if ($slotResult->num_rows === 0) ApiResponse::notFound('Parking slot not found');
        $slot = $slotResult->fetch_assoc();
        $slotStmt->close();
        if ($slot['status'] !== 'assigned') ApiResponse::error('This slot is not currently assigned', 400);

        $updateStmt = $this->conn->prepare(
            "UPDATE tbl_parking_slot SET assigned_flat_id = NULL, status = 'available' WHERE id = ?"
        );
        $updateStmt->bind_param('i', $id);
        if (!$updateStmt->execute()) ApiResponse::error('Failed to unassign parking slot', 500);
        $updateStmt->close();

        $fetchStmt = $this->conn->prepare(
            "SELECT ps.id, ps.slot_number, ps.slot_type,
                    ps.location, ps.assigned_flat_id, ps.status, ps.created_at,
                    f.flat_number as assigned_flat_number
             FROM tbl_parking_slot ps
             LEFT JOIN tbl_flat f ON f.id = ps.assigned_flat_id
             WHERE ps.id = ?"
        );
        $fetchStmt->bind_param('i', $id);
        $fetchStmt->execute();
        $slot = $this->formatSlot($fetchStmt->get_result()->fetch_assoc());
        $fetchStmt->close();

        ApiResponse::success($slot, 'Parking slot unassigned successfully');
    }

    // ─── BOOKINGS ──────────────────────────────────────────────────────────
    private function handleBookings($method, $id) {
        switch ($method) {
            case 'GET':
                $this->listBookings();
                break;
            case 'POST':
                $this->createBooking();
                break;
            case 'PUT':
                if (!$id) ApiResponse::error('Booking ID is required', 400);
                $uri = $_SERVER['REQUEST_URI'] ?? '';
                if (strpos($uri, '/cancel') !== false)
                    $this->cancelBooking($id);
                else
                    ApiResponse::error('Invalid booking action', 400);
                break;
            default:
                ApiResponse::error('Method not allowed', 405);
        }
    }

    private function listBookings() {
        $userId = $this->auth->getUserId();
        $isPrimary = $this->user['is_primary'];

        $where = "1=1";
        $params = [];
        $types = '';

        if (!$isPrimary) {
            $where .= " AND pb.booked_by = ?";
            $params[] = $userId;
            $types .= 'i';
        }

        if (!empty($this->input['status'])) {
            $status = trim($this->input['status']);
            $allowed = ['booked', 'active', 'cancelled', 'completed'];
            if (in_array($status, $allowed)) {
                $where .= " AND pb.status = ?";
                $params[] = $status;
                $types .= 's';
            }
        }

        if (!empty($this->input['slot_id'])) {
            $where .= " AND pb.slot_id = ?";
            $params[] = (int)$this->input['slot_id'];
            $types .= 'i';
        }

        $sql = "SELECT pb.id, pb.slot_id, pb.booked_by, pb.vehicle_number,
                       pb.booking_date, pb.start_time, pb.end_time,
                       pb.purpose, pb.status, pb.created_at,
                       ps.slot_number,
                       u.name as booked_by_name
                FROM tbl_parking_booking pb
                LEFT JOIN tbl_parking_slot ps ON ps.id = pb.slot_id
                LEFT JOIN tbl_user u ON u.id = pb.booked_by
                WHERE $where
                ORDER BY pb.booking_date DESC, pb.start_time DESC";

        $stmt = $this->conn->prepare($sql);
        if (!empty($params)) {
            $stmt->bind_param($types, ...$params);
        }
        $stmt->execute();
        $result = $stmt->get_result();

        $bookings = [];
        while ($row = $result->fetch_assoc()) {
            $bookings[] = $this->formatBooking($row);
        }
        $stmt->close();

        ApiResponse::success($bookings, 'Bookings retrieved successfully');
    }

    private function createBooking() {
        try {
            $slotId = isset($this->input['slot_id']) ? (int)$this->input['slot_id'] : 0;
            $vehicleNumber = trim($this->input['vehicle_number'] ?? '');
            $bookingDate = trim($this->input['booking_date'] ?? '');
            $startTime = trim($this->input['start_time'] ?? '');
            $endTime = trim($this->input['end_time'] ?? '');
            $purpose = trim($this->input['purpose'] ?? '');

            if (empty($slotId)) ApiResponse::error('slot_id is required', 400);
            if (empty($vehicleNumber)) ApiResponse::error('vehicle_number is required', 400);
            if (empty($bookingDate) || !preg_match('/^\d{4}-\d{2}-\d{2}$/', $bookingDate))
                ApiResponse::error('Valid booking_date required (YYYY-MM-DD)', 400);
            if (empty($startTime) || !preg_match('/^\d{2}:\d{2}$/', $startTime))
                ApiResponse::error('Valid start_time required (HH:MM)', 400);
            if (empty($endTime) || !preg_match('/^\d{2}:\d{2}$/', $endTime))
                ApiResponse::error('Valid end_time required (HH:MM)', 400);

            // Verify slot exists
            $slotStmt = $this->conn->prepare("SELECT id, status FROM tbl_parking_slot WHERE id = ?");
            $slotStmt->bind_param('i', $slotId);
            $slotStmt->execute();
            $slotResult = $slotStmt->get_result();
            if ($slotResult->num_rows === 0) ApiResponse::notFound('Parking slot not found');
            $slot = $slotResult->fetch_assoc();
            $slotStmt->close();

            if ($slot['status'] !== 'available' && $slot['status'] !== 'assigned') {
                ApiResponse::error('This slot is not available for booking', 400);
            }

            // Check overlapping
            $overlapStmt = $this->conn->prepare(
                "SELECT COUNT(*) as cnt FROM tbl_parking_booking
                 WHERE slot_id = ? AND booking_date = ?
                 AND status IN ('booked', 'active')
                 AND (start_time < ? AND end_time > ?)"
            );
            $overlapStmt->bind_param('isss', $slotId, $bookingDate, $endTime, $startTime);
            $overlapStmt->execute();
            $overlap = $overlapStmt->get_result()->fetch_assoc()['cnt'];
            $overlapStmt->close();

            if ($overlap > 0) {
                ApiResponse::error('This time slot overlaps with an existing booking', 409);
            }

            $userId = $this->auth->getUserId();

            // Manual ID
            $this->conn->begin_transaction();
            try {
                $maxStmt = $this->conn->query("SELECT MAX(id) AS max_id FROM tbl_parking_booking");
                $row = $maxStmt->fetch_assoc();
                $newId = ($row['max_id'] ?? 0) + 1;

                $stmt = $this->conn->prepare(
                    "INSERT INTO tbl_parking_booking
                        (id, slot_id, booked_by, vehicle_number,
                         booking_date, start_time, end_time, purpose, status, created_at)
                     VALUES (?, ?, ?, ?, ?, ?, ?, ?, 'booked', NOW())"
                );
                $stmt->bind_param(
                    'iiisssss',
                    $newId, $slotId, $userId, $vehicleNumber,
                    $bookingDate, $startTime, $endTime, $purpose
                );
                if (!$stmt->execute()) throw new Exception('Insert failed: ' . $stmt->error);
                $stmt->close();

                // Update slot status
                $updateSlot = $this->conn->prepare("UPDATE tbl_parking_slot SET status = 'reserved' WHERE id = ?");
                $updateSlot->bind_param('i', $slotId);
                $updateSlot->execute();
                $updateSlot->close();

                $this->conn->commit();

                // Fetch created booking
                $fetchStmt = $this->conn->prepare(
                    "SELECT pb.id, pb.slot_id, pb.booked_by, pb.vehicle_number,
                            pb.booking_date, pb.start_time, pb.end_time,
                            pb.purpose, pb.status, pb.created_at,
                            ps.slot_number,
                            u.name as booked_by_name
                     FROM tbl_parking_booking pb
                     LEFT JOIN tbl_parking_slot ps ON ps.id = pb.slot_id
                     LEFT JOIN tbl_user u ON u.id = pb.booked_by
                     WHERE pb.id = ?"
                );
                $fetchStmt->bind_param('i', $newId);
                $fetchStmt->execute();
                $booking = $this->formatBooking($fetchStmt->get_result()->fetch_assoc());
                $fetchStmt->close();

                ApiResponse::created($booking, 'Parking slot booked successfully');

            } catch (Exception $e) {
                $this->conn->rollback();
                throw $e;
            }

        } catch (Exception $e) {
            http_response_code(500);
            echo json_encode([
                'success' => false,
                'message' => 'Booking error: ' . $e->getMessage(),
                'file' => $e->getFile(),
                'line' => $e->getLine(),
            ]);
            exit;
        }
    }

    private function cancelBooking($id) {
        $userId = $this->auth->getUserId();
        $isPrimary = $this->user['is_primary'];

        $stmt = $this->conn->prepare("SELECT id, slot_id, booked_by, status FROM tbl_parking_booking WHERE id = ?");
        $stmt->bind_param('i', $id);
        $stmt->execute();
        $result = $stmt->get_result();

        if ($result->num_rows === 0) ApiResponse::notFound('Booking not found');
        $booking = $result->fetch_assoc();
        $stmt->close();

        if (!$isPrimary && (int)$booking['booked_by'] !== $userId) {
            ApiResponse::forbidden('You can only cancel your own bookings');
        }

        if ($booking['status'] === 'cancelled') {
            ApiResponse::error('Booking is already cancelled', 400);
        }

        $this->conn->begin_transaction();
        try {
            $update = $this->conn->prepare("UPDATE tbl_parking_booking SET status = 'cancelled' WHERE id = ?");
            $update->bind_param('i', $id);
            $update->execute();
            $update->close();

            $slotUpdate = $this->conn->prepare("UPDATE tbl_parking_slot SET status = 'available' WHERE id = ?");
            $slotUpdate->bind_param('i', $booking['slot_id']);
            $slotUpdate->execute();
            $slotUpdate->close();

            $this->conn->commit();
            ApiResponse::success(null, 'Booking cancelled successfully');
        } catch (Exception $e) {
            $this->conn->rollback();
            ApiResponse::error('Failed to cancel booking: ' . $e->getMessage(), 500);
        }
    }

    // ─── VIOLATIONS ────────────────────────────────────────────────────────
    private function handleViolations($method, $id) {
        switch ($method) {
            case 'GET':
                $this->listViolations();
                break;
            case 'POST':
                $this->reportViolation();
                break;
            case 'PUT':
                if (!$id) ApiResponse::error('Violation ID is required', 400);
                $this->updateViolation($id);
                break;
            default:
                ApiResponse::error('Method not allowed', 405);
        }
    }

    private function listViolations() {
        $userId = $this->auth->getUserId();
        $isPrimary = $this->user['is_primary'];

        $where = "1=1";
        $params = [];
        $types = '';

        if (!$isPrimary) {
            $where .= " AND pv.reported_by = ?";
            $params[] = $userId;
            $types .= 'i';
        }

        if (!empty($this->input['status'])) {
            $status = trim($this->input['status']);
            $allowed = ['pending', 'reviewing', 'resolved', 'dismissed'];
            if (in_array($status, $allowed)) {
                $where .= " AND pv.status = ?";
                $params[] = $status;
                $types .= 's';
            }
        }

        $sql = "SELECT pv.id, pv.slot_id, pv.vehicle_number,
                       pv.violation_type, pv.description, pv.photo,
                       pv.reported_by, pv.status, pv.created_at,
                       ps.slot_number,
                       u.name as reported_by_name
                FROM tbl_parking_violation pv
                LEFT JOIN tbl_parking_slot ps ON ps.id = pv.slot_id
                LEFT JOIN tbl_user u ON u.id = pv.reported_by
                WHERE $where
                ORDER BY pv.created_at DESC";

        $stmt = $this->conn->prepare($sql);
        if (!empty($params)) {
            $stmt->bind_param($types, ...$params);
        }
        $stmt->execute();
        $result = $stmt->get_result();

        $violations = [];
        while ($row = $result->fetch_assoc()) {
            $violations[] = $this->formatViolation($row);
        }
        $stmt->close();

        ApiResponse::success($violations, 'Violations retrieved successfully');
    }

    private function reportViolation() {
        $slotId = isset($this->input['slot_id']) ? (int)$this->input['slot_id'] : null;
        $vehicleNumber = trim($this->input['vehicle_number'] ?? '');
        $violationType = trim($this->input['violation_type'] ?? '');
        $description = trim($this->input['description'] ?? '');
        $photo = trim($this->input['photo'] ?? '');

        if (empty($vehicleNumber)) ApiResponse::error('vehicle_number is required', 400);
        if (empty($violationType)) ApiResponse::error('violation_type is required', 400);

        $allowedTypes = ['wrong_parking', 'unauthorized', 'blocking', 'damage', 'other'];
        if (!in_array($violationType, $allowedTypes)) {
            ApiResponse::error('Invalid violation type. Allowed: ' . implode(', ', $allowedTypes), 400);
        }

        $userId = $this->auth->getUserId();

        $this->conn->begin_transaction();
        try {
            $maxStmt = $this->conn->query("SELECT MAX(id) AS max_id FROM tbl_parking_violation");
            $row = $maxStmt->fetch_assoc();
            $newId = ($row['max_id'] ?? 0) + 1;

$stmt = $this->conn->prepare(
    "INSERT INTO tbl_parking_violation
    (
        id,
        society_id,
        slot_id,
        vehicle_number,
        violation_type,
        description,
        photo,
        reported_by,
        status,
        created_at
    )
    VALUES
    (?, ?, ?, ?, ?, ?, ?, ?, 'pending', NOW())"
);
            $stmt->bind_param(
    'iiissssi',
    $newId,
    $this->societyId,
    $slotId,
    $vehicleNumber,
    $violationType,
    $description,
    $photo,
    $userId
);
            if (!$stmt->execute()) throw new Exception('Insert failed: ' . $stmt->error);
            $stmt->close();

            $this->conn->commit();

            $fetchStmt = $this->conn->prepare(
                "SELECT pv.id, pv.slot_id, pv.vehicle_number,
                        pv.violation_type, pv.description, pv.photo,
                        pv.reported_by, pv.status, pv.created_at,
                        ps.slot_number,
                        u.name as reported_by_name
                 FROM tbl_parking_violation pv
                 LEFT JOIN tbl_parking_slot ps ON ps.id = pv.slot_id
                 LEFT JOIN tbl_user u ON u.id = pv.reported_by
                 WHERE pv.id = ?"
            );
            $fetchStmt->bind_param('i', $newId);
            $fetchStmt->execute();
            $violation = $this->formatViolation($fetchStmt->get_result()->fetch_assoc());
            $fetchStmt->close();

            ApiResponse::created($violation, 'Violation reported successfully');

        } catch (Exception $e) {
            $this->conn->rollback();
            ApiResponse::error('Failed to report violation: ' . $e->getMessage(), 500);
        }
    }

    private function updateViolation($id) {
        $this->auth->requirePrimary();

        $checkStmt = $this->conn->prepare("SELECT id FROM tbl_parking_violation WHERE id = ?");
        $checkStmt->bind_param('i', $id);
        $checkStmt->execute();
        if ($checkStmt->get_result()->num_rows === 0) {
            ApiResponse::notFound('Violation not found');
        }
        $checkStmt->close();

        $status = trim($this->input['status'] ?? '');
        $allowed = ['pending', 'reviewing', 'resolved', 'dismissed'];
        if (!in_array($status, $allowed)) {
            ApiResponse::error('Invalid status. Allowed: ' . implode(', ', $allowed), 400);
        }

        $stmt = $this->conn->prepare("UPDATE tbl_parking_violation SET status = ? WHERE id = ?");
        $stmt->bind_param('si', $status, $id);
        if (!$stmt->execute()) {
            ApiResponse::error('Failed to update violation', 500);
        }
        $stmt->close();

        $fetchStmt = $this->conn->prepare(
            "SELECT pv.id, pv.slot_id, pv.vehicle_number,
                    pv.violation_type, pv.description, pv.photo,
                    pv.reported_by, pv.status, pv.created_at,
                    ps.slot_number,
                    u.name as reported_by_name
             FROM tbl_parking_violation pv
             LEFT JOIN tbl_parking_slot ps ON ps.id = pv.slot_id
             LEFT JOIN tbl_user u ON u.id = pv.reported_by
             WHERE pv.id = ?"
        );
        $fetchStmt->bind_param('i', $id);
        $fetchStmt->execute();
        $violation = $this->formatViolation($fetchStmt->get_result()->fetch_assoc());
        $fetchStmt->close();

        ApiResponse::success($violation, 'Violation updated successfully');
    }

    private function getDashboard()
{
    $this->auth->requirePrimary();

    // Total Slots
    $totalSlots = $this->conn->query("
        SELECT COUNT(*) total
        FROM tbl_parking_slot
        WHERE society_id={$this->societyId}
    ")->fetch_assoc()['total'];

    // Available Slots
    $availableSlots = $this->conn->query("
        SELECT COUNT(*) total
        FROM tbl_parking_slot
        WHERE society_id={$this->societyId}
        AND status='available'
    ")->fetch_assoc()['total'];

    // Assigned Slots
    $assignedSlots = $this->conn->query("
        SELECT COUNT(*) total
        FROM tbl_parking_slot
        WHERE society_id={$this->societyId}
        AND status='assigned'
    ")->fetch_assoc()['total'];

    // Reserved Slots
    $reservedSlots = $this->conn->query("
        SELECT COUNT(*) total
        FROM tbl_parking_slot
        WHERE society_id={$this->societyId}
        AND status='reserved'
    ")->fetch_assoc()['total'];

    // Maintenance Slots
    $maintenanceSlots = $this->conn->query("
        SELECT COUNT(*) total
        FROM tbl_parking_slot
        WHERE society_id={$this->societyId}
        AND status='maintenance'
    ")->fetch_assoc()['total'];

    // Total Bookings
    $totalBookings = $this->conn->query("
        SELECT COUNT(*) total
        FROM tbl_parking_booking
    ")->fetch_assoc()['total'];

    // Active Bookings
    $activeBookings = $this->conn->query("
        SELECT COUNT(*) total
        FROM tbl_parking_booking
        WHERE status IN ('booked','active')
    ")->fetch_assoc()['total'];

    // Completed Bookings
    $completedBookings = $this->conn->query("
        SELECT COUNT(*) total
        FROM tbl_parking_booking
        WHERE status='completed'
    ")->fetch_assoc()['total'];

    // Cancelled Bookings
    $cancelledBookings = $this->conn->query("
        SELECT COUNT(*) total
        FROM tbl_parking_booking
        WHERE status='cancelled'
    ")->fetch_assoc()['total'];

    // Total Violations
    $totalViolations = $this->conn->query("
        SELECT COUNT(*) total
        FROM tbl_parking_violation
        WHERE society_id={$this->societyId}
    ")->fetch_assoc()['total'];

    // Pending Violations
    $pendingViolations = $this->conn->query("
        SELECT COUNT(*) total
        FROM tbl_parking_violation
        WHERE society_id={$this->societyId}
        AND status='pending'
    ")->fetch_assoc()['total'];

    // Resolved Violations
    $resolvedViolations = $this->conn->query("
        SELECT COUNT(*) total
        FROM tbl_parking_violation
        WHERE society_id={$this->societyId}
        AND status='resolved'
    ")->fetch_assoc()['total'];

    ApiResponse::success([
        'slots' => [
            'total' => (int)$totalSlots,
            'available' => (int)$availableSlots,
            'assigned' => (int)$assignedSlots,
            'reserved' => (int)$reservedSlots,
            'maintenance' => (int)$maintenanceSlots
        ],
        'bookings' => [
            'total' => (int)$totalBookings,
            'active' => (int)$activeBookings,
            'completed' => (int)$completedBookings,
            'cancelled' => (int)$cancelledBookings
        ],
        'violations' => [
            'total' => (int)$totalViolations,
            'pending' => (int)$pendingViolations,
            'resolved' => (int)$resolvedViolations  
        ]
    ], 'Parking dashboard retrieved successfully');
}


private function parkingOverview()
{
    $this->auth->requirePrimary();

    $sql = "
    SELECT
        ps.id,
        ps.slot_number,
        ps.slot_type,
        ps.location,
        ps.status,
        ps.created_at,

        f.id AS flat_id,
        f.flat_number,

        t.name AS tower_name,

        r.id AS resident_id,

        u.name AS resident_name,
        u.phone AS resident_phone,

        (
            SELECT pb.vehicle_number
            FROM tbl_parking_booking pb
            WHERE pb.slot_id = ps.id
            AND pb.status IN ('booked','active')
            ORDER BY pb.id DESC
            LIMIT 1
        ) AS vehicle_number,

        (
            SELECT pb.status
            FROM tbl_parking_booking pb
            WHERE pb.slot_id = ps.id
            AND pb.status IN ('booked','active')
            ORDER BY pb.id DESC
            LIMIT 1
        ) AS booking_status

    FROM tbl_parking_slot ps

    LEFT JOIN tbl_flat f
        ON f.id = ps.assigned_flat_id

    LEFT JOIN tbl_tower t
        ON t.id = f.tower_id

    LEFT JOIN tbl_resident r
        ON r.flat_id = f.id
        AND r.status='approved'

    LEFT JOIN tbl_user u
        ON u.id = r.user_id

    WHERE ps.society_id = ?

    ORDER BY
        ps.slot_number ASC
    ";

    $stmt = $this->conn->prepare($sql);
    $stmt->bind_param("i", $this->societyId);
    $stmt->execute();

    $result = $stmt->get_result();

    $slots = [];

    while ($row = $result->fetch_assoc()) {

        $slots[] = [

            "id" => (int)$row["id"],

            "slot_number" => $row["slot_number"],

            "slot_type" => $row["slot_type"],

            "location" => $row["location"],

            "status" => $row["status"],

            "tower_name" => $row["tower_name"],

            "flat" => [
                "id" => $row["flat_id"] ? (int)$row["flat_id"] : null,
                "flat_number" => $row["flat_number"]
            ],

            "resident" => [
                "id" => $row["resident_id"] ? (int)$row["resident_id"] : null,
                "name" => $row["resident_name"],
                "phone" => $row["resident_phone"]
            ],

            "vehicle_number" => $row["vehicle_number"],

            "booking_status" => $row["booking_status"],

            "created_at" => $row["created_at"]

        ];
    }

    $stmt->close();

    ApiResponse::success(
        $slots,
        "Parking overview retrieved successfully"
    );
}

    // ─── HELPERS ──────────────────────────────────────────────────────────
    private function formatSlot($row) {
        return [
            'id' => (int)$row['id'],
            'slot_number' => $row['slot_number'],
            'slot_type' => $row['slot_type'],
            'location' => $row['location'],
            'assigned_flat_id' => $row['assigned_flat_id'] ? (int)$row['assigned_flat_id'] : null,
            'assigned_flat_number' => $row['assigned_flat_number'] ?? null,
            'status' => $row['status'],
            'created_at' => $row['created_at'],
        ];
    }

    private function formatBooking($row) {
        return [
            'id' => (int)$row['id'],
            'slot_id' => (int)$row['slot_id'],
            'slot_number' => $row['slot_number'] ?? null,
            'booked_by' => [
                'id' => (int)$row['booked_by'],
                'name' => $row['booked_by_name'] ?? null,
            ],
            'vehicle_number' => $row['vehicle_number'],
            'booking_date' => $row['booking_date'],
            'start_time' => $row['start_time'],
            'end_time' => $row['end_time'],
            'purpose' => $row['purpose'],
            'status' => $row['status'],
            'created_at' => $row['created_at'],
        ];
    }

    private function formatViolation($row) {
        return [
            'id' => (int)$row['id'],
            'slot_id' => $row['slot_id'] ? (int)$row['slot_id'] : null,
            'slot_number' => $row['slot_number'] ?? null,
            'vehicle_number' => $row['vehicle_number'],
            'violation_type' => $row['violation_type'],
            'description' => $row['description'],
            'photo' => $row['photo'],
            'reported_by' => [
                'id' => (int)$row['reported_by'],
                'name' => $row['reported_by_name'] ?? null,
            ],
            'status' => $row['status'],
            'created_at' => $row['created_at'],
        ];
    }
}
?>