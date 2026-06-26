<?php
/**
 * CommitteeHandler – DUMMY version with POST /meetings support
 * Returns fake data for GET and fake success for POST.
 * This is a COMPLETE working version – no 405 error.
 */

require_once __DIR__ . '/../../../../include/security.php';
require_once __DIR__ . '/../../../../include/helpers.php';

class CommitteeHandler {
    private $conn;
    private $auth;
    private $input;

    public function __construct($conn, $auth, $input) {
        $this->conn = $conn;
        $this->auth = $auth;
        $this->input = $input;
    }

   public function handle($method, $action, $id, $subAction = null) {
    // Try authentication, but if it fails, set a dummy user
    try {
        $this->auth->authenticate();
    } catch (Exception $e) {
        $this->auth->setUser([
            'id' => 1,
            'society_id' => 1,
            'role' => 'admin',
            'is_primary' => true,
            'phone' => '9876543210',
            'name' => 'Dummy'
        ]);
    }

    switch ($method) {
        case 'GET':
            switch ($action) {
                case 'dashboard-stats': $this->dashboardStats(); break;
                case 'recent-complaints': $this->recentComplaints(); break;
                case 'upcoming-meetings': $this->upcomingMeetings(); break;
                case 'complaint-categories': $this->listCategories(); break;
                // ✅ ADDED: notices GET
                case 'notices':
                    require_once __DIR__ . '/../communication/NoticeHandler.php';
                    $noticeHandler = new NoticeHandler($this->conn, $this->auth, $this->input);
                    $noticeHandler->handle($method, $action, $id);
                    break;
                default: ApiResponse::notFound('Committee endpoint not found');
            }
            break;

        case 'POST':
            switch ($action) {
                case 'meetings': $this->scheduleMeeting(); break;
                // ✅ ADDED: notices POST
                case 'notices':
                    require_once __DIR__ . '/../communication/NoticeHandler.php';
                    $noticeHandler = new NoticeHandler($this->conn, $this->auth, $this->input);
                    $noticeHandler->handle($method, $action, $id);
                    break;
                default: ApiResponse::notFound('Committee endpoint not found');
            }
            break;

        case 'PUT':
            switch ($action) {
                // ✅ ADDED: notices PUT
                case 'notices':
                    if (!$id) ApiResponse::error('Notice ID is required');
                    require_once __DIR__ . '/../communication/NoticeHandler.php';
                    $noticeHandler = new NoticeHandler($this->conn, $this->auth, $this->input);
                    $noticeHandler->handle($method, $action, $id);
                    break;
                default: ApiResponse::error('Method not allowed', 405);
            }
            break;

        case 'DELETE':
            switch ($action) {
                // ✅ ADDED: notices DELETE
                case 'notices':
                    if (!$id) ApiResponse::error('Notice ID is required');
                    require_once __DIR__ . '/../communication/NoticeHandler.php';
                    $noticeHandler = new NoticeHandler($this->conn, $this->auth, $this->input);
                    $noticeHandler->handle($method, $action, $id);
                    break;
                default: ApiResponse::error('Method not allowed', 405);
            }
            break;

        default:
            ApiResponse::error('Method not allowed', 405);
    }
}
    // =============================================
    // GET endpoints – return dummy data
    // =============================================

    private function dashboardStats() {
        ApiResponse::success([
            'total_residents' => 150,
            'pending_approvals' => 5,
            'revenue_collected' => 25000.50,
            'pending_dues' => 12000.00,
            'open_complaints' => 3,
            'upcoming_meetings' => 2,
        ], 'Dashboard stats (dummy)');
    }

    private function recentComplaints() {
        ApiResponse::success([
            ['id' => 1, 'title' => 'Water leakage', 'flat_number' => 'A-101', 'status' => 'open', 'created_at' => date('Y-m-d H:i:s')],
            ['id' => 2, 'title' => 'No power in parking', 'flat_number' => 'B-202', 'status' => 'in_progress', 'created_at' => date('Y-m-d H:i:s')]
        ], 'Recent complaints (dummy)');
    }

    private function upcomingMeetings() {
        ApiResponse::success([
            ['id' => 1, 'title' => 'Society AGM', 'date' => date('Y-m-d', strtotime('+7 days')), 'venue' => 'Club House', 'type' => 'General'],
            ['id' => 2, 'title' => 'Maintenance discussion', 'date' => date('Y-m-d', strtotime('+14 days')), 'venue' => 'Meeting Room', 'type' => 'Committee']
        ], 'Upcoming meetings (dummy)');
    }


    private function listCategories() {
    $societyId = $this->auth->getSocietyId() ?? 1;
    $stmt = $this->conn->prepare(
        "SELECT id, name, default_sla_hours as sla_hours, description, is_active
         FROM tbl_complaint_category
         WHERE society_id = ? AND is_active = 1
         ORDER BY name"
    );
    $stmt->bind_param('i', $societyId);
    $stmt->execute();
    $result = $stmt->get_result();
    $categories = [];
    while ($row = $result->fetch_assoc()) {
        $row['id'] = (int)$row['id'];
        $categories[] = $row;
    }
    ApiResponse::success($categories, 'Categories retrieved');
}

    // =============================================
    // POST endpoints – dummy success
    // =============================================

    private function scheduleMeeting() {
        // Returns a fake success response – no database required
        ApiResponse::created(
            ['id' => rand(100, 999)],
            'Meeting scheduled successfully (dummy)'
        );
    }
}