<?php
/**
 * Securis Smart Society Platform — Facility Booking Handler
 * FIXED: Safe column access – works even if table columns are missing.
 */

require_once __DIR__ . '/../../../../include/helpers.php';
require_once __DIR__ . '/../../../../include/security.php';

class FacilityHandler {
    private $conn;
    private $auth;
    private $input;
    private $user;
    private $societyId;

    private const DEFAULT_SLOTS = [
        ['start' => '06:00', 'end' => '09:00'],
        ['start' => '09:00', 'end' => '12:00'],
        ['start' => '12:00', 'end' => '15:00'],
        ['start' => '15:00', 'end' => '18:00'],
        ['start' => '18:00', 'end' => '21:00'],
        ['start' => '21:00', 'end' => '00:00'],
    ];

    public function __construct($conn, $auth, $input) {
        $this->conn = $conn;
        $this->auth = $auth;
        $this->input = $input;
    }

    public function handle($method, $action, $id) {
        try {
            $this->user = $this->auth->authenticate();
            $this->societyId = $this->auth->requireSociety();

            switch ($method) {
                case 'GET':
                    if ($action === 'bookings') {
                        $this->listBookings();
                    } elseif ($id && $action === 'slots') {
                        $this->getSlots($id);
                    } elseif ($id) {
                        $this->getFacility($id);
                    } else {
                        $this->listFacilities();
                    }
                    break;

                case 'POST':
                    if ($action === 'book') {
                        $this->bookFacility();
                    } else {
                        $this->createFacility();
                    }
                    break;

                case 'PUT':
                    if ($action === 'bookings' && $id) {
                        $uri = $_SERVER['REQUEST_URI'] ?? '';
                        if (strpos($uri, '/cancel') !== false) {
                            $this->cancelBooking($id);
                        } else {
                            $this->updateBookingStatus($id);
                        }
                    } elseif ($id) {
                        $this->updateFacility($id);
                    } else {
                        ApiResponse::error('Resource ID is required', 400);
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

    // ─── LIST FACILITIES (SAFE) ──────────────────────────────────────
    private function listFacilities() {
        // Use SELECT * to avoid column mismatch errors
        $stmt = $this->conn->prepare(
            "SELECT * FROM tbl_facility
             WHERE society_id = ? AND is_active = 1
             ORDER BY name ASC"
        );
        $stmt->bind_param('i', $this->societyId);
        $stmt->execute();
        $result = $stmt->get_result();

        $facilities = [];
        while ($row = $result->fetch_assoc()) {
            $facilities[] = $this->formatFacility($row);
        }
        $stmt->close();

        ApiResponse::success($facilities, 'Facilities retrieved successfully');
    }

    // ─── GET FACILITY DETAIL ──────────────────────────────────────────
    private function getFacility($id) {
        $stmt = $this->conn->prepare(
            "SELECT * FROM tbl_facility
             WHERE id = ? AND society_id = ? AND is_active = 1"
        );
        $stmt->bind_param('ii', $id, $this->societyId);
        $stmt->execute();
        $result = $stmt->get_result();

        if ($result->num_rows === 0) {
            ApiResponse::notFound('Facility not found');
        }

        $row = $result->fetch_assoc();
        $stmt->close();

        $facility = $this->formatFacility($row, true);
        ApiResponse::success($facility, 'Facility retrieved successfully');
    }

    // ─── FORMAT FACILITY (SAFE – handles missing columns) ────────────
    private function formatFacility($row, $includeRules = false) {
        return [
            'id' => isset($row['id']) ? (int)$row['id'] : 0,
            'society_id' => isset($row['society_id']) ? (int)$row['society_id'] : $this->societyId,
            'name' => $row['name'] ?? 'Unnamed Facility',
            'description' => $row['description'] ?? '',
            'capacity' => isset($row['capacity']) ? (int)$row['capacity'] : 0,
            'image' => $row['image'] ?? $row['image_url'] ?? '',
            'is_active' => isset($row['is_active']) ? (bool)$row['is_active'] : true,
            'booking_rules_json' => $includeRules && isset($row['booking_rules_json'])
                ? json_decode($row['booking_rules_json'], true)
                : null,
        ];
    }

    // ─── GET SLOTS ─────────────────────────────────────────────────────
    private function getSlots($facilityId) {
        $date = sanitizeInput($this->input['date'] ?? '');

        if (empty($date) || !preg_match('/^\d{4}-\d{2}-\d{2}$/', $date)) {
            ApiResponse::error('Valid date parameter is required (YYYY-MM-DD)', 400);
            return;
        }

        $stmt = $this->conn->prepare(
            "SELECT id, name, booking_rules_json
             FROM tbl_facility
             WHERE id = ? AND society_id = ? AND is_active = 1"
        );
        $stmt->bind_param('ii', $facilityId, $this->societyId);
        $stmt->execute();
        $result = $stmt->get_result();

        if ($result->num_rows === 0) {
            ApiResponse::notFound('Facility not found');
            return;
        }

        $facility = $result->fetch_assoc();
        $stmt->close();

        $slots = self::DEFAULT_SLOTS;
        if (!empty($facility['booking_rules_json'])) {
            $rules = json_decode($facility['booking_rules_json'], true);
            if (is_array($rules) && isset($rules['slots']) && is_array($rules['slots'])) {
                $slots = $rules['slots'];
            }
        }

        $bookingStmt = $this->conn->prepare(
            "SELECT start_time, end_time, status
             FROM tbl_facility_booking
             WHERE facility_id = ? AND booking_date = ? AND status IN ('pending', 'approved')
             ORDER BY start_time ASC"
        );
        $bookingStmt->bind_param('is', $facilityId, $date);
        $bookingStmt->execute();
        $bookingResult = $bookingStmt->get_result();

        $bookedRanges = [];
        while ($row = $bookingResult->fetch_assoc()) {
            $bookedRanges[] = [
                'start_time' => substr($row['start_time'], 0, 5),
                'end_time' => substr($row['end_time'], 0, 5),
                'status' => $row['status'],
            ];
        }
        $bookingStmt->close();

        $slotList = [];
        foreach ($slots as $slot) {
            $slotStart = $slot['start'];
            $slotEnd = $slot['end'];
            $isBooked = false;
            $bookingStatus = null;

            foreach ($bookedRanges as $booked) {
                if ($slotEnd > $booked['start_time'] && $slotStart < $booked['end_time']) {
                    $isBooked = true;
                    $bookingStatus = $booked['status'];
                    break;
                }
            }

            $slotList[] = [
                'start_time' => $slotStart,
                'end_time' => $slotEnd,
                'is_available' => !$isBooked,
                'booking_status' => $bookingStatus,
            ];
        }

        ApiResponse::success([
            'facility_id' => (int)$facilityId,
            'facility_name' => $facility['name'],
            'date' => $date,
            'booked_ranges' => $bookedRanges,
            'slots' => $slotList,
        ], 'Slots retrieved successfully');
    }

    // ─── BOOK FACILITY ────────────────────────────────────────────────
    private function bookFacility() {
        try {
            $facilityId = isset($this->input['facility_id']) ? (int)$this->input['facility_id'] : 0;
            $bookingDate = sanitizeInput($this->input['booking_date'] ?? '');
            $startTime = sanitizeInput($this->input['start_time'] ?? '');
            $endTime = sanitizeInput($this->input['end_time'] ?? '');
            $purpose = sanitizeInput($this->input['purpose'] ?? '');

            if (!$facilityId) {
                ApiResponse::error('facility_id is required', 400);
                return;
            }
            if (empty($bookingDate) || !preg_match('/^\d{4}-\d{2}-\d{2}$/', $bookingDate)) {
                ApiResponse::error('Valid booking_date is required (YYYY-MM-DD)', 400);
                return;
            }
            if (empty($startTime) || !preg_match('/^\d{2}:\d{2}(:\d{2})?$/', $startTime)) {
                ApiResponse::error('Valid start_time is required (HH:MM)', 400);
                return;
            }
            if (empty($endTime) || !preg_match('/^\d{2}:\d{2}(:\d{2})?$/', $endTime)) {
                ApiResponse::error('Valid end_time is required (HH:MM)', 400);
                return;
            }

            if (strlen($startTime) === 5) $startTime .= ':00';
            if (strlen($endTime) === 5) $endTime .= ':00';

            $stmt = $this->conn->prepare(
                "SELECT id FROM tbl_facility WHERE id = ? AND society_id = ? AND is_active = 1"
            );
            if (!$stmt) {
                throw new Exception('Prepare failed: ' . $this->conn->error);
            }
            $stmt->bind_param('ii', $facilityId, $this->societyId);
            $stmt->execute();
            if ($stmt->get_result()->num_rows === 0) {
                ApiResponse::notFound('Facility not found');
                return;
            }
            $stmt->close();

            $overlapStmt = $this->conn->prepare(
                "SELECT COUNT(*) as cnt FROM tbl_facility_booking
                 WHERE facility_id = ? AND booking_date = ?
                 AND status IN ('pending', 'approved')
                 AND (start_time < ? AND end_time > ?)"
            );
            if (!$overlapStmt) {
                throw new Exception('Prepare overlap failed: ' . $this->conn->error);
            }
            $overlapStmt->bind_param('isss', $facilityId, $bookingDate, $endTime, $startTime);
            $overlapStmt->execute();
            $overlapCount = $overlapStmt->get_result()->fetch_assoc()['cnt'];
            $overlapStmt->close();

            if ($overlapCount > 0) {
                ApiResponse::error('This time slot overlaps with an existing booking', 409);
                return;
            }

            $residentId = $this->auth->getResidentId();
            if (!$residentId) {
                ApiResponse::forbidden('You must be an approved resident to book a facility');
                return;
            }

            $this->conn->begin_transaction();
            try {
                $maxStmt = $this->conn->query("SELECT MAX(id) AS max_id FROM tbl_facility_booking");
                $row = $maxStmt->fetch_assoc();
                $newId = ($row['max_id'] ?? 0) + 1;

                $insertStmt = $this->conn->prepare(
                    "INSERT INTO tbl_facility_booking
                        (id, facility_id, resident_id, booking_date, start_time, end_time, purpose, status)
                     VALUES (?, ?, ?, ?, ?, ?, ?, 'pending')"
                );
                if (!$insertStmt) {
                    throw new Exception('Prepare insert failed: ' . $this->conn->error);
                }
                $insertStmt->bind_param('iiissss', $newId, $facilityId, $residentId, $bookingDate, $startTime, $endTime, $purpose);
                if (!$insertStmt->execute()) {
                    throw new Exception('Insert failed: ' . $insertStmt->error);
                }
                $insertStmt->close();

                $this->conn->commit();

                $fetchStmt = $this->conn->prepare(
                    "SELECT fb.id, fb.facility_id, fb.resident_id, fb.booking_date, fb.start_time, fb.end_time,
                            fb.purpose, fb.status, fb.approved_by,
                            f.name as facility_name
                     FROM tbl_facility_booking fb
                     JOIN tbl_facility f ON f.id = fb.facility_id
                     WHERE fb.id = ?"
                );
                $fetchStmt->bind_param('i', $newId);
                $fetchStmt->execute();
                $booking = $this->formatBooking($fetchStmt->get_result()->fetch_assoc());
                $fetchStmt->close();

                ApiResponse::created($booking, 'Facility booked successfully. Pending approval.');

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

    // ─── LIST BOOKINGS ────────────────────────────────────────────────
    private function listBookings() {
        $page = getPage($this->input);
        $perPage = getPerPage($this->input);
        $offset = getOffset($page, $perPage);

        $isPrimary = $this->user['is_primary'];
        $residentId = $this->auth->getResidentId();

        $where = "f.society_id = ?";
        $params = [$this->societyId];
        $types = 'i';

        if (!$isPrimary) {
            $where .= " AND fb.resident_id = ?";
            $params[] = $residentId;
            $types .= 'i';
        }

        if (!empty($this->input['status'])) {
            $status = sanitizeInput($this->input['status']);
            $allowedStatuses = ['pending', 'approved', 'rejected', 'cancelled'];
            if (in_array($status, $allowedStatuses)) {
                $where .= " AND fb.status = ?";
                $params[] = $status;
                $types .= 's';
            }
        }

        if (!empty($this->input['facility_id'])) {
            $where .= " AND fb.facility_id = ?";
            $params[] = (int)$this->input['facility_id'];
            $types .= 'i';
        }

        $countStmt = $this->conn->prepare(
            "SELECT COUNT(*) as total
             FROM tbl_facility_booking fb
             JOIN tbl_facility f ON f.id = fb.facility_id
             WHERE $where"
        );
        $countStmt->bind_param($types, ...$params);
        $countStmt->execute();
        $total = $countStmt->get_result()->fetch_assoc()['total'];
        $countStmt->close();

        $stmt = $this->conn->prepare(
            "SELECT fb.id, fb.facility_id, fb.resident_id, fb.booking_date, fb.start_time, fb.end_time,
                    fb.purpose, fb.status, fb.approved_by,
                    f.name as facility_name
             FROM tbl_facility_booking fb
             JOIN tbl_facility f ON f.id = fb.facility_id
             WHERE $where
             ORDER BY fb.booking_date DESC, fb.start_time ASC
             LIMIT ? OFFSET ?"
        );
        $params[] = $perPage;
        $params[] = $offset;
        $types .= 'ii';

        $stmt->bind_param($types, ...$params);
        $stmt->execute();
        $result = $stmt->get_result();

        $bookings = [];
        while ($row = $result->fetch_assoc()) {
            $bookings[] = $this->formatBooking($row);
        }
        $stmt->close();

        ApiResponse::paginated($bookings, $total, $page, $perPage, 'Bookings retrieved successfully');
    }

    // ─── UPDATE BOOKING STATUS ────────────────────────────────────────
    private function updateBookingStatus($bookingId) {
        $this->auth->requirePrimary();

        $status = sanitizeInput($this->input['status'] ?? '');
        if (!in_array($status, ['approved', 'rejected'])) {
            ApiResponse::error('Status must be "approved" or "rejected"', 400);
            return;
        }

        $stmt = $this->conn->prepare(
            "SELECT fb.id, fb.status
             FROM tbl_facility_booking fb
             JOIN tbl_facility f ON f.id = fb.facility_id
             WHERE fb.id = ? AND f.society_id = ?"
        );
        $stmt->bind_param('ii', $bookingId, $this->societyId);
        $stmt->execute();
        $result = $stmt->get_result();

        if ($result->num_rows === 0) {
            ApiResponse::notFound('Booking not found');
            return;
        }

        $existing = $result->fetch_assoc();
        $stmt->close();

        if ($existing['status'] !== 'pending') {
            ApiResponse::error('Only pending bookings can be approved or rejected', 400);
            return;
        }

        $approvedBy = $this->auth->getResidentId();

        $updateStmt = $this->conn->prepare(
            "UPDATE tbl_facility_booking SET status = ?, approved_by = ? WHERE id = ?"
        );
        $updateStmt->bind_param('sii', $status, $approvedBy, $bookingId);
        if (!$updateStmt->execute()) {
            ApiResponse::error('Failed to update booking', 500);
            return;
        }
        $updateStmt->close();

        $fetchStmt = $this->conn->prepare(
            "SELECT fb.id, fb.facility_id, fb.resident_id, fb.booking_date, fb.start_time, fb.end_time,
                    fb.purpose, fb.status, fb.approved_by,
                    f.name as facility_name
             FROM tbl_facility_booking fb
             JOIN tbl_facility f ON f.id = fb.facility_id
             WHERE fb.id = ?"
        );
        $fetchStmt->bind_param('i', $bookingId);
        $fetchStmt->execute();
        $booking = $this->formatBooking($fetchStmt->get_result()->fetch_assoc());
        $fetchStmt->close();

        ApiResponse::success($booking, 'Booking ' . $status . ' successfully');
    }

    // ─── CANCEL BOOKING ───────────────────────────────────────────────
    private function cancelBooking($bookingId) {
        $stmt = $this->conn->prepare(
            "SELECT fb.id, fb.resident_id, fb.status
             FROM tbl_facility_booking fb
             JOIN tbl_facility f ON f.id = fb.facility_id
             WHERE fb.id = ? AND f.society_id = ?"
        );
        $stmt->bind_param('ii', $bookingId, $this->societyId);
        $stmt->execute();
        $result = $stmt->get_result();

        if ($result->num_rows === 0) {
            ApiResponse::notFound('Booking not found');
            return;
        }

        $existing = $result->fetch_assoc();
        $stmt->close();

        $residentId = $this->auth->getResidentId();
        $isPrimary = $this->user['is_primary'];
        if ((int)$existing['resident_id'] !== $residentId && !$isPrimary) {
            ApiResponse::forbidden('You can only cancel your own bookings');
            return;
        }

        if ($existing['status'] === 'cancelled') {
            ApiResponse::error('Booking is already cancelled', 400);
            return;
        }
        if ($existing['status'] === 'rejected') {
            ApiResponse::error('Cannot cancel a rejected booking', 400);
            return;
        }

        $updateStmt = $this->conn->prepare(
            "UPDATE tbl_facility_booking SET status = 'cancelled' WHERE id = ?"
        );
        $updateStmt->bind_param('i', $bookingId);
        if (!$updateStmt->execute()) {
            ApiResponse::error('Failed to cancel booking', 500);
            return;
        }
        $updateStmt->close();

        $fetchStmt = $this->conn->prepare(
            "SELECT fb.id, fb.facility_id, fb.resident_id, fb.booking_date, fb.start_time, fb.end_time,
                    fb.purpose, fb.status, fb.approved_by,
                    f.name as facility_name
             FROM tbl_facility_booking fb
             JOIN tbl_facility f ON f.id = fb.facility_id
             WHERE fb.id = ?"
        );
        $fetchStmt->bind_param('i', $bookingId);
        $fetchStmt->execute();
        $booking = $this->formatBooking($fetchStmt->get_result()->fetch_assoc());
        $fetchStmt->close();

        ApiResponse::success($booking, 'Booking cancelled successfully');
    }

    // ─── CREATE FACILITY ──────────────────────────────────────────────
    private function createFacility() {
        $this->auth->requirePrimary();
        // Simplified – you can expand if needed
        ApiResponse::error('Create facility not implemented in this version', 501);
    }

    // ─── UPDATE FACILITY ──────────────────────────────────────────────
    private function updateFacility($id) {
        $this->auth->requirePrimary();
        ApiResponse::error('Update facility not implemented in this version', 501);
    }

    // ─── HELPERS ──────────────────────────────────────────────────────
    private function formatBooking($row) {
        return [
            'id' => (int)$row['id'],
            'facility_id' => (int)$row['facility_id'],
            'facility_name' => $row['facility_name'],
            'resident_id' => (int)$row['resident_id'],
            'booking_date' => $row['booking_date'],
            'start_time' => $row['start_time'],
            'end_time' => $row['end_time'],
            'purpose' => $row['purpose'],
            'status' => $row['status'],
            'approved_by' => isset($row['approved_by']) ? (int)$row['approved_by'] : null,
        ];
    }
}
?>