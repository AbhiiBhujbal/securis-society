<?php
/**
 * Securis Smart Society Platform — Guard Dashboard Handler
 * Provides guard-specific dashboard data: expected visitors, staff entries, stats.
 */

require_once __DIR__ . '/../../../../include/security.php';
require_once __DIR__ . '/../../../../include/helpers.php';

class GuardHandler {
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
        $this->user = $this->auth->authenticate();
        $this->societyId = $this->auth->requireSociety();

        switch ($method) {
            case 'GET':
                switch ($action) {
                    case 'expected-visitors': $this->getExpectedVisitors(); break;
                    case 'recent-staff': $this->getRecentStaff(); break;
                    case 'stats':
                    case 'dashboard': $this->getStats(); break;
                    case 'shifts': $this->getShifts(); break;
                    case 'current-shift': $this->getCurrentShift(); break;
                    case 'recent-activity': $this->getActivityTimeline(); break;
                    case 'daily-report': $this->getDailyReport(); break;
                    case 'activity-timeline': $this->getActivityTimeline(); break;
                    case 'vehicle-log': $this->getVehicleLog(); break;
                    default: ApiResponse::notFound('Unknown guard action: ' . $action);
                }
                break;
            case 'POST':
                if ($action === 'shift') { $this->createShift(); break; }
                if ($action === 'vehicle-log') { $this->logVehicle(); break; }
                ApiResponse::notFound('Unknown guard action');
                break;
            case 'PUT':
                if ($id && $action === 'shifts') { $this->updateShift($id); break; }
                ApiResponse::notFound('Shift ID required');
                break;
            case 'DELETE':
                if ($id && $action === 'shifts') { $this->deleteShift($id); break; }
                ApiResponse::notFound('Shift ID required');
                break;
            default:
                ApiResponse::error('Method not allowed', 405);
        }
    }

    private function getExpectedVisitors() {
        $today = date('Y-m-d');
        $stmt = $this->conn->prepare(
            "SELECT v.id, v.name, v.phone, v.visitor_type, v.purpose, v.vehicle_number,
                    v.valid_from, v.valid_until, v.status, v.photo,
                    f.flat_number, t.name AS tower_name
             FROM tbl_visitor v
             JOIN tbl_flat f ON v.flat_id = f.id
             JOIN tbl_tower t ON f.tower_id = t.id
             WHERE v.society_id = ?
               AND v.status IN ('expected', 'approved')
               AND DATE(v.valid_from) <= ?
               AND (v.valid_until IS NULL OR DATE(v.valid_until) >= ?)
             ORDER BY v.valid_from ASC
             LIMIT 50"
        );
        $stmt->bind_param('iss', $this->societyId, $today, $today);
        $stmt->execute();
        $visitors = $stmt->get_result()->fetch_all(MYSQLI_ASSOC);
        $stmt->close();

        foreach ($visitors as &$v) {
            $v['id'] = (int)$v['id'];
            $v['flat'] = $v['tower_name'] . ' - ' . $v['flat_number'];
            unset($v['flat_number'], $v['tower_name']);
        }

        ApiResponse::success(['visitors' => $visitors]);
    }

    private function getRecentStaff() {
        $stmt = $this->conn->prepare(
            "SELECT se.id, se.staff_name, se.staff_type, se.phone, se.check_in, se.check_out,
                    f.flat_number, t.name AS tower_name
             FROM tbl_staff_entry se
             LEFT JOIN tbl_flat f ON se.flat_id = f.id
             LEFT JOIN tbl_tower t ON f.tower_id = t.id
             WHERE se.society_id = ?
             ORDER BY se.check_in DESC
             LIMIT 20"
        );
        $stmt->bind_param('i', $this->societyId);
        $stmt->execute();
        $entries = $stmt->get_result()->fetch_all(MYSQLI_ASSOC);
        $stmt->close();

        foreach ($entries as &$e) {
            $e['id'] = (int)$e['id'];
            $e['flat'] = $e['tower_name'] && $e['flat_number']
                ? $e['tower_name'] . ' - ' . $e['flat_number']
                : null;
            unset($e['flat_number'], $e['tower_name']);
        }

        ApiResponse::success(['staff_entries' => $entries]);
    }

    private function getStats() {
        $today = date('Y-m-d');

        // Visitors today (all statuses except expired/rejected)
        $stmt = $this->conn->prepare(
            "SELECT COUNT(*) as count FROM tbl_visitor
             WHERE society_id = ?
               AND DATE(created_at) = ?
               AND status NOT IN ('expired', 'rejected')"
        );
        $stmt->bind_param('is', $this->societyId, $today);
        $stmt->execute();
        $visitorsToday = (int)$stmt->get_result()->fetch_assoc()['count'];
        $stmt->close();

        // Staff currently checked in (check_in today, no check_out)
        $stmt = $this->conn->prepare(
            "SELECT COUNT(*) as count FROM tbl_staff_entry
             WHERE society_id = ?
               AND DATE(check_in) = ?
               AND check_out IS NULL"
        );
        $stmt->bind_param('is', $this->societyId, $today);
        $stmt->execute();
        $staffCheckedIn = (int)$stmt->get_result()->fetch_assoc()['count'];
        $stmt->close();

        // Packages pending
        $stmt = $this->conn->prepare(
            "SELECT COUNT(*) as count FROM tbl_package
             WHERE society_id = ? AND DATE(received_at) = ? AND status = 'received'"
        );
        $stmt->bind_param('is', $this->societyId, $today);
        $stmt->execute();
        $pendingPackages = (int)$stmt->get_result()->fetch_assoc()['count'];
        $stmt->close();

        // Emergency alerts today
        $stmt = $this->conn->prepare(
            "SELECT COUNT(*) as count FROM tbl_emergency_alert
             WHERE society_id = ? AND DATE(created_at) = ?"
        );
        $stmt->bind_param('is', $this->societyId, $today);
        $stmt->execute();
        $alerts = (int)$stmt->get_result()->fetch_assoc()['count'];
        $stmt->close();

        ApiResponse::success([
            'visitors_today' => $visitorsToday,
            'visitors_in' => $visitorsToday,
            'visitors_out' => 0,
            'staff_checked_in' => $staffCheckedIn,
            'staff_checkins' => $staffCheckedIn,
            'pending_packages' => $pendingPackages,
            'active_alerts' => $alerts,
            'vehicles_logged' => 0,
        ]);
    }

    private function getCurrentShift() {
        $today = date('Y-m-d');
        $now = date('H:i:s');
        $guardId = $this->user['id'];

        $stmt = $this->conn->prepare(
            "SELECT gs.*, u.name AS guard_name
             FROM tbl_guard_shift gs
             JOIN tbl_user u ON gs.guard_id = u.id
             WHERE gs.society_id = ? AND gs.guard_id = ? AND gs.date = ?
               AND gs.start_time <= ? AND gs.end_time >= ?
             LIMIT 1"
        );
        $stmt->bind_param('iisss', $this->societyId, $guardId, $today, $now, $now);
        $stmt->execute();
        $shift = $stmt->get_result()->fetch_assoc();
        $stmt->close();

        if ($shift) {
            $shift['id'] = (int)$shift['id'];
            $shift['guard_id'] = (int)$shift['guard_id'];
            $shift['is_active'] = true;
            ApiResponse::success($shift);
        } else {
            ApiResponse::success(['is_active' => false]);
        }
    }

    // ---- Guard Shift Management ----

    private function getShifts() {
        $date = $this->input['date'] ?? date('Y-m-d');
        $guardId = $this->input['guard_id'] ?? null;

        $where = "gs.society_id = ?";
        $params = [$this->societyId];
        $types = 'i';

        if ($guardId) {
            $where .= " AND gs.guard_id = ?";
            $params[] = (int)$guardId;
            $types .= 'i';
        }

        if ($date !== 'all') {
            $where .= " AND gs.date = ?";
            $params[] = $date;
            $types .= 's';
        }

        $stmt = $this->conn->prepare(
            "SELECT gs.*, u.name AS guard_name, u.phone AS guard_phone
             FROM tbl_guard_shift gs
             JOIN tbl_user u ON gs.guard_id = u.id
             WHERE $where
             ORDER BY gs.date DESC, gs.start_time ASC
             LIMIT 50"
        );
        $stmt->bind_param($types, ...$params);
        $stmt->execute();
        $shifts = $stmt->get_result()->fetch_all(MYSQLI_ASSOC);
        $stmt->close();

        foreach ($shifts as &$s) {
            $s['id'] = (int)$s['id'];
            $s['guard_id'] = (int)$s['guard_id'];
        }

        ApiResponse::success(['shifts' => $shifts]);
    }

    private function createShift() {
        $guardId = intval($this->input['guard_id'] ?? 0);
        $shiftType = $this->input['shift_type'] ?? 'morning';
        $startTime = $this->input['start_time'] ?? '06:00';
        $endTime = $this->input['end_time'] ?? '14:00';
        $date = $this->input['date'] ?? date('Y-m-d');

        if ($guardId <= 0) {
            ApiResponse::error('guard_id is required', 400);
        }

        $stmt = $this->conn->prepare(
            "INSERT INTO tbl_guard_shift (society_id, guard_id, shift_type, start_time, end_time, date, status)
             VALUES (?, ?, ?, ?, ?, ?, 'scheduled')"
        );
        $stmt->bind_param('iissss', $this->societyId, $guardId, $shiftType, $startTime, $endTime, $date);
        $stmt->execute();
        $shiftId = $stmt->insert_id;
        $stmt->close();

        ApiResponse::success(['id' => $shiftId, 'message' => 'Shift created']);
    }

    private function updateShift($id) {
        $fields = [];
        $params = [];
        $types = '';

        if (isset($this->input['status'])) {
            $fields[] = 'status = ?';
            $params[] = $this->input['status'];
            $types .= 's';
        }
        if (isset($this->input['handover_notes'])) {
            $fields[] = 'handover_notes = ?';
            $params[] = $this->input['handover_notes'];
            $types .= 's';
        }
        if (isset($this->input['start_time'])) {
            $fields[] = 'start_time = ?';
            $params[] = $this->input['start_time'];
            $types .= 's';
        }
        if (isset($this->input['end_time'])) {
            $fields[] = 'end_time = ?';
            $params[] = $this->input['end_time'];
            $types .= 's';
        }

        if (empty($fields)) {
            ApiResponse::error('No fields to update', 400);
        }

        $params[] = $id;
        $params[] = $this->societyId;
        $types .= 'ii';

        $sql = "UPDATE tbl_guard_shift SET " . implode(', ', $fields) . " WHERE id = ? AND society_id = ?";
        $stmt = $this->conn->prepare($sql);
        $stmt->bind_param($types, ...$params);
        $stmt->execute();
        $stmt->close();

        ApiResponse::success(['message' => 'Shift updated']);
    }

    private function deleteShift($id) {
        $stmt = $this->conn->prepare(
            "DELETE FROM tbl_guard_shift WHERE id = ? AND society_id = ? AND status = 'scheduled'"
        );
        $stmt->bind_param('ii', $id, $this->societyId);
        $stmt->execute();
        $affected = $stmt->affected_rows;
        $stmt->close();

        if ($affected === 0) {
            ApiResponse::error('Cannot delete active/completed shift', 400);
        }

        ApiResponse::success(['message' => 'Shift deleted']);
    }

    // ---- Daily Report ----
    private function getDailyReport() {
        $date = $this->input['date'] ?? date('Y-m-d');

        // Visitor counts by type
        $stmt = $this->conn->prepare(
            "SELECT visitor_type, status, COUNT(*) as count
             FROM tbl_visitor
             WHERE society_id = ? AND DATE(created_at) = ?
             GROUP BY visitor_type, status"
        );
        $stmt->bind_param('is', $this->societyId, $date);
        $stmt->execute();
        $visitorBreakdown = $stmt->get_result()->fetch_all(MYSQLI_ASSOC);
        $stmt->close();

        // Total visitors
        $totalVisitors = 0;
        $checkedIn = 0;
        $checkedOut = 0;
        $byType = [];
        foreach ($visitorBreakdown as $row) {
            $totalVisitors += (int)$row['count'];
            if ($row['status'] === 'checked_in') $checkedIn += (int)$row['count'];
            if ($row['status'] === 'checked_out') $checkedOut += (int)$row['count'];
            $type = $row['visitor_type'];
            $byType[$type] = ($byType[$type] ?? 0) + (int)$row['count'];
        }

        // Staff attendance
        $stmt = $this->conn->prepare(
            "SELECT COUNT(*) as total,
                    SUM(CASE WHEN check_out IS NOT NULL THEN 1 ELSE 0 END) as checked_out
             FROM tbl_staff_entry
             WHERE society_id = ? AND DATE(check_in) = ?"
        );
        $stmt->bind_param('is', $this->societyId, $date);
        $stmt->execute();
        $staffData = $stmt->get_result()->fetch_assoc();
        $stmt->close();

        // Packages
        $stmt = $this->conn->prepare(
            "SELECT COUNT(*) as total,
                    SUM(CASE WHEN status = 'collected' THEN 1 ELSE 0 END) as collected
             FROM tbl_package
             WHERE society_id = ? AND DATE(received_at) = ?"
        );
        $stmt->bind_param('is', $this->societyId, $date);
        $stmt->execute();
        $packageData = $stmt->get_result()->fetch_assoc();
        $stmt->close();

        // Visitor hourly distribution
        $stmt = $this->conn->prepare(
            "SELECT HOUR(created_at) as hour, COUNT(*) as count
             FROM tbl_visitor
             WHERE society_id = ? AND DATE(created_at) = ?
             GROUP BY HOUR(created_at)
             ORDER BY hour"
        );
        $stmt->bind_param('is', $this->societyId, $date);
        $stmt->execute();
        $hourlyData = $stmt->get_result()->fetch_all(MYSQLI_ASSOC);
        $stmt->close();

        $hourly = array_fill(0, 24, 0);
        foreach ($hourlyData as $h) {
            $hourly[(int)$h['hour']] = (int)$h['count'];
        }

        ApiResponse::success([
            'date' => $date,
            'visitors' => [
                'total' => $totalVisitors,
                'checked_in' => $checkedIn,
                'checked_out' => $checkedOut,
                'by_type' => $byType,
                'hourly' => $hourly,
            ],
            'staff' => [
                'total_entries' => (int)($staffData['total'] ?? 0),
                'checked_out' => (int)($staffData['checked_out'] ?? 0),
            ],
            'packages' => [
                'total' => (int)($packageData['total'] ?? 0),
                'collected' => (int)($packageData['collected'] ?? 0),
            ],
        ]);
    }

    // ---- Activity Timeline ----
    private function getActivityTimeline() {
        $date = $this->input['date'] ?? date('Y-m-d');
        $limit = min((int)($this->input['limit'] ?? 50), 100);

        // Combine visitors and staff entries into a timeline
        $sql = "
            (SELECT 'visitor' AS type, v.id, v.name AS title,
                    CONCAT(v.visitor_type, ' - ', v.purpose) AS description,
                    v.status, COALESCE(v.checked_in_at, v.created_at) AS event_time,
                    CONCAT(t.name, ' - ', f.flat_number) AS location
             FROM tbl_visitor v
             JOIN tbl_flat f ON v.flat_id = f.id
             JOIN tbl_tower t ON f.tower_id = t.id
             WHERE v.society_id = ? AND DATE(COALESCE(v.checked_in_at, v.created_at)) = ?)
            UNION ALL
            (SELECT 'staff_entry' AS type, se.id, se.staff_name AS title,
                    se.staff_type AS description,
                    CASE WHEN se.check_out IS NULL THEN 'checked_in' ELSE 'checked_out' END AS status,
                    COALESCE(se.check_out, se.check_in) AS event_time,
                    CONCAT(t.name, ' - ', f.flat_number) AS location
             FROM tbl_staff_entry se
             LEFT JOIN tbl_flat f ON se.flat_id = f.id
             LEFT JOIN tbl_tower t ON f.tower_id = t.id
             WHERE se.society_id = ? AND DATE(se.check_in) = ?)
            UNION ALL
            (SELECT 'package' AS type, p.id, p.courier_name AS title,
                    p.description, p.status,
                    p.received_at AS event_time,
                    CONCAT(t.name, ' - ', f.flat_number) AS location
             FROM tbl_package p
             JOIN tbl_flat f ON p.flat_id = f.id
             JOIN tbl_tower t ON f.tower_id = t.id
             WHERE p.society_id = ? AND DATE(p.received_at) = ?)
            ORDER BY event_time DESC
            LIMIT ?
        ";

        $stmt = $this->conn->prepare($sql);
        $stmt->bind_param('ississi',
            $this->societyId, $date,
            $this->societyId, $date,
            $this->societyId, $date,
            $limit
        );
        $stmt->execute();
        $timeline = $stmt->get_result()->fetch_all(MYSQLI_ASSOC);
        $stmt->close();

        foreach ($timeline as &$item) {
            $item['id'] = (int)$item['id'];
        }

        ApiResponse::success(['timeline' => $timeline, 'date' => $date]);
    }

    // ---- Vehicle Log ----
    private function getVehicleLog() {
        $date = $this->input['date'] ?? date('Y-m-d');

        $stmt = $this->conn->prepare(
            "SELECT v.id, v.name, v.vehicle_number, v.visitor_type, v.status,
                    v.checked_in_at, v.checked_out_at,
                    f.flat_number, t.name AS tower_name
             FROM tbl_visitor v
             JOIN tbl_flat f ON v.flat_id = f.id
             JOIN tbl_tower t ON f.tower_id = t.id
             WHERE v.society_id = ?
               AND v.vehicle_number IS NOT NULL
               AND v.vehicle_number != ''
               AND DATE(COALESCE(v.checked_in_at, v.created_at)) = ?
             ORDER BY COALESCE(v.checked_in_at, v.created_at) DESC
             LIMIT 50"
        );
        $stmt->bind_param('is', $this->societyId, $date);
        $stmt->execute();
        $vehicles = $stmt->get_result()->fetch_all(MYSQLI_ASSOC);
        $stmt->close();

        foreach ($vehicles as &$v) {
            $v['id'] = (int)$v['id'];
            $v['flat'] = $v['tower_name'] . ' - ' . $v['flat_number'];
            unset($v['flat_number'], $v['tower_name']);
        }

        ApiResponse::success(['vehicles' => $vehicles, 'date' => $date]);
    }

    private function logVehicle() {
        $vehicleNumber = sanitizeInput($this->input['vehicle_number'] ?? '');
        $flatId = intval($this->input['flat_id'] ?? 0);
        $purpose = sanitizeInput($this->input['purpose'] ?? 'Vehicle entry');
        $visitorName = sanitizeInput($this->input['name'] ?? 'Vehicle');

        if (empty($vehicleNumber)) {
            ApiResponse::error('Vehicle number is required', 400);
        }

        $stmt = $this->conn->prepare(
            "INSERT INTO tbl_visitor (society_id, flat_id, name, phone, purpose, vehicle_number,
                                      visitor_type, pre_registered, status, qr_code, pin_code, created_by, checked_in_at)
             VALUES (?, ?, ?, '', ?, ?, 'cab', 0, 'checked_in', ?, ?, ?, NOW())"
        );
        $qr = generateQRCode();
        $pin = generatePinCode();
        $userId = $this->user['id'];
        $stmt->bind_param('iisssssi',
            $this->societyId, $flatId, $visitorName, $purpose,
            $vehicleNumber, $qr, $pin, $userId
        );
        $stmt->execute();
        $id = $stmt->insert_id;
        $stmt->close();

        ApiResponse::created(['id' => $id, 'message' => 'Vehicle entry logged']);
    }
}
