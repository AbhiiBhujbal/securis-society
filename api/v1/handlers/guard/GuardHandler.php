<?php
/**
 * Guard Handler – Gatekeeper App (FIXED: no ApiAuth dependency, society_id fixed)
 */

error_reporting(E_ALL);
ini_set('display_errors', 1);
ini_set('log_errors', 1);
ini_set('error_log', __DIR__ . '/guard_errors.log');

require_once __DIR__ . '/../../../../include/security.php';
require_once __DIR__ . '/../../../../include/helpers.php';

// ----- Helper functions (if not defined elsewhere) -----
if (!function_exists('generateQRCode')) {
    function generateQRCode() { return 'QR' . strtoupper(bin2hex(random_bytes(6))); }
}
if (!function_exists('generatePinCode')) {
    function generatePinCode() { return str_pad(random_int(1000, 9999), 4, '0', STR_PAD_LEFT); }
}
if (!function_exists('validatePhone')) {
    function validatePhone($phone) { return preg_match('/^[0-9]{10}$/', $phone); }
}
if (!function_exists('sanitizeInput')) {
    function sanitizeInput($input) { return htmlspecialchars(strip_tags(trim($input)), ENT_QUOTES, 'UTF-8'); }
}
// Notification helper (if not exists)
if (!function_exists('sendNotification')) {
    function sendNotification($userId, $title, $message, $data = []) {
        // Placeholder – log or queue notification
        error_log("Notification: $title - $message");
        return true;
    }
}

class GuardHandler {
    private $conn;
    private $input;
    private $userId;
    private $societyId;
    private $isPrimary;

    public function __construct($conn, $input) {
        $this->conn = $conn;
        $this->input = $input;
        $this->societyId = 1; // 
    }

    public function handle($method, $action, $id) {
        try {
            
          // Login API should NOT require authentication
if (!($method === 'POST' && $action === 'login')) {

    $this->authenticate();

    $this->resolveSocietyId();

}

            // 3
            switch ($method) {
                case 'GET':
                    if ($action === 'staff-entry') {
                        $this->addStaffEntry(); // GET 
                    } elseif ($action === 'expected-visitors') {
                        $this->getExpectedVisitors();
                    } elseif ($action === 'checked-in-visitors') {
                        $this->getCheckedInVisitors();
                    } elseif ($action === 'checked-out-visitors') {
                        $this->getCheckedOutVisitors();
                    } elseif ($action === 'dashboard-stats') {
                        $this->getDashboardStats();
                    } elseif ($action === 'recent-activity') {
                        $this->getRecentActivity();
                    } elseif ($action === 'daily-report') {
                        $this->getDailyReport();
                    } elseif ($action === 'activity-timeline') {
                        $this->getActivityTimeline();
                    } elseif ($action === 'visitor-analytics') {
                        $this->getVisitorAnalytics();
                    } elseif ($action === 'visitor-log') {
                        $this->getVisitorLog();
                    } elseif ($action === 'flats') {
                        $this->getFlats();
                    } elseif ($action === 'staff-entries') {
                        $this->getStaffEntries();
                    } elseif ($action === 'staff-attendance') {
                        $this->getStaffAttendance();
                    } elseif ($action === 'vehicle-log') {
                        $this->getVehicleLog();
                    } 
                    
                    elseif ($action === 'current-shift') {
    $this->getCurrentShift();
}
elseif ($action === 'upcoming-shifts') {
    $this->getUpcomingShifts();
}
elseif ($action === 'shift-summary') {
    $this->getShiftSummary();
}else {
                        ApiResponse::notFound('Guard endpoint not found');
                    }
                    break;

                case 'POST':
                    if ($action === 'login') {

    $this->guardLogin();

}
                    elseif ($action === 'checkin' || $action === 'check-in') {
                        $this->checkInVisitor($id);
                    } elseif ($action === 'checkout' || $action === 'check-out') {
                        $this->checkOutVisitor($id);
                    } elseif ($action === 'walk-in') {
                        $this->walkIn();
                    } elseif ($action === 'staff-entry') {
                        $this->addStaffEntry();
                    } elseif ($action === 'staff-checkout' && $id) {
                        $this->staffCheckout($id);
                    } elseif ($action === 'register-vehicle') {
                        $this->registerVehicle();
                    } elseif ($action === 'vehicle-checkout' && $id) {
                        $this->vehicleCheckout($id);
                    } elseif ($action === 'log-package') {
                        $this->logPackage();
                    } 
                    elseif ($action === 'clock-in') {
    $this->clockIn();
}
elseif ($action === 'clock-out') {
    $this->clockOut();
}
elseif ($action === 'submit-handover') {
    $this->submitHandover();
}
else {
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
                'message' => 'Error: ' . $e->getMessage(),
                'file' => $e->getFile(),
                'line' => $e->getLine(),
            ]);
            exit;
        }
    }

    // ============================================================
    // AUTHENTICATION (session + token)
    // ============================================================
    private function authenticate() {
        if (session_status() === PHP_SESSION_NONE) session_start();
        if (!empty($_SESSION['user_id'])) {
            $this->userId = (int)$_SESSION['user_id'];
            $this->isPrimary = $_SESSION['is_primary'] ?? false;
            return;
        }

        $headers = getallheaders();
        $authHeader = $headers['Authorization'] ?? $headers['authorization'] ?? '';
        if (preg_match('/Bearer\s+(.+)/', $authHeader, $matches)) {
            $token = $matches[1];
            $this->authenticateWithToken($token);
            return;
        }

        ApiResponse::error('Unauthorized', 401);
    }



    private function authenticateWithToken($token) {

    $stmt = $this->conn->prepare("
    SELECT
        id,
        society_id
    FROM tbl_guard
    WHERE auth_token = ?
      AND status = 'active'
      AND (
            token_expires_at IS NULL
            OR token_expires_at > NOW()
      )
    LIMIT 1
");

    $stmt->bind_param("s", $token);
    $stmt->execute();

    $result = $stmt->get_result();

if ($row = $result->fetch_assoc()) {

    $this->userId = (int)$row['id'];

    $this->societyId = (int)$row['society_id'];

    $stmt->close();

    return;
}

    $stmt->close();
        // JWT decode (if library available)
        if (class_exists('\Firebase\JWT\JWT')) {
            try {
                $key = 'your-secret-key'; 
                $decoded = \Firebase\JWT\JWT::decode($token, new \Firebase\JWT\Key($key, 'HS256'));
                if (isset($decoded->user_id)) {
                    $this->userId = (int)$decoded->user_id;
                    return;
                }
            } catch (Exception $e) { /* invalid JWT */ }
        }

        // Check api_token column
        $colCheck = $this->conn->query("SHOW COLUMNS FROM tbl_user LIKE 'api_token'");
        if ($colCheck && $colCheck->num_rows > 0) {
            $stmt = $this->conn->prepare("SELECT id FROM tbl_user WHERE api_token = ? LIMIT 1");
            $stmt->bind_param('s', $token);
            $stmt->execute();
            $result = $stmt->get_result();
            if ($row = $result->fetch_assoc()) {
                $this->userId = (int)$row['id'];
                $stmt->close();
                return;
            }
            $stmt->close();
        }

        // Check remember_token
        $colCheck2 = $this->conn->query("SHOW COLUMNS FROM tbl_user LIKE 'remember_token'");
        if ($colCheck2 && $colCheck2->num_rows > 0) {
            $stmt = $this->conn->prepare("SELECT id FROM tbl_user WHERE remember_token = ? LIMIT 1");
            $stmt->bind_param('s', $token);
            $stmt->execute();
            $result = $stmt->get_result();
            if ($row = $result->fetch_assoc()) {
                $this->userId = (int)$row['id'];
                $stmt->close();
                return;
            }
            $stmt->close();
        }

        ApiResponse::error('Invalid or expired token', 401);
    }

    // ============================================================
    // RESOLVE SOCIETY_ID (without u.society_id)
    // ============================================================
    private function resolveSocietyId() {
        if (!isset($this->userId)) return;

        // 1) tbl_member से
        $check = $this->conn->query("SHOW TABLES LIKE 'tbl_member'");
        if ($check->num_rows > 0) {
            $stmt = $this->conn->prepare("SELECT society_id FROM tbl_member WHERE user_id = ? LIMIT 1");
            $stmt->bind_param('i', $this->userId);
            $stmt->execute();
            $result = $stmt->get_result();
            if ($row = $result->fetch_assoc()) {
                $this->societyId = (int)$row['society_id'];
                $stmt->close();
                return;
            }
            $stmt->close();
        }

        // 2) tbl_user 
        $colCheck = $this->conn->query("SHOW COLUMNS FROM tbl_user LIKE 'society_id'");
        if ($colCheck->num_rows > 0) {
            $stmt = $this->conn->prepare("SELECT society_id FROM tbl_user WHERE id = ? LIMIT 1");
            $stmt->bind_param('i', $this->userId);
            $stmt->execute();
            $result = $stmt->get_result();
            if ($row = $result->fetch_assoc()) {
                $this->societyId = (int)$row['society_id'];
                $stmt->close();
                return;
            }
            $stmt->close();
        }

        // 3) request 
        if (!empty($this->input['society_id'])) {
            $this->societyId = (int)$this->input['society_id'];
            return;
        }

        // 
    }

    // ============================================================
    // VISITOR FUNCTIONS 
    // ============================================================
    public function getExpectedVisitors() {
        $date = $this->input['date'] ?? 'today';
        $dateCondition = ($date == 'today') ? "DATE(valid_from) = CURDATE()" : "DATE(valid_from) >= CURDATE()";

        $stmt = $this->conn->prepare(
            "SELECT v.id, v.name, v.phone, v.purpose, v.visitor_type,
                    v.vehicle_number, v.valid_from, v.valid_until, v.status,
                    f.flat_number, t.name as tower_name
             FROM tbl_visitor v
             LEFT JOIN tbl_flat f ON f.id = v.flat_id
             LEFT JOIN tbl_tower t ON t.id = f.tower_id
             WHERE v.society_id = ?
             AND v.status IN ('expected', 'approved')
             AND $dateCondition
             ORDER BY v.valid_from ASC"
        );
        $stmt->bind_param('i', $this->societyId);
        $stmt->execute();
        $result = $stmt->get_result();

        $visitors = [];
        while ($row = $result->fetch_assoc()) {
            $row['id'] = (int)$row['id'];
            $visitors[] = $row;
        }

        ApiResponse::success([
            'expected_visitors' => $visitors,
            'count' => count($visitors)
        ], 'Expected visitors retrieved');
    }

    public function getCheckedInVisitors() {
        $stmt = $this->conn->prepare(
            "SELECT v.id, v.name, v.phone, v.purpose, v.visitor_type,
                    v.vehicle_number, v.checked_in_at, v.status,
                    f.flat_number, t.name as tower_name
             FROM tbl_visitor v
             LEFT JOIN tbl_flat f ON f.id = v.flat_id
             LEFT JOIN tbl_tower t ON t.id = f.tower_id
             WHERE v.society_id = ?
             AND v.status = 'checked_in'
             AND DATE(v.checked_in_at) = CURDATE()
             ORDER BY v.checked_in_at DESC"
        );
        $stmt->bind_param('i', $this->societyId);
        $stmt->execute();
        $result = $stmt->get_result();

        $visitors = [];
        while ($row = $result->fetch_assoc()) {
            $row['id'] = (int)$row['id'];
            $visitors[] = $row;
        }

        ApiResponse::success([
            'checked_in_visitors' => $visitors,
            'count' => count($visitors)
        ], 'Checked in visitors retrieved');
    }

    public function getCheckedOutVisitors() {
        $stmt = $this->conn->prepare(
            "SELECT v.id, v.name, v.phone, v.purpose, v.visitor_type,
                    v.vehicle_number, v.checked_out_at, v.status,
                    f.flat_number, t.name as tower_name
             FROM tbl_visitor v
             LEFT JOIN tbl_flat f ON f.id = v.flat_id
             LEFT JOIN tbl_tower t ON t.id = f.tower_id
             WHERE v.society_id = ?
             AND v.status = 'checked_out'
             AND DATE(v.checked_out_at) = CURDATE()
             ORDER BY v.checked_out_at DESC"
        );
        $stmt->bind_param('i', $this->societyId);
        $stmt->execute();
        $result = $stmt->get_result();

        $visitors = [];
        while ($row = $result->fetch_assoc()) {
            $row['id'] = (int)$row['id'];
            $visitors[] = $row;
        }

        ApiResponse::success([
            'checked_out_visitors' => $visitors,
            'count' => count($visitors)
        ], 'Checked out visitors retrieved');
    }

    public function getDashboardStats() {
        $expectedStmt = $this->conn->prepare(
            "SELECT COUNT(*) as count FROM tbl_visitor
             WHERE society_id = ? AND status IN ('expected', 'approved') AND DATE(valid_from) = CURDATE()"
        );
        $expectedStmt->bind_param('i', $this->societyId);
        $expectedStmt->execute();
        $expectedCount = $expectedStmt->get_result()->fetch_assoc()['count'];

        $checkedInStmt = $this->conn->prepare(
            "SELECT COUNT(*) as count FROM tbl_visitor
             WHERE society_id = ? AND status = 'checked_in' AND DATE(checked_in_at) = CURDATE()"
        );
        $checkedInStmt->bind_param('i', $this->societyId);
        $checkedInStmt->execute();
        $checkedInCount = $checkedInStmt->get_result()->fetch_assoc()['count'];

        $checkedOutStmt = $this->conn->prepare(
            "SELECT COUNT(*) as count FROM tbl_visitor
             WHERE society_id = ? AND status = 'checked_out' AND DATE(checked_out_at) = CURDATE()"
        );
        $checkedOutStmt->bind_param('i', $this->societyId);
        $checkedOutStmt->execute();
        $checkedOutCount = $checkedOutStmt->get_result()->fetch_assoc()['count'];

        ApiResponse::success([
            'expected' => (int)$expectedCount,
            'checked_in' => (int)$checkedInCount,
            'checked_out' => (int)$checkedOutCount,
            'total_today' => (int)$expectedCount + (int)$checkedInCount + (int)$checkedOutCount
        ], 'Dashboard stats retrieved');
    }

    public function getRecentActivity() {
        $limit = isset($this->input['limit']) ? (int)$this->input['limit'] : 10;

        $stmt = $this->conn->prepare(
            "SELECT v.id, v.name as person_name, v.purpose as description,
                    v.status as type, v.created_at, f.flat_number
             FROM tbl_visitor v
             LEFT JOIN tbl_flat f ON f.id = v.flat_id
             WHERE v.society_id = ?
             ORDER BY v.created_at DESC
             LIMIT ?"
        );
        $stmt->bind_param('ii', $this->societyId, $limit);
        $stmt->execute();
        $result = $stmt->get_result();

        $activities = [];
        while ($row = $result->fetch_assoc()) {
            $activities[] = [
                'id' => (int)$row['id'],
                'person_name' => $row['person_name'],
                'description' => $row['description'],
                'type' => $row['type'],
                'created_at' => $row['created_at'],
                'flat_number' => $row['flat_number']
            ];
        }

        ApiResponse::success($activities, 'Recent activity retrieved');
    }

    public function checkInVisitor($id) {
        $visitorId = $id ?: ($this->input['visitor_id'] ?? null);
        if (empty($visitorId)) ApiResponse::error('Visitor ID is required', 400);

        $checkStmt = $this->conn->prepare("SELECT id, status FROM tbl_visitor WHERE id = ? AND society_id = ?");
        $checkStmt->bind_param('ii', $visitorId, $this->societyId);
        $checkStmt->execute();
        $result = $checkStmt->get_result();
        if ($result->num_rows === 0) ApiResponse::notFound('Visitor not found');

        $visitor = $result->fetch_assoc();
        if ($visitor['status'] !== 'approved' && $visitor['status'] !== 'expected') {
            ApiResponse::error('Visitor must be in "approved" or "expected" status to check in');
        }

        $stmt = $this->conn->prepare(
            "UPDATE tbl_visitor SET status = 'checked_in', checked_in_at = NOW()
             WHERE id = ? AND society_id = ?"
        );
        $stmt->bind_param('ii', $visitorId, $this->societyId);
        if (!$stmt->execute()) ApiResponse::error('Failed to check in visitor', 500);

        ApiResponse::success([
            'id' => (int)$visitorId,
            'status' => 'checked_in',
            'checked_in_at' => date('Y-m-d H:i:s')
        ], 'Visitor checked in successfully');
    }

    public function checkOutVisitor($id) {
        $visitorId = $id ?: ($this->input['visitor_id'] ?? null);
        if (empty($visitorId)) ApiResponse::error('Visitor ID is required', 400);

        $checkStmt = $this->conn->prepare("SELECT id, status FROM tbl_visitor WHERE id = ? AND society_id = ?");
        $checkStmt->bind_param('ii', $visitorId, $this->societyId);
        $checkStmt->execute();
        $result = $checkStmt->get_result();
        if ($result->num_rows === 0) ApiResponse::notFound('Visitor not found');

        $visitor = $result->fetch_assoc();
        if ($visitor['status'] !== 'checked_in') {
            ApiResponse::error('Visitor must be in "checked_in" status to check out');
        }

        $stmt = $this->conn->prepare(
            "UPDATE tbl_visitor SET status = 'checked_out', checked_out_at = NOW()
             WHERE id = ? AND society_id = ?"
        );
        $stmt->bind_param('ii', $visitorId, $this->societyId);
        if (!$stmt->execute()) ApiResponse::error('Failed to check out visitor', 500);

        ApiResponse::success([
            'id' => (int)$visitorId,
            'status' => 'checked_out',
            'checked_out_at' => date('Y-m-d H:i:s')
        ], 'Visitor checked out successfully');
    }

    public function getDailyReport() {
        $date = $this->input['date'] ?? date('Y-m-d');

        $totalStmt = $this->conn->prepare(
            "SELECT COUNT(*) as total FROM tbl_visitor WHERE society_id = ? AND DATE(created_at) = ?"
        );
        $totalStmt->bind_param('is', $this->societyId, $date);
        $totalStmt->execute();
        $totalVisitors = $totalStmt->get_result()->fetch_assoc()['total'];

        $typeStmt = $this->conn->prepare(
            "SELECT visitor_type as type, COUNT(*) as count
             FROM tbl_visitor WHERE society_id = ? AND DATE(created_at) = ? GROUP BY visitor_type"
        );
        $typeStmt->bind_param('is', $this->societyId, $date);
        $typeStmt->execute();
        $visitorBreakdown = $typeStmt->get_result()->fetch_all(MYSQLI_ASSOC);

        $hourStmt = $this->conn->prepare(
            "SELECT HOUR(created_at) as hour, COUNT(*) as count
             FROM tbl_visitor WHERE society_id = ? AND DATE(created_at) = ? GROUP BY HOUR(created_at) ORDER BY hour ASC"
        );
        $hourStmt->bind_param('is', $this->societyId, $date);
        $hourStmt->execute();
        $peakHours = $hourStmt->get_result()->fetch_all(MYSQLI_ASSOC);

        $formattedHours = [];
        foreach ($peakHours as $hour) {
            $formattedHours[] = [
                'hour' => sprintf('%02d:00 - %02d:00', $hour['hour'], $hour['hour'] + 1),
                'count' => (int)$hour['count']
            ];
        }

        $staffStmt = $this->conn->prepare(
            "SELECT COUNT(*) as count FROM tbl_staff_entry WHERE society_id = ? AND DATE(check_in) = ?"
        );
        $staffStmt->bind_param('is', $this->societyId, $date);
        $staffStmt->execute();
        $staffPresentCount = $staffStmt->get_result()->fetch_assoc()['count'];

       // Packages received today
$packageStmt = $this->conn->prepare("
    SELECT COUNT(*) AS count
    FROM tbl_package
    WHERE society_id = ?
      AND DATE(received_at) = ?
      AND status IN ('received','notified')
");

$packageStmt->bind_param("is", $this->societyId, $date);
$packageStmt->execute();

$packagesCount = (int)$packageStmt
    ->get_result()
    ->fetch_assoc()['count'];

$packageStmt->close();

$incidentsCount = 0;

        ApiResponse::success([
            'total_visitors' => (int)$totalVisitors,
            'staff_present' => (int)$staffPresentCount,
            'packages_received' => $packagesCount,
            'incidents' => $incidentsCount,
            'visitor_breakdown' => $visitorBreakdown,
            'peak_hours' => $formattedHours,
            'date' => $date
        ], 'Daily report retrieved');
    }

    public function getActivityTimeline() {
        $limit = isset($this->input['limit']) ? (int)$this->input['limit'] : 50;
        $type = $this->input['type'] ?? 'all';

        $activities = [];

        if ($type == 'all' || $type == 'visitor') {
            $stmt1 = $this->conn->prepare(
                "SELECT 'visitor_in' as type, v.name as person_name,
                        CONCAT(v.name, ' checked in') as description,
                        v.checked_in_at as created_at, f.flat_number as details
                 FROM tbl_visitor v
                 LEFT JOIN tbl_flat f ON f.id = v.flat_id
                 WHERE v.society_id = ? AND v.checked_in_at IS NOT NULL"
            );
            $stmt1->bind_param('i', $this->societyId);
            $stmt1->execute();
            $result1 = $stmt1->get_result();
            while ($row = $result1->fetch_assoc()) $activities[] = $row;

            $stmt2 = $this->conn->prepare(
                "SELECT 'visitor_out' as type, v.name as person_name,
                        CONCAT(v.name, ' checked out') as description,
                        v.checked_out_at as created_at, f.flat_number as details
                 FROM tbl_visitor v
                 LEFT JOIN tbl_flat f ON f.id = v.flat_id
                 WHERE v.society_id = ? AND v.checked_out_at IS NOT NULL"
            );
            $stmt2->bind_param('i', $this->societyId);
            $stmt2->execute();
            $result2 = $stmt2->get_result();
            while ($row = $result2->fetch_assoc()) $activities[] = $row;
        }

        usort($activities, function($a, $b) {
            $timeA = strtotime($a['created_at'] ?? '1970-01-01');
            $timeB = strtotime($b['created_at'] ?? '1970-01-01');
            return $timeB - $timeA;
        });
        $activities = array_slice($activities, 0, $limit);

        ApiResponse::success($activities, 'Activity timeline retrieved');
    }

    public function getVisitorAnalytics() {
        $days = isset($this->input['days']) ? (int)$this->input['days'] : 7;
        $startDate = date('Y-m-d', strtotime("-$days days"));
        $endDate = date('Y-m-d');

        $totalStmt = $this->conn->prepare(
            "SELECT COUNT(*) as total FROM tbl_visitor WHERE society_id = ? AND DATE(created_at) BETWEEN ? AND ?"
        );
        $totalStmt->bind_param('iss', $this->societyId, $startDate, $endDate);
        $totalStmt->execute();
        $totalVisitors = $totalStmt->get_result()->fetch_assoc()['total'];

        $checkedInStmt = $this->conn->prepare(
            "SELECT COUNT(*) as total FROM tbl_visitor WHERE society_id = ? AND status = 'checked_in' AND DATE(checked_in_at) BETWEEN ? AND ?"
        );
        $checkedInStmt->bind_param('iss', $this->societyId, $startDate, $endDate);
        $checkedInStmt->execute();
        $totalCheckedIn = $checkedInStmt->get_result()->fetch_assoc()['total'];

        $dailyStmt = $this->conn->prepare(
            "SELECT DATE(created_at) as date, COUNT(*) as count
             FROM tbl_visitor WHERE society_id = ? AND DATE(created_at) BETWEEN ? AND ? GROUP BY DATE(created_at) ORDER BY date ASC"
        );
        $dailyStmt->bind_param('iss', $this->societyId, $startDate, $endDate);
        $dailyStmt->execute();
        $dailyVisitors = $dailyStmt->get_result()->fetch_all(MYSQLI_ASSOC);

        $typeStmt = $this->conn->prepare(
            "SELECT visitor_type as type, COUNT(*) as count
             FROM tbl_visitor WHERE society_id = ? AND DATE(created_at) BETWEEN ? AND ? GROUP BY visitor_type"
        );
        $typeStmt->bind_param('iss', $this->societyId, $startDate, $endDate);
        $typeStmt->execute();
        $typeBreakdown = $typeStmt->get_result()->fetch_all(MYSQLI_ASSOC);

        ApiResponse::success([
            'total_visitors' => (int)$totalVisitors,
            'total_checked_in' => (int)$totalCheckedIn,
            'total_rejected' => 0,
            'avg_per_day' => $days > 0 ? round($totalVisitors / $days) : 0,
            'busiest_day' => '',
            'busiest_hour' => 'N/A',
            'daily_visitors' => $dailyVisitors,
            'type_breakdown' => $typeBreakdown
        ], 'Visitor analytics retrieved');
    }

    public function getVisitorLog() {
        $page = isset($this->input['page']) ? (int)$this->input['page'] : 1;
        $limit = isset($this->input['limit']) ? (int)$this->input['limit'] : 20;
        $offset = ($page - 1) * $limit;
        $date = $this->input['date'] ?? date('Y-m-d');

        $stmt = $this->conn->prepare(
            "SELECT v.id, v.name, v.phone, v.purpose, v.visitor_type, v.status,
                    v.valid_from, v.valid_until, v.checked_in_at, v.checked_out_at,
                    v.created_at, v.approved_by, f.flat_number, t.name as tower_name
             FROM tbl_visitor v
             LEFT JOIN tbl_flat f ON f.id = v.flat_id
             LEFT JOIN tbl_tower t ON t.id = f.tower_id
             WHERE v.society_id = ? AND DATE(v.created_at) = ?
             ORDER BY v.created_at DESC
             LIMIT ? OFFSET ?"
        );
        $stmt->bind_param('isii', $this->societyId, $date, $limit, $offset);
        $stmt->execute();
        $result = $stmt->get_result();

        $visitors = [];
        while ($row = $result->fetch_assoc()) {
            $row['id'] = (int)$row['id'];
            $visitors[] = $row;
        }

        ApiResponse::success([
            'visitors' => $visitors,
            'total' => count($visitors),
            'page' => $page,
            'limit' => $limit,
            'total_pages' => 1
        ], 'Visitor log retrieved');
    }

    public function getFlats() {
        $stmt = $this->conn->prepare(
            "SELECT f.id, f.flat_number, t.name as tower_name
             FROM tbl_flat f
             LEFT JOIN tbl_tower t ON t.id = f.tower_id
             WHERE t.society_id = ?
             ORDER BY t.name, f.flat_number"
        );
        $stmt->bind_param('i', $this->societyId);
        $stmt->execute();
        $result = $stmt->get_result();

        $flats = [];
        while ($row = $result->fetch_assoc()) {
            $flats[] = [
                'id' => (int)$row['id'],
                'flat_number' => $row['flat_number'],
                'tower_name' => $row['tower_name']
            ];
        }

        ApiResponse::success($flats, 'Flats retrieved successfully');
    }

    public function walkIn() {
        $name = $this->input['name'] ?? '';
        $phone = $this->input['phone'] ?? '';
        $purpose = $this->input['purpose'] ?? '';
        $vehicleNumber = $this->input['vehicle_number'] ?? '';
        $visitorType = $this->input['visitor_type'] ?? 'guest';
        $flatId = $this->input['flat_id'] ?? 0;

        if (empty($name)) ApiResponse::error('Visitor name is required');
        if (empty($phone) || !validatePhone($phone)) ApiResponse::error('Valid phone number is required');
        if ($flatId <= 0) ApiResponse::error('Valid flat ID is required');

        $validFrom = date('Y-m-d H:i:s');
        $validUntil = date('Y-m-d H:i:s', strtotime('+2 hours'));
        $preRegistered = 0;
        $status = 'expected';

        $qrCode = generateQRCode();
        $pinCode = generatePinCode();

        $stmt = $this->conn->prepare(
            "INSERT INTO tbl_visitor
             (society_id, flat_id, name, phone, purpose, vehicle_number, visitor_type,
              pre_registered, qr_code, pin_code, valid_from, valid_until, status, created_by)
             VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)"
        );
        $stmt->bind_param(
            'iisssssisssssi',
            $this->societyId, $flatId, $name, $phone, $purpose, $vehicleNumber, $visitorType,
            $preRegistered, $qrCode, $pinCode, $validFrom, $validUntil, $status, $this->userId
        );

      if (!$stmt->execute()) {
    die($stmt->error);
}

        $visitorId = $stmt->insert_id;
        ApiResponse::created([
            'id' => $visitorId,
            'name' => $name,
            'phone' => $phone,
            'purpose' => $purpose,
            'vehicle_number' => $vehicleNumber,
            'visitor_type' => $visitorType,
            'qr_code' => $qrCode,
            'pin_code' => $pinCode,
            'valid_from' => $validFrom,
            'valid_until' => $validUntil,
            'status' => $status
        ], 'Walk-in visitor registered successfully');
    }

    // ================= STAFF FUNCTIONS =================

    public function getStaffEntries() {
        $stmt = $this->conn->prepare(
            "SELECT se.id, se.staff_name, se.staff_type, se.phone, se.flat_id,
                    se.check_in, se.check_out, se.created_at,
                    f.flat_number
             FROM tbl_staff_entry se
             LEFT JOIN tbl_flat f ON f.id = se.flat_id
             WHERE se.society_id = ?
             ORDER BY se.check_in DESC"
        );
        $stmt->bind_param('i', $this->societyId);
        $stmt->execute();
        $result = $stmt->get_result();

        $entries = [];
        while ($row = $result->fetch_assoc()) {
            $row['id'] = (int)$row['id'];
            $entries[] = $row;
        }

        ApiResponse::success($entries, 'Staff entries retrieved');
    }

    public function addStaffEntry() {
        try {
            $staffName = $this->input['staff_name'] ?? '';
            $staffType = $this->input['staff_type'] ?? 'maid';
            $phone = $this->input['phone'] ?? '';
            $flatId = (int)($this->input['flat_id'] ?? 0);

            if (empty($staffName)) {
                ApiResponse::error('Staff name is required', 400);
                return;
            }

            if ($flatId > 0) {
                $flatCheck = $this->conn->prepare("SELECT id FROM tbl_flat WHERE id = ?");
                $flatCheck->bind_param('i', $flatId);
                $flatCheck->execute();
                if ($flatCheck->get_result()->num_rows === 0) {
                    ApiResponse::error('Invalid flat ID', 400);
                    return;
                }
            }

            // Table creation with IF NOT EXISTS (safe)
            $this->conn->query(
                "CREATE TABLE IF NOT EXISTS tbl_staff_entry (
                    id INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
                    society_id INT NOT NULL,
                    staff_name VARCHAR(100) NOT NULL,
                    staff_type VARCHAR(30) DEFAULT 'maid',
                    phone VARCHAR(15),
                    flat_id INT DEFAULT NULL,
                    check_in DATETIME,
                    check_out DATETIME,
                    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
                )"
            );

            $stmt = $this->conn->prepare(
                "INSERT INTO tbl_staff_entry (society_id, staff_name, staff_type, phone, flat_id, check_in)
                 VALUES (?, ?, ?, ?, ?, NOW())"
            );
            if (!$stmt) {
                throw new Exception('Prepare failed: ' . $this->conn->error);
            }
            $stmt->bind_param('isssi', $this->societyId, $staffName, $staffType, $phone, $flatId);
            if (!$stmt->execute()) {
                throw new Exception('Execute failed: ' . $stmt->error);
            }

            $id = $stmt->insert_id;
            $stmt->close();

            ApiResponse::created([
                'id' => $id,
                'staff_name' => $staffName,
                'staff_type' => $staffType,
                'phone' => $phone,
                'flat_id' => $flatId,
                'check_in' => date('Y-m-d H:i:s')
            ], 'Staff entry added successfully');

        } catch (Exception $e) {
            http_response_code(500);
            echo json_encode([
                'success' => false,
                'message' => 'Error: ' . $e->getMessage(),
                'file' => $e->getFile(),
                'line' => $e->getLine(),
            ]);
            exit;
        }
    }

    public function staffCheckout($id) {
        $stmt = $this->conn->prepare(
            "UPDATE tbl_staff_entry SET check_out = NOW()
             WHERE id = ? AND society_id = ? AND check_out IS NULL"
        );
        $stmt->bind_param('ii', $id, $this->societyId);
        if (!$stmt->execute()) ApiResponse::error('Failed to check out staff', 500);

        ApiResponse::success([
            'id' => (int)$id,
            'check_out' => date('Y-m-d H:i:s')
        ], 'Staff checked out successfully');
    }

    public function getStaffAttendance() {
        $date = $this->input['date'] ?? date('Y-m-d');
        $staffId = isset($_GET['staff_id'])
    ? (int)$_GET['staff_id']
    : 0;

        $sql = "
SELECT
    sa.*,
    ds.name AS staff_name,
    ds.staff_type,
    f.flat_number,
    TIME_FORMAT(sa.check_in_time, '%h:%i %p') AS check_in_time,
    TIME_FORMAT(sa.check_out_time, '%h:%i %p') AS check_out_time
FROM tbl_staff_attendance sa
LEFT JOIN tbl_domestic_staff ds
    ON ds.id = sa.staff_id
    AND ds.society_id = ?
LEFT JOIN tbl_flat f
    ON f.id = sa.flat_id
WHERE sa.attendance_date = ?
";

if ($staffId > 0) {
    $sql .= " AND sa.staff_id = ?";
}

$sql .= " ORDER BY ds.name ASC";

$stmt = $this->conn->prepare($sql);

if ($staffId > 0) {
    $stmt->bind_param("isi", $this->societyId, $date, $staffId);
} else {
    $stmt->bind_param("is", $this->societyId, $date);
}
        $stmt->execute();
        $result = $stmt->get_result();

        $attendance = [];
        while ($row = $result->fetch_assoc()) {
            $row['id'] = (int)$row['id'];
            $row['staff_id'] = (int)$row['staff_id'];
            $attendance[] = $row;
        }

        ApiResponse::success($attendance, 'Staff attendance retrieved');
    }

    // ================= VEHICLE FUNCTIONS =================

    public function registerVehicle() {
        $vehicleNumber = $this->input['vehicle_number'] ?? '';
        $driverName = $this->input['driver_name'] ?? '';
        $driverPhone = $this->input['driver_phone'] ?? '';
        $flatId = $this->input['flat_id'] ?? 0;
        $purpose = $this->input['purpose'] ?? '';

        if (empty($vehicleNumber)) ApiResponse::error('Vehicle number is required');

        $this->conn->query(
            "CREATE TABLE IF NOT EXISTS tbl_vehicle_log (
                id INT PRIMARY KEY AUTO_INCREMENT,
                society_id INT,
                vehicle_number VARCHAR(20),
                driver_name VARCHAR(100),
                driver_phone VARCHAR(15),
                flat_id INT,
                entry_time DATETIME,
                exit_time DATETIME,
                purpose VARCHAR(200),
                status ENUM('inside','exited') DEFAULT 'inside',
                created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
            )"
        );

        $stmt = $this->conn->prepare(
            "INSERT INTO tbl_vehicle_log (society_id, vehicle_number, driver_name, driver_phone, flat_id, entry_time, purpose, status)
             VALUES (?, ?, ?, ?, ?, NOW(), ?, 'inside')"
        );
        $stmt->bind_param('isssis', $this->societyId, $vehicleNumber, $driverName, $driverPhone, $flatId, $purpose);
        if (!$stmt->execute()) ApiResponse::error('Failed to register vehicle', 500);

        ApiResponse::created([
            'id' => $stmt->insert_id,
            'vehicle_number' => $vehicleNumber,
            'entry_time' => date('Y-m-d H:i:s')
        ], 'Vehicle registered successfully');
    }

    public function vehicleCheckout($id) {
        $stmt = $this->conn->prepare(
            "UPDATE tbl_vehicle_log SET exit_time = NOW(), status = 'exited'
             WHERE id = ? AND society_id = ? AND status = 'inside'"
        );
        $stmt->bind_param('ii', $id, $this->societyId);
        if (!$stmt->execute()) ApiResponse::error('Failed to checkout vehicle', 500);

        ApiResponse::success([
            'id' => (int)$id,
            'exit_time' => date('Y-m-d H:i:s')
        ], 'Vehicle checked out successfully');
    }

    public function getVehicleLog() {
       $date = $_GET['date'] ?? date('Y-m-d');
$staffId = isset($_GET['staff_id']) ? (int)$_GET['staff_id'] : 0;

        $stmt = $this->conn->prepare(
            "SELECT v.*, f.flat_number
             FROM tbl_vehicle_log v
             LEFT JOIN tbl_flat f ON f.id = v.flat_id
             WHERE v.society_id = ? AND DATE(v.entry_time) = ?
             ORDER BY v.entry_time DESC"
        );
        $stmt->bind_param('is', $this->societyId, $date);
        $stmt->execute();
        $result = $stmt->get_result();

        $vehicles = [];
        while ($row = $result->fetch_assoc()) {
            $row['id'] = (int)$row['id'];
            $vehicles[] = $row;
        }

        ApiResponse::success($vehicles, 'Vehicle log retrieved');
    }

    // ================= PACKAGE LOGGING (FIXED) =================

    private function logPackage() {
        try {
            // user already authenticated via $this->userId
            $flatId = isset($this->input['flat_id']) ? (int)$this->input['flat_id'] : 0;
            $courierName = trim($this->input['courier_name'] ?? '');
            $trackingNumber = trim($this->input['tracking_number'] ?? '');
            $description = trim($this->input['description'] ?? '');

            if (empty($flatId)) {
                ApiResponse::error('Flat ID is required', 400);
                return;
            }
            if (empty($courierName)) {
                ApiResponse::error('Courier name is required', 400);
                return;
            }

            // Validate flat
            $flatCheck = $this->conn->prepare(
                "SELECT f.id FROM tbl_flat f
                 JOIN tbl_tower t ON t.id = f.tower_id
                 WHERE f.id = ? AND t.society_id = ?"
            );
            if (!$flatCheck) {
                throw new Exception('Prepare flat check failed: ' . $this->conn->error);
            }
            $flatCheck->bind_param('ii', $flatId, $this->societyId);
            $flatCheck->execute();
            if ($flatCheck->get_result()->num_rows === 0) {
                ApiResponse::error('Invalid flat selected', 400);
                return;
            }

            // Create table if not exists
            $this->conn->query(
                "CREATE TABLE IF NOT EXISTS tbl_package (
                    id INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
                    society_id INT NOT NULL,
                    flat_id INT NOT NULL,
                    courier_name VARCHAR(100) NOT NULL,
                    tracking_number VARCHAR(50),
                    description TEXT,
                    photo VARCHAR(255),
                    received_by_guard INT,
                    collected_by INT,
                    status ENUM('received','notified','collected','returned') DEFAULT 'received',
                    received_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                    collected_at TIMESTAMP NULL,
                    INDEX(society_id),
                    INDEX(flat_id)
                )"
            );

            // Insert package
            $stmt = $this->conn->prepare(
                "INSERT INTO tbl_package (society_id, flat_id, courier_name, tracking_number, description, received_by_guard, status)
                 VALUES (?, ?, ?, ?, ?, ?, 'received')"
            );
            if (!$stmt) {
                throw new Exception('Prepare insert failed: ' . $this->conn->error);
            }
            $stmt->bind_param('iisssi', $this->societyId, $flatId, $courierName, $trackingNumber, $description, $this->userId);
            if (!$stmt->execute()) {
                throw new Exception('Insert failed: ' . $stmt->error);
            }

            $pkgId = $stmt->insert_id;
            $stmt->close();

            // ✅ Send notification to flat residents (if function exists)
            if (function_exists('sendNotification')) {
                // Get flat residents (user_ids) – assuming tbl_flat_users or similar
                // For simplicity, we'll just log.
               $notifyStmt = $this->conn->prepare(
    "SELECT user_id
     FROM tbl_resident
     WHERE flat_id = ?
       AND status = 'approved'"
);
                if ($notifyStmt) {
                    $notifyStmt->bind_param('i', $flatId);
                    $notifyStmt->execute();
                    $residents = $notifyStmt->get_result()->fetch_all(MYSQLI_ASSOC);
                    foreach ($residents as $resident) {
                        sendNotification(
                            $resident['user_id'],
                            '📦 New Package Received',
                            "A package from $courierName has been received. Tracking: $trackingNumber",
                            ['package_id' => $pkgId, 'flat_id' => $flatId]
                        );
                    }
                    $notifyStmt->close();
                }
            }

            ApiResponse::created([
                'id' => $pkgId,
                'flat_id' => $flatId,
                'courier_name' => $courierName,
                'tracking_number' => $trackingNumber,
                'description' => $description,
                'status' => 'received'
            ], 'Package logged successfully');

                } catch (Exception $e) {
            http_response_code(500);
            echo json_encode([
                'success' => false,
                'message' => 'Error: ' . $e->getMessage(),
                'file' => $e->getFile(),
                'line' => $e->getLine(),
            ]);
            exit;
        }
    }

    public function getCurrentShift()
    {
    $stmt = $this->conn->prepare("
        SELECT
            id,
            society_id,
            guard_id,
            shift_type,
            start_time,
            end_time,
            date,
            handover_notes,
            status
        FROM tbl_guard_shift
        WHERE society_id = ?
          AND guard_id = ?
          AND date = CURDATE()
        LIMIT 1
    ");

    $stmt->bind_param("ii", $this->societyId, $this->userId);
    $stmt->execute();

    $result = $stmt->get_result();

    if ($result->num_rows == 0) {
        ApiResponse::success([
            'current_shift' => null
        ], 'No shift assigned for today');
        return;
    }

    $shift = $result->fetch_assoc();

    $shift['id'] = (int)$shift['id'];
    $shift['society_id'] = (int)$shift['society_id'];
    $shift['guard_id'] = (int)$shift['guard_id'];

    ApiResponse::success([
        'current_shift' => $shift
    ], 'Current shift retrieved successfully');
}
public function getUpcomingShifts()
{
    $stmt = $this->conn->prepare("
        SELECT
            id,
            shift_type,
            start_time,
            end_time,
            date,
            status
        FROM tbl_guard_shift
        WHERE society_id = ?
          AND guard_id = ?
          AND date >= CURDATE()
        ORDER BY date ASC, start_time ASC
    ");

    $stmt->bind_param("ii", $this->societyId, $this->userId);
    $stmt->execute();

    $result = $stmt->get_result();

    $shifts = [];

    while ($row = $result->fetch_assoc()) {

        $row['id'] = (int)$row['id'];

        $shifts[] = $row;
    }

    ApiResponse::success([
        'upcoming_shifts' => $shifts,
        'count' => count($shifts)
    ], 'Upcoming shifts retrieved successfully');
}
public function getShiftSummary()
{
    $summary = [];

    $statuses = ['scheduled', 'active', 'completed', 'absent'];

    foreach ($statuses as $status) {

        $stmt = $this->conn->prepare("
            SELECT COUNT(*) AS total
            FROM tbl_guard_shift
            WHERE society_id = ?
              AND guard_id = ?
              AND status = ?
        ");

        $stmt->bind_param("iis", $this->societyId, $this->userId, $status);
        $stmt->execute();

        $result = $stmt->get_result()->fetch_assoc();

        $summary[$status] = (int)$result['total'];
    }

    $stmt = $this->conn->prepare("
        SELECT *
        FROM tbl_guard_shift
        WHERE society_id = ?
          AND guard_id = ?
          AND date = CURDATE()
        LIMIT 1
    ");

    $stmt->bind_param("ii", $this->societyId, $this->userId);
    $stmt->execute();

    $todayShift = $stmt->get_result()->fetch_assoc();

    ApiResponse::success([
        'today_shift' => $todayShift,
        'summary' => $summary
    ], 'Shift summary retrieved successfully');
}

public function clockIn()
{
    $stmt = $this->conn->prepare("
        UPDATE tbl_guard_shift
        SET status='active'
        WHERE society_id = ?
          AND guard_id = ?
          AND date = CURDATE()
    ");

    $stmt->bind_param("ii", $this->societyId, $this->userId);

    if (!$stmt->execute()) {
        ApiResponse::error('Unable to clock in',500);
        return;
    }

    ApiResponse::success([
        'status' => 'active'
    ], 'Clock in successful');
}

public function clockOut()
{
    $stmt = $this->conn->prepare("
        UPDATE tbl_guard_shift
        SET status='completed'
        WHERE society_id = ?
          AND guard_id = ?
          AND date = CURDATE()
    ");

    $stmt->bind_param("ii", $this->societyId, $this->userId);

    if (!$stmt->execute()) {
        ApiResponse::error('Unable to clock out', 500);
        return;
    }

    ApiResponse::success([
        'status' => 'completed'
    ], 'Clock out successful');
}

public function submitHandover()
{
    $handoverNotes = trim($this->input['handover_notes'] ?? '');

    if (empty($handoverNotes)) {
        ApiResponse::error('Handover notes are required', 400);
        return;
    }

    $stmt = $this->conn->prepare("
        UPDATE tbl_guard_shift
        SET handover_notes = ?,
            status = 'completed'
        WHERE society_id = ?
          AND guard_id = ?
          AND date = CURDATE()
    ");

    $stmt->bind_param(
        "sii",
        $handoverNotes,
        $this->societyId,
        $this->userId
    );

    if (!$stmt->execute()) {
        ApiResponse::error('Unable to submit handover', 500);
        return;
    }

    ApiResponse::success([
        'handover_notes' => $handoverNotes,
        'status' => 'completed'
    ], 'Handover submitted successfully');
}




private function guardLogin()
{
    try {

        $email = trim($this->input['email'] ?? '');
        $phone = trim($this->input['phone'] ?? '');
        $password = $this->input['password'] ?? '';

        if ((empty($email) && empty($phone)) || empty($password)) {
            ApiResponse::error(
                "Email/Phone and Password are required",
                400
            );
        }

        if (!empty($email)) {

            $stmt = $this->conn->prepare("
                SELECT *
                FROM tbl_guard
                WHERE email = ?
                  AND status='active'
                LIMIT 1
            ");

            $stmt->bind_param("s",$email);

        } else {

            $stmt = $this->conn->prepare("
                SELECT *
                FROM tbl_guard
                WHERE phone = ?
                  AND status='active'
                LIMIT 1
            ");

            $stmt->bind_param("s",$phone);

        }

        $stmt->execute();

        $guard = $stmt->get_result()->fetch_assoc();

        if (!$guard) {

            ApiResponse::error("Guard not found",404);

        }

        if (!password_verify($password,$guard['password_hash'])) {

            ApiResponse::error("Invalid password",401);

        }

        $token = bin2hex(random_bytes(32));

        $stmt = $this->conn->prepare("
            UPDATE tbl_guard
            SET
                auth_token=?,
                token_expires_at=DATE_ADD(NOW(),INTERVAL 30 DAY)
            WHERE id=?
        ");

        $stmt->bind_param(
            "si",
            $token,
            $guard['id']
        );

        $stmt->execute();

        ApiResponse::success([

            "token"=>$token,

            "expires_at"=>date(
                "Y-m-d H:i:s",
                strtotime("+30 days")
            ),

            "guard"=>[

                "id"=>$guard["id"],
                "name"=>$guard["name"],
                "email"=>$guard["email"],
                "phone"=>$guard["phone"],
                "photo"=>$guard["photo"],
                "status"=>$guard["status"]

            ],

            "society"=>[

                "id"=>$guard["society_id"]

            ]

        ],"Login successful");

    }

    catch(Exception $e){

        ApiResponse::error($e->getMessage(),500);

    }
}
    
}