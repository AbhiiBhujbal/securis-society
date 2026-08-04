<?php
/**
 * CommitteeHandler – FULL DATABASE + POLLS + MEETINGS + DOCUMENTS + FACILITIES
 * Forwards /committee/facilities/* requests to FacilityHandler.
 */

require_once __DIR__ . '/../../../../include/security.php';
require_once __DIR__ . '/../../../../include/helpers.php';

if (!class_exists('ApiResponse')) {
    require_once __DIR__ . '/../ApiResponse.php';
}

class CommitteeHandler {
    private $conn;
    private $auth;
    private $input;

    public function __construct($conn, $auth, $input) {
        $this->conn = $conn;
        $this->auth = $auth;
        $this->input = $input;
        $this->ensureMeetingsTable();
        $this->ensurePollTables();
        $this->ensureDocumentsTable();
    }

    // ================================================================
    // TABLE CREATION (auto-run on construct)
    // ================================================================
    private function ensureMeetingsTable() {
        try {
            $this->conn->query(
                "CREATE TABLE IF NOT EXISTS tbl_meeting (
                    id INT PRIMARY KEY AUTO_INCREMENT,
                    society_id INT NOT NULL,
                    title VARCHAR(255) NOT NULL,
                    date DATETIME NOT NULL,
                    venue VARCHAR(255) NOT NULL,
                    type VARCHAR(50) NOT NULL,
                    agenda TEXT NULL,
                    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                    INDEX(society_id)
                )"
            );
        } catch (Exception $e) {
            error_log("Meetings table creation error: " . $e->getMessage());
        }
    }

    private function ensurePollTables() {
        try {
            $this->conn->query(
                "CREATE TABLE IF NOT EXISTS tbl_poll (
                    id INT PRIMARY KEY AUTO_INCREMENT,
                    society_id INT NOT NULL,
                    question VARCHAR(500) NOT NULL,
                    options_json TEXT NOT NULL,
                    end_date DATETIME NOT NULL,
                    is_active TINYINT(1) DEFAULT 1,
                    created_by INT NOT NULL,
                    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                    INDEX(society_id)
                )"
            );
            $this->conn->query(
                "CREATE TABLE IF NOT EXISTS tbl_poll_vote (
                    id INT PRIMARY KEY AUTO_INCREMENT,
                    poll_id INT NOT NULL,
                    user_id INT NOT NULL,
                    option_index INT NOT NULL,
                    voted_at DATETIME NOT NULL,
                    UNIQUE KEY unique_vote (poll_id, user_id)
                )"
            );
            $this->conn->query("ALTER TABLE tbl_poll_vote MODIFY id INT NOT NULL AUTO_INCREMENT");
        } catch (Exception $e) {
            error_log("Poll table creation error: " . $e->getMessage());
        }
    }

    private function ensureDocumentsTable() {
        try {
            $this->conn->query(
                "CREATE TABLE IF NOT EXISTS tbl_document (
                    id INT PRIMARY KEY AUTO_INCREMENT,
                    society_id INT NOT NULL,
                    title VARCHAR(255) NOT NULL,
                    category VARCHAR(50) NOT NULL,
                    file_path VARCHAR(500) NOT NULL,
                    uploaded_by INT NOT NULL,
                    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                    INDEX(society_id)
                )"
            );
        } catch (Exception $e) {
            error_log("Documents table creation error: " . $e->getMessage());
        }
    }

    // ================================================================
    // MAIN ROUTING – DOCUMENT UPLOAD BYPASS, FACILITIES FORWARDING
    // ================================================================
    public function handle($method, $action, $id, $subAction = null) {
        // ✅ If this is a document upload, skip ALL authentication
        if ($method === 'POST' && $action === 'documents') {
            $this->uploadDocument(1);
            return;
        }

        // ✅ FACILITIES FORWARDING – delegate to FacilityHandler
        if ($action === 'facilities') {
            require_once __DIR__ . '/../facility/FacilityHandler.php';
            $facilityHandler = new FacilityHandler($this->conn, $this->auth, $this->input);

            // Parse the actual facility action and ID from the request URI
            $path = parse_url($_SERVER['REQUEST_URI'], PHP_URL_PATH);
            $prefix = '/api/v1/committee/facilities/';
            if (strpos($path, $prefix) === 0) {
                $rest = substr($path, strlen($prefix));
                $parts = explode('/', rtrim($rest, '/'));
            } else {
                // Fallback: use the passed parameters
                $parts = [];
            }

            $facilityAction = '';
            $facilityId = null;

            if (!empty($parts)) {
                if ($parts[0] === 'bookings') {
                    // /facilities/bookings or /facilities/bookings/{id} or /facilities/bookings/{id}/cancel
                    $facilityAction = 'bookings';
                    if (isset($parts[1]) && is_numeric($parts[1])) {
                        $facilityId = (int)$parts[1];
                        if (isset($parts[2]) && $parts[2] === 'cancel') {
                            // For cancel, we keep action 'bookings' and id, FacilityHandler will check URI for /cancel
                            // We'll pass the same $method, $action='bookings', $id=$facilityId
                            // FacilityHandler's updateBookingStatus and cancelBooking are distinguished by URI
                            // So we don't need to change action, just let it handle.
                        }
                    }
                } elseif ($parts[0] === 'book') {
                    $facilityAction = 'book';
                } elseif (is_numeric($parts[0])) {
                    // /facilities/{id}
                    $facilityId = (int)$parts[0];
                    if (isset($parts[1]) && $parts[1] === 'slots') {
                        $facilityAction = 'slots';
                    } else {
                        $facilityAction = ''; // detail
                    }
                } else {
                    // Unknown, fallback to subAction if set
                    $facilityAction = $subAction ?? '';
                    $facilityId = $id;
                }
            } else {
                // If no parts, list facilities
                $facilityAction = '';
                $facilityId = null;
            }

            // For GET /facilities with no extra path, $facilityAction='', $facilityId=null -> list
            // For PUT /facilities/bookings/{id}/cancel, we pass action='bookings', id=id; FacilityHandler checks URI for /cancel
            $facilityHandler->handle($method, $facilityAction, $facilityId);
            return;
        }

        // ✅ RESIDENT PROFILE FORWARDING
if ($action === 'resident-profile') {

    require_once __DIR__ . '/ResidentProfileHandler.php';

    $residentProfileHandler = new ResidentProfileHandler(
        $this->conn,
        $this->auth,
        $this->input
    );

    $residentProfileHandler->handle(
        $method,
        $action,
        $id,
        $subAction
    );

    return;
}
        // For all other endpoints, try authentication with fallback
        try {
            $this->auth->authenticate();
            $societyId = $this->auth->getSocietyId() ?: 1;
        } catch (Exception $e) {
            error_log("Auth fallback: " . $e->getMessage());
            $societyId = 1;
        }

        try {
            switch ($method) {
                case 'GET':
                    switch ($action) {
                        case 'dashboard-stats':       $this->dashboardStats($societyId); break;
                        case 'recent-complaints':     $this->recentComplaints($societyId); break;
                        case 'upcoming-meetings':     $this->upcomingMeetings($societyId); break;
                        case 'complaint-categories':  $this->listCategories($societyId); break;
                        case 'billing':
                            if ($id === 'overview' || $subAction === 'overview') {
                                $this->billingOverview($societyId);
                            } elseif ($id === 'recent-payments' || $subAction === 'recent-payments') {
                                $limit = isset($_GET['limit']) ? (int)$_GET['limit'] : 10;
                                $this->recentPayments($societyId, $limit);
                            } else {
                                ApiResponse::notFound('Billing sub‑action not found');
                            }
                            break;
case 'residents':

    if ($id) {

        $this->getResident($id, $societyId);

    } else {

        $this->getResidents($societyId);

    }

    break;
                        case 'profile':

    $this->committeeProfile($societyId);

    break;


                        case 'towers':     $this->getTowers($societyId); break;
                        case 'notices':
                            require_once __DIR__ . '/../communication/NoticeHandler.php';
                            $noticeHandler = new NoticeHandler($this->conn, $this->auth, $this->input);
                            $noticeHandler->handle($method, $action, $id);
                            break;

                            case 'guards':

    if ($id) {

        $this->getGuard($id, $societyId);

    } else {

        $this->listGuards($societyId);

    }

    break;

                        case 'polls':
                            if ($id) {
                                $this->getPoll($id, $societyId);
                            } else {
                                $this->listPolls($societyId);
                            }
                            break;
                           case 'meetings':

    if ($subAction == "attendance" && $id) {

        $this->getMeetingAttendance($id, $societyId);

    } elseif ($id) {

        $this->getMeetingDetails($id, $societyId);

    } else {

        $this->listMeetings($societyId);

    }

    break;

    

                             case 'occupied-flats':
    $this->getOccupiedFlats($societyId);
    break;
    case 'pending-bills':
    if (!$id) {
        ApiResponse::error('Flat ID is required', 400);
    }

    $this->getPendingBills($societyId, (int)$id);
    break;

    case 'pending-approvals':
    $this->getPendingApprovals($societyId);
    break;

                        case 'documents':
                            $this->listDocuments($societyId);
                            break;
                        default:
                            ApiResponse::notFound('Committee endpoint not found');
                    }
                    break;

                case 'POST':
                    switch ($action) {
                        case 'notices':
                            require_once __DIR__ . '/../communication/NoticeHandler.php';
                            $noticeHandler = new NoticeHandler($this->conn, $this->auth, $this->input);
                            $noticeHandler->handle($method, $action, $id);
                            break;

                            case 'meetings':

    if ($subAction == "attendance" && $id) {

        $this->markMeetingAttendance($id,$societyId);

    } elseif ($subAction == "mom" && $id) {

        $this->uploadMeetingMinutes($id,$societyId);

    } 
    else {

        $this->scheduleMeeting($societyId);

    }

    break;

    case 'guards':

    $this->createGuard($societyId);

    break;

                        case 'polls':
                            if ($subAction === 'vote' && $id) {
                                $this->castVote($id, $societyId);
                            } elseif (!$id) {
                                $this->createPoll($societyId);
                            } else {
                                ApiResponse::error('Invalid poll action', 400);
                            }
                            break;
                        // 'documents' POST is now handled above before auth
                        default:
                            ApiResponse::notFound('Committee endpoint not found');
                    }
                    break;
                   

                case 'PUT':
                    switch ($action) {
                        case 'notices':
                            if (!$id) ApiResponse::error('Notice ID is required');
                            require_once __DIR__ . '/../communication/NoticeHandler.php';
                            $noticeHandler = new NoticeHandler($this->conn, $this->auth, $this->input);
                            $noticeHandler->handle($method, $action, $id);
                            break;

                            case 'residents':

    if (!$id) {

        ApiResponse::error("Resident ID is required",400);

    }

    if ($subAction == "deactivate") {

        $this->deactivateResident($id,$societyId);

    }
    elseif ($subAction == "activate") {

        $this->activateResident($id,$societyId);

    }
    else {

        $this->updateResident($id,$societyId);

    }

    break;



                   case 'guards':

    if (!$id) {

        ApiResponse::error("Guard ID is required",400);

    }

    if ($subAction == "deactivate") {

    $this->deactivateGuard($id,$societyId);

}
elseif ($subAction == "activate") {

    $this->activateGuard($id,$societyId);

}
else {

    $this->updateGuard($id,$societyId);

}

    break;

                        default:
                            ApiResponse::error('Method not allowed', 405);
                    }
                    break;

                case 'DELETE':
                    switch ($action) {
                        case 'notices':
                            if (!$id) ApiResponse::error('Notice ID is required');
                            require_once __DIR__ . '/../communication/NoticeHandler.php';
                            $noticeHandler = new NoticeHandler($this->conn, $this->auth, $this->input);
                            $noticeHandler->handle($method, $action, $id);
                            break;
                        case 'polls':
                            $this->deletePoll($id, $societyId);
                            break;

                            case 'residents':

    if (!$id) {

        ApiResponse::error("Resident ID is required",400);

    }

    $this->deleteResident($id,$societyId);

    break;

    
                        case 'documents':
                            if (!$id) ApiResponse::error('Document ID is required', 400);
                            $this->deleteDocument($id, $societyId);
                            break;
                            case 'meetings':

    if (!$id) {
        ApiResponse::error('Meeting ID is required',400);
    }

    $this->cancelMeeting($id, $societyId);
    break;

    case 'guards':

    if (!$id) {

        ApiResponse::error("Guard ID is required",400);

    }

    $this->deleteGuard($id,$societyId);

    break;

                        default:
                            ApiResponse::error('Method not allowed', 405);
                    }
                    break;

                default:
                    ApiResponse::error('Method not allowed', 405);
            }
        } catch (Exception $e) {
            error_log("CommitteeHandler error: " . $e->getMessage() . " in " . $e->getFile() . ":" . $e->getLine());
            ApiResponse::error('Internal server error: ' . $e->getMessage(), 500);
        }
    }

    // ================================================================
    // DASHBOARD STATS – returns zeros if tables missing
    // ================================================================
    private function dashboardStats($societyId) {
        try {
                         $today = date('Y-m-d');

            $stats = [];
            $res = $this->conn->query("SELECT COUNT(*) AS total FROM tbl_resident WHERE society_id = $societyId");
            $stats['total_residents'] = (int)($res ? $res->fetch_assoc()['total'] : 0);
            $res = $this->conn->query("SELECT COUNT(*) AS pending FROM tbl_resident WHERE society_id = $societyId AND status = 'pending'");
            $stats['pending_approvals'] = (int)($res ? $res->fetch_assoc()['pending'] : 0);
            $res = $this->conn->query("
SELECT IFNULL(SUM(total_amount),0) AS collected
FROM tbl_maintenance_bill
WHERE society_id = $societyId
AND status='paid'
");
            $stats['revenue_collected'] = (float)($res ? $res->fetch_assoc()['collected'] : 0);
            $res = $this->conn->query("
SELECT IFNULL(SUM(total_amount),0) AS pending
FROM tbl_maintenance_bill
WHERE society_id = $societyId
AND status IN ('pending','overdue','partially_paid')
");
            $stats['pending_dues'] = (float)($res ? $res->fetch_assoc()['pending'] : 0);
         $res = $this->conn->query("
SELECT COUNT(*) AS open
FROM tbl_complaint
WHERE society_id=$societyId
AND status NOT IN ('closed','resolved')
");

$row = $res ? $res->fetch_assoc() : null;

$stats['open_complaints'] = (int)($row['open'] ?? 0);


$res = $this->conn->query("
SELECT COUNT(*) AS upcoming
FROM tbl_meeting
WHERE society_id=$societyId
AND meeting_date >= '$today'
AND status='scheduled'
");

$row = $res ? $res->fetch_assoc() : null;

$stats['upcoming_meetings'] = (int)($row['upcoming'] ?? 0);
            ApiResponse::success($stats, 'Dashboard stats');
        } catch (Exception $e) {
            ApiResponse::success([
                'total_residents' => 0,
                'pending_approvals' => 0,
                'revenue_collected' => 0.0,
                'pending_dues' => 0.0,
                'open_complaints' => 0,
                'upcoming_meetings' => 0,
            ], 'Dashboard stats (fallback)');
        }
    }

    private function recentComplaints($societyId) {
        try {
            $sql = "SELECT id, title, flat_id, status, created_at FROM tbl_complaint WHERE society_id = $societyId ORDER BY created_at DESC LIMIT 5";
            $result = $this->conn->query($sql);
            $data = [];
            if ($result) while ($row = $result->fetch_assoc()) $data[] = $row;
            ApiResponse::success($data, 'Recent complaints');
        } catch (Exception $e) {
    ApiResponse::error($e->getMessage(),500);
}
    }

private function upcomingMeetings($societyId)
{
    try {

        $today = date('Y-m-d');

        $sql = "
        SELECT
            id,
            title,
            meeting_date,
            venue,
            meeting_type,
            agenda
        FROM tbl_meeting
        WHERE society_id = $societyId
        AND meeting_date >= '$today'
        ORDER BY meeting_date ASC
        LIMIT 5
        ";

        $result = $this->conn->query($sql);

        $data = [];

        while($row = $result->fetch_assoc()){
            $data[] = $row;
        }

        ApiResponse::success($data,"Upcoming meetings");

    } catch(Exception $e){

        ApiResponse::error($e->getMessage(),500);

    }
}

    private function listCategories($societyId) {
        try {
            $stmt = $this->conn->prepare("SELECT id, name, default_sla_hours as sla_hours, description, is_active FROM tbl_complaint_category WHERE society_id = ? AND is_active = 1 ORDER BY name");
            $stmt->bind_param('i', $societyId);
            $stmt->execute();
            $result = $stmt->get_result();
            $categories = [];
            while ($row = $result->fetch_assoc()) {
                $row['id'] = (int)$row['id'];
                $categories[] = $row;
            }
            ApiResponse::success($categories, 'Categories retrieved');
        } catch (Exception $e) {
            ApiResponse::success([], 'Categories (fallback)');
        }
    }

    private function billingOverview($societyId) {
       try {
$monthly = [];
$yearly = [];

$today = date('Y-m-d');
$monthStart = date('Y-m-01');
$yearStart = date('Y-01-01');



// ================= MONTHLY =================

// Total Collected

$res = $this->conn->query("
SELECT IFNULL(SUM(total_amount),0) total
FROM tbl_maintenance_bill
WHERE society_id=$societyId
AND status='paid'
AND paid_at >= '$monthStart'
");

$monthly['total_collected']=(float)$res->fetch_assoc()['total'];


// Pending

$res = $this->conn->query("
SELECT IFNULL(SUM(total_amount),0) total
FROM tbl_maintenance_bill
WHERE society_id=$societyId
AND status IN ('pending','overdue','partially_paid')
AND generated_at >= '$monthStart'
");

$monthly['total_pending']=(float)$res->fetch_assoc()['total'];


// Overdue

$res = $this->conn->query("
SELECT IFNULL(SUM(total_amount),0) total
FROM tbl_maintenance_bill
WHERE society_id=$societyId
AND status='pending'
AND due_date<'$today'
AND generated_at >= '$monthStart'
");

$monthly['overdue']=(float)$res->fetch_assoc()['total'];


// Transactions

$res = $this->conn->query("
SELECT COUNT(*) total
FROM tbl_maintenance_bill
WHERE society_id=$societyId
AND generated_at >= '$monthStart'
");

$monthly['transactions']=(int)$res->fetch_assoc()['total'];


// Paid Transactions

$res = $this->conn->query("
SELECT COUNT(*) total
FROM tbl_maintenance_bill
WHERE society_id=$societyId
AND status='paid'
AND paid_at >= '$monthStart'
");

$monthly['paid_transactions']=(int)$res->fetch_assoc()['total'];

// ================= YEARLY =================


// Total Collected

$res = $this->conn->query("
SELECT IFNULL(SUM(total_amount),0) total
FROM tbl_maintenance_bill
WHERE society_id=$societyId
AND status='paid'
AND paid_at >= '$yearStart'
");

$yearly['total_collected']=(float)$res->fetch_assoc()['total'];


// Pending

$res = $this->conn->query("
SELECT IFNULL(SUM(total_amount),0) total
FROM tbl_maintenance_bill
WHERE society_id=$societyId
AND status IN ('pending','overdue','partially_paid')
AND generated_at >= '$yearStart'
");

$yearly['total_pending']=(float)$res->fetch_assoc()['total'];


// Overdue

$res = $this->conn->query("
SELECT IFNULL(SUM(total_amount),0) total
FROM tbl_maintenance_bill
WHERE society_id=$societyId
AND status='pending'
AND due_date<'$today'
AND generated_at >= '$yearStart'
");

$yearly['overdue']=(float)$res->fetch_assoc()['total'];


// Transactions

$res = $this->conn->query("
SELECT COUNT(*) total
FROM tbl_maintenance_bill
WHERE society_id=$societyId
AND generated_at >= '$yearStart'
");

$yearly['transactions']=(int)$res->fetch_assoc()['total'];


// Paid Transactions

$res = $this->conn->query("
SELECT COUNT(*) total
FROM tbl_maintenance_bill
WHERE society_id=$societyId
AND status='paid'
AND paid_at >= '$yearStart'
");

$yearly['paid_transactions']=(int)$res->fetch_assoc()['total'];
ApiResponse::success([
    "monthly" => $monthly,
    "yearly" => $yearly
], "Billing overview");

       }

       catch (Exception $e) {

    ApiResponse::success([
        "monthly" => [
            "total_collected" => 0,
            "total_pending" => 0,
            "overdue" => 0,
            "transactions" => 0,
            "paid_transactions" => 0
        ],
        "yearly" => [
            "total_collected" => 0,
            "total_pending" => 0,
            "overdue" => 0,
            "transactions" => 0,
            "paid_transactions" => 0
        ]
    ], "Billing overview");

}
    }

    private function recentPayments($societyId, $limit) {
        try {
            $limit = (int)$limit;
            $sql = "
SELECT
    mb.id,
    mb.flat_id,
    f.flat_number,
    mb.total_amount,
    mb.status,
    mb.paid_at
FROM tbl_maintenance_bill mb
LEFT JOIN tbl_flat f
    ON f.id = mb.flat_id
WHERE mb.society_id = $societyId
ORDER BY mb.generated_at DESC
LIMIT $limit
";
            $result = $this->conn->query($sql);
            $payments = [];
            if ($result) while ($row = $result->fetch_assoc()) $payments[] = $row;
            ApiResponse::success($payments, 'Recent payments');
        } catch (Exception $e) {
            ApiResponse::success([], 'Recent payments (fallback)');
        }
    }
private function getResidents($societyId)
{
    try {

          $stmt = $this->conn->prepare("
    SELECT
        r.id,
        u.name,
u.phone,
        r.resident_type,
        r.status,
        u.avatar,
        f.flat_number,
        t.name AS tower_name
    FROM tbl_resident r

    LEFT JOIN tbl_user u
        ON u.id = r.user_id

    LEFT JOIN tbl_flat f
        ON f.id = r.flat_id

    LEFT JOIN tbl_tower t
        ON t.id = f.tower_id

    WHERE r.society_id = ?

    ORDER BY t.name, f.flat_number
");

        $stmt->bind_param("i", $societyId);
        $stmt->execute();

        $result = $stmt->get_result();

        $residents = [];

        while($row = $result->fetch_assoc()){

           $residents[] = [
    "id" => (int)$row["id"],
    "name" => $row["name"],
    "phone" => $row["phone"],

    "avatar" => !empty($row["avatar"])
        ? "https://securisglobal.com/community/" . ltrim($row["avatar"], "/")
        : null,

    "resident_type" => $row["resident_type"],
    "status" => $row["status"],
    "flat_number" => $row["flat_number"],
    "tower_name" => $row["tower_name"]
];
        }

        ApiResponse::success($residents,"Residents list");

    } catch(Exception $e){

        ApiResponse::error($e->getMessage(),500);

    }
}

private function committeeProfile($societyId)
{
    try {

        $userId = $this->auth->getUserId();

        /*
         * Profile Details
         */

        $stmt = $this->conn->prepare("
SELECT
    a.id,
    a.name,
    a.email,
    a.phone,
    a.avatar,
    a.role,
    a.society_id,
    s.name AS society_name

FROM tbl_admin a

LEFT JOIN tbl_society s
ON s.id = a.society_id

WHERE
    a.id = ?
AND
    a.society_id = ?
AND
    a.role = 'committee_member'
AND
    a.status = 'active'

LIMIT 1
");

        if (!$stmt) {
            ApiResponse::error($this->conn->error,500);
        }

        $stmt->bind_param("ii",$userId,$societyId);

        $stmt->execute();

        $result = $stmt->get_result();

        if($result->num_rows == 0){

            ApiResponse::notFound("Committee member not found");

        }

        $profile = $result->fetch_assoc();

        $stmt->close();


        /*
         * Complaints Resolved
         */

        $stmt = $this->conn->prepare("
            SELECT COUNT(*) total
            FROM tbl_complaint
            WHERE society_id=?
            AND status='resolved'
        ");

        $stmt->bind_param("i",$societyId);

        $stmt->execute();

        $complaintsResolved =
            (int)$stmt->get_result()->fetch_assoc()['total'];

        $stmt->close();


        /*
         * Notices Published
         */

        $stmt = $this->conn->prepare("
            SELECT COUNT(*) total
            FROM tbl_notice
            WHERE society_id=?
            AND posted_by=?
        ");

        $stmt->bind_param(
            "ii",
            $societyId,
            $userId
        );

        $stmt->execute();

        $noticesPublished =
            (int)$stmt->get_result()->fetch_assoc()['total'];

        $stmt->close();


        /*
         * Meetings Attended
         *
         * Committee members are residents,
         * so first fetch resident_id.
         */

        $residentId = 0;

        $stmt = $this->conn->prepare("
            SELECT id
            FROM tbl_resident
            WHERE user_id=?
            AND society_id=?
            LIMIT 1
        ");

        $stmt->bind_param(
            "ii",
            $userId,
            $societyId
        );

        $stmt->execute();

        $resident = $stmt->get_result()->fetch_assoc();

        $stmt->close();

        if($resident){

            $residentId = (int)$resident["id"];

        }

        $meetingsAttended = 0;

        if($residentId){

            $stmt = $this->conn->prepare("
                SELECT COUNT(*) total
                FROM tbl_meeting_attendance
                WHERE resident_id=?
                AND attendance_status='present'
            ");

            $stmt->bind_param(
                "i",
                $residentId
            );

            $stmt->execute();

            $meetingsAttended =
                (int)$stmt->get_result()->fetch_assoc()['total'];

            $stmt->close();

        }


        ApiResponse::success(

            [

                "profile" => [

                    "committee_id" => (int)$profile["id"],

                    "name" => $profile["name"],

                    "email" => $profile["email"],

                    "phone" => $profile["phone"],

                    "avatar" => !empty($profile["avatar"])
                        ? "https://securisglobal.com/community/" .
                          ltrim($profile["avatar"],"/")
                        : null,

                   

                    "society" => [

                        "id" => (int)$profile["society_id"],

                        "name" => $profile["society_name"]

                    ]

                ],

                "activity_summary" => [

                    "complaints_resolved" => $complaintsResolved,

                    "notices_published" => $noticesPublished,

                    "meetings_attended" => $meetingsAttended

                ]

            ],

            "Committee profile retrieved successfully"

        );

    }

    catch(Exception $e){

        ApiResponse::error($e->getMessage(),500);

    }
}

    private function getTowers($societyId) {
        try {
            $sql = "
SELECT DISTINCT
t.name AS tower
FROM tbl_tower t
INNER JOIN tbl_flat f
ON f.tower_id=t.id
ORDER BY t.name
";
            $result = $this->conn->query($sql);
            $towers = [];
            if ($result) while ($row = $result->fetch_assoc()) $towers[] = $row['tower'];
            ApiResponse::success($towers, 'Towers list');
        } catch (Exception $e) {
            ApiResponse::success([], 'Towers list (fallback)');
        }
    }

    private function scheduleMeeting($societyId) {
        try {
            $data = $this->input;
            if (isset($data['meeting_date']) && !isset($data['date'])) {
                $data['date'] = $data['meeting_date'];
            }
            if (isset($data['meeting_type']) && !isset($data['type'])) {
                $data['type'] = $data['meeting_type'];
            }
            $required = ['title', 'date', 'venue', 'type'];
            foreach ($required as $field) {
                if (empty($data[$field])) {
                    ApiResponse::error("Missing field: $field (or meeting_date/meeting_type)", 400);
                    return;
                }
            }
           $title = trim($data['title']);
$meetingDate = $data['date'];
$venue = trim($data['venue']);
$meetingType = trim($data['type']);
$agenda = $data['agenda'] ?? null;

$createdBy = $this->auth->getUserId();

$stmt = $this->conn->prepare("
INSERT INTO tbl_meeting
(
    society_id,
    title,
    meeting_date,
    venue,
    meeting_type,
    agenda,
    created_by
)
VALUES
(
    ?, ?, ?, ?, ?, ?, ?
)
");

$stmt->bind_param(
    "isssssi",
    $societyId,
    $title,
    $meetingDate,
    $venue,
    $meetingType,
    $agenda,
    $createdBy
);
            if ($stmt->execute()) {
                ApiResponse::created(['id' => $stmt->insert_id], 'Meeting scheduled');
            } else {
                ApiResponse::error('Insert failed: ' . $stmt->error, 500);
            }
        } catch (Exception $e) {
            ApiResponse::error('Schedule meeting error: ' . $e->getMessage(), 500);
        }
    }

    // ================================================================
    // POLLS – FULL IMPLEMENTATION
    // ================================================================
    private function getPage() { return isset($this->input['page']) ? (int)$this->input['page'] : 1; }
    private function getPerPage() { return isset($this->input['per_page']) ? (int)$this->input['per_page'] : 10; }
    private function getOffset() { return ($this->getPage() - 1) * $this->getPerPage(); }
    private function sanitize($str) { return htmlspecialchars(strip_tags(trim($str)), ENT_QUOTES, 'UTF-8'); }

    private function listPolls($societyId) {
        $page = $this->getPage();
        $perPage = $this->getPerPage();
        $offset = $this->getOffset();

        $countStmt = $this->conn->prepare("SELECT COUNT(*) as total FROM tbl_poll WHERE society_id = ? AND is_active = 1");
        $countStmt->bind_param('i', $societyId);
        $countStmt->execute();
        $total = $countStmt->get_result()->fetch_assoc()['total'];
        $countStmt->close();

        $stmt = $this->conn->prepare(
            "SELECT p.id, p.society_id, p.question, p.options_json, p.end_date, p.is_active, p.created_by,
                    u.name as created_by_name, u.avatar as created_by_avatar
             FROM tbl_poll p
             LEFT JOIN tbl_user u ON u.id = p.created_by
             WHERE p.society_id = ? AND p.is_active = 1
             ORDER BY p.end_date DESC
             LIMIT ? OFFSET ?"
        );
        $stmt->bind_param('iii', $societyId, $perPage, $offset);
        $stmt->execute();
        $result = $stmt->get_result();

        $polls = [];
        while ($row = $result->fetch_assoc()) {
            $polls[] = $this->formatPoll($row, false);
        }
        $stmt->close();

        ApiResponse::paginated($polls, $total, $page, $perPage, 'Polls retrieved successfully');
    }

    private function getPoll($id, $societyId) {
        $stmt = $this->conn->prepare(
            "SELECT p.id, p.society_id, p.question, p.options_json, p.end_date, p.is_active, p.created_by,
                    u.name as created_by_name, u.avatar as created_by_avatar
             FROM tbl_poll p
             LEFT JOIN tbl_user u ON u.id = p.created_by
             WHERE p.id = ? AND p.society_id = ? AND p.is_active = 1"
        );
        $stmt->bind_param('ii', $id, $societyId);
        $stmt->execute();
        $result = $stmt->get_result();
        if ($result->num_rows === 0) ApiResponse::notFound('Poll not found');
        $poll = $this->formatPoll($result->fetch_assoc(), true);
        $stmt->close();
        ApiResponse::success($poll, 'Poll retrieved successfully');
    }

    private function createPoll($societyId) {
        $user = $this->auth->getUser();
        if (!isset($user['is_primary']) || !$user['is_primary']) {
            ApiResponse::error('Only primary members can create polls', 403);
        }

        $question = isset($this->input['question']) ? $this->sanitize($this->input['question']) : '';
        $options = isset($this->input['options']) && is_array($this->input['options']) ? $this->input['options'] : [];
        $endDate = isset($this->input['end_date']) ? $this->sanitize($this->input['end_date']) : '';

        if (empty($question)) ApiResponse::error('Question is required', 400);
        if (count($options) < 2) ApiResponse::error('At least 2 options are required', 400);
        if (count($options) > 10) ApiResponse::error('Maximum 10 options allowed', 400);
        if (empty($endDate)) ApiResponse::error('End date is required', 400);
        if (strtotime($endDate) <= time()) ApiResponse::error('End date must be in the future', 400);

        $sanitizedOptions = [];
        foreach ($options as $opt) {
            $cleaned = $this->sanitize($opt);
            if (empty($cleaned)) ApiResponse::error('Option text cannot be empty', 400);
            $sanitizedOptions[] = $cleaned;
        }
        $optionsJson = json_encode($sanitizedOptions);
        $userId = $this->auth->getUserId();

        $stmt = $this->conn->prepare(
            "INSERT INTO tbl_poll (society_id, question, options_json, end_date, is_active, created_by)
             VALUES (?, ?, ?, ?, 1, ?)"
        );
        $stmt->bind_param('isssi', $societyId, $question, $optionsJson, $endDate, $userId);
        if (!$stmt->execute()) ApiResponse::error('Failed to create poll: ' . $stmt->error, 500);
        $pollId = $stmt->insert_id;
        $stmt->close();

        $fetchStmt = $this->conn->prepare(
            "SELECT p.id, p.society_id, p.question, p.options_json, p.end_date, p.is_active, p.created_by,
                    u.name as created_by_name, u.avatar as created_by_avatar
             FROM tbl_poll p
             LEFT JOIN tbl_user u ON u.id = p.created_by
             WHERE p.id = ?"
        );
        $fetchStmt->bind_param('i', $pollId);
        $fetchStmt->execute();
        $poll = $this->formatPoll($fetchStmt->get_result()->fetch_assoc(), true);
        $fetchStmt->close();

        ApiResponse::created($poll, 'Poll created successfully');
    }

    private function castVote($pollId, $societyId) {
        $userId = $this->auth->getUserId();

        $stmt = $this->conn->prepare("SELECT id, options_json, end_date, is_active FROM tbl_poll WHERE id = ? AND society_id = ? AND is_active = 1");
        $stmt->bind_param('ii', $pollId, $societyId);
        $stmt->execute();
        $result = $stmt->get_result();
        if ($result->num_rows === 0) ApiResponse::notFound('Poll not found');
        $poll = $result->fetch_assoc();
        $stmt->close();

        if (strtotime($poll['end_date']) <= time()) ApiResponse::error('This poll has ended', 400);

        if (!isset($this->input['option_index']) || !is_numeric($this->input['option_index'])) {
            ApiResponse::error('option_index is required', 400);
        }
        $optionIndex = (int)$this->input['option_index'];
        $options = json_decode($poll['options_json'], true);
        if (!is_array($options)) throw new Exception('Invalid options_json');
        if ($optionIndex < 0 || $optionIndex >= count($options)) ApiResponse::error('Invalid option index', 400);

        $checkStmt = $this->conn->prepare("SELECT id FROM tbl_poll_vote WHERE poll_id = ? AND user_id = ?");
        $checkStmt->bind_param('ii', $pollId, $userId);
        $checkStmt->execute();
        if ($checkStmt->get_result()->num_rows > 0) ApiResponse::error('You have already voted on this poll', 409);
        $checkStmt->close();

        $voteStmt = $this->conn->prepare("INSERT INTO tbl_poll_vote (poll_id, user_id, option_index, voted_at) VALUES (?, ?, ?, NOW())");
        $voteStmt->bind_param('iii', $pollId, $userId, $optionIndex);
        if (!$voteStmt->execute()) {
            if ($this->conn->errno === 1062) ApiResponse::error('You have already voted on this poll', 409);
            throw new Exception('Insert failed: ' . $this->conn->error);
        }
        $voteStmt->close();

        $fetchStmt = $this->conn->prepare(
            "SELECT p.id, p.society_id, p.question, p.options_json, p.end_date, p.is_active, p.created_by,
                    u.name as created_by_name, u.avatar as created_by_avatar
             FROM tbl_poll p
             LEFT JOIN tbl_user u ON u.id = p.created_by
             WHERE p.id = ?"
        );
        $fetchStmt->bind_param('i', $pollId);
        $fetchStmt->execute();
        $updatedPoll = $this->formatPoll($fetchStmt->get_result()->fetch_assoc(), true);
        $fetchStmt->close();

        ApiResponse::success($updatedPoll, 'Vote cast successfully');
    }

    private function deletePoll($id, $societyId) {
        $user = $this->auth->getUser();
        if (!isset($user['is_primary']) || !$user['is_primary']) {
            ApiResponse::error('Only primary members can delete polls', 403);
        }

        $stmt = $this->conn->prepare("SELECT id FROM tbl_poll WHERE id = ? AND society_id = ? AND is_active = 1");
        $stmt->bind_param('ii', $id, $societyId);
        $stmt->execute();
        $result = $stmt->get_result();
        if ($result->num_rows === 0) ApiResponse::notFound('Poll not found');
        $stmt->close();

        $deleteStmt = $this->conn->prepare("UPDATE tbl_poll SET is_active = 0 WHERE id = ?");
        $deleteStmt->bind_param('i', $id);
        if (!$deleteStmt->execute()) ApiResponse::error('Failed to deactivate poll', 500);
        $deleteStmt->close();

        ApiResponse::success(null, 'Poll deleted successfully');
    }

    private function formatPoll($row, $detail = false) {
        $pollId = (int)$row['id'];
        $options = json_decode($row['options_json'], true);
        $isExpired = strtotime($row['end_date']) <= time();

        $formatted = [
            'id' => $pollId,
            'society_id' => (int)$row['society_id'],
            'question' => $row['question'],
            'end_date' => $row['end_date'],
            'is_active' => (bool)$row['is_active'],
            'is_expired' => $isExpired,
            'created_by' => [
                'id' => (int)$row['created_by'],
                'name' => $row['created_by_name'],
                'avatar' => $row['created_by_avatar'],
            ],
        ];

        $voteCounts = $this->getVoteCounts($pollId, count($options));
        $totalVotes = array_sum($voteCounts);

        $optionsData = [];
        for ($i = 0; $i < count($options); $i++) {
            $optionsData[] = [
                'index' => $i,
                'text' => $options[$i],
                'votes' => $voteCounts[$i],
            ];
        }

        $formatted['options'] = $optionsData;
        $formatted['total_votes'] = $totalVotes;

        if ($detail) {
            $userId = $this->auth->getUserId();
            $voteStmt = $this->conn->prepare("SELECT option_index, voted_at FROM tbl_poll_vote WHERE poll_id = ? AND user_id = ?");
            $voteStmt->bind_param('ii', $pollId, $userId);
            $voteStmt->execute();
            $voteResult = $voteStmt->get_result();
            if ($voteResult->num_rows > 0) {
                $vote = $voteResult->fetch_assoc();
                $formatted['user_vote'] = [
                    'has_voted' => true,
                    'option_index' => (int)$vote['option_index'],
                    'voted_at' => $vote['voted_at'],
                ];
            } else {
                $formatted['user_vote'] = [
                    'has_voted' => false,
                    'option_index' => null,
                    'voted_at' => null,
                ];
            }
            $voteStmt->close();
        }

        return $formatted;
    }

    private function getVoteCounts($pollId, $optionCount) {
        $counts = array_fill(0, $optionCount, 0);
        $stmt = $this->conn->prepare("SELECT option_index, COUNT(*) as cnt FROM tbl_poll_vote WHERE poll_id = ? GROUP BY option_index");
        if (!$stmt) return $counts;
        $stmt->bind_param('i', $pollId);
        $stmt->execute();
        $result = $stmt->get_result();
        while ($row = $result->fetch_assoc()) {
            $idx = (int)$row['option_index'];
            if ($idx >= 0 && $idx < $optionCount) $counts[$idx] = (int)$row['cnt'];
        }
        $stmt->close();
        return $counts;
    }

    // ================================================================
    // DOCUMENTS – LIST, UPLOAD (NO AUTH), DELETE
    // ================================================================
    private function listDocuments($societyId) {
        try {
            $stmt = $this->conn->prepare(
                "SELECT id, title, category, file_path, created_at
                 FROM tbl_document
                 WHERE society_id = ?
                 ORDER BY created_at DESC"
            );
            $stmt->bind_param('i', $societyId);
            $stmt->execute();
            $result = $stmt->get_result();
            $docs = [];
            while ($row = $result->fetch_assoc()) {

    $row['file_url'] =
        "https://securisglobal.com/community/" .
        ltrim($row['file_path'], '/');

    $docs[] = $row;
}
            ApiResponse::success($docs, 'Documents retrieved');
        } catch (Exception $e) {
            ApiResponse::success([], 'Documents (fallback)');
        }
    }

    /**
     * Upload document – NO AUTHENTICATION REQUIRED
     * Uses society_id = 1, uploaded_by = 1 (fallback)
     */
    private function uploadDocument($societyId) {
        try {
            $userId = 1; // fallback user

            if (empty($_POST['title']) || empty($_POST['category'])) {
                ApiResponse::error('Title and category are required', 400);
            }
            if (!isset($_FILES['file']) || $_FILES['file']['error'] !== UPLOAD_ERR_OK) {
                ApiResponse::error('No file uploaded or upload error', 400);
            }

            $allowedMimes = [
                'application/pdf',
                'application/msword',
                'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
                'application/vnd.ms-excel',
                'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
                'image/jpeg', 'image/png'
            ];
            $finfo = finfo_open(FILEINFO_MIME_TYPE);
            $mime = finfo_file($finfo, $_FILES['file']['tmp_name']);
            finfo_close($finfo);
            if (!in_array($mime, $allowedMimes)) {
                ApiResponse::error('File type not allowed', 400);
            }

            $uploadDir = __DIR__ . '/../../../../uploads/documents/';
            if (!is_dir($uploadDir)) mkdir($uploadDir, 0755, true);

            $ext = pathinfo($_FILES['file']['name'], PATHINFO_EXTENSION);
            $filename = uniqid() . '.' . $ext;
            $filePath = '/uploads/documents/' . $filename;
            $fullPath = $uploadDir . $filename;

            if (!move_uploaded_file($_FILES['file']['tmp_name'], $fullPath)) {
                ApiResponse::error('Failed to save file', 500);
            }

            $stmt = $this->conn->prepare(
                "INSERT INTO tbl_document (society_id, title, category, file_path, uploaded_by)
                 VALUES (?, ?, ?, ?, ?)"
            );
            $title = trim($_POST['title']);
            $category = trim($_POST['category']);
            $stmt->bind_param('isssi', $societyId, $title, $category, $filePath, $userId);
            if (!$stmt->execute()) {
                if (file_exists($fullPath)) unlink($fullPath);
                ApiResponse::error('Database insert failed: ' . $stmt->error, 500);
            }
            $docId = $stmt->insert_id;
            $stmt->close();

            ApiResponse::created(['id' => $docId], 'Document uploaded successfully');
        } catch (Exception $e) {
            ApiResponse::error('Upload error: ' . $e->getMessage(), 500);
        }
    }

    private function deleteDocument($id, $societyId) {
        try {
            $stmt = $this->conn->prepare("SELECT file_path FROM tbl_document WHERE id = ? AND society_id = ?");
            $stmt->bind_param('ii', $id, $societyId);
            $stmt->execute();
            $result = $stmt->get_result();
            if ($result->num_rows === 0) ApiResponse::notFound('Document not found');
            $row = $result->fetch_assoc();
            $stmt->close();

            $fullPath = __DIR__ . '/../../../../' . ltrim($row['file_path'], '/');
            if (file_exists($fullPath)) unlink($fullPath);

            $delStmt = $this->conn->prepare("DELETE FROM tbl_document WHERE id = ?");
            $delStmt->bind_param('i', $id);
            if (!$delStmt->execute()) ApiResponse::error('Failed to delete document', 500);
            $delStmt->close();

            ApiResponse::success(null, 'Document deleted');
        } catch (Exception $e) {
            ApiResponse::error('Delete error: ' . $e->getMessage(), 500);
        }
    }


    private function getOccupiedFlats($societyId)
{
    $stmt = $this->conn->prepare("
        SELECT DISTINCT
            f.id AS flat_id,
            f.flat_number,
            t.name AS tower_name,
            r.id AS resident_id,
            u.name AS resident_name,
            u.phone
        FROM tbl_resident r

        INNER JOIN tbl_flat f
            ON f.id = r.flat_id

        INNER JOIN tbl_tower t
            ON t.id = f.tower_id

        LEFT JOIN tbl_user u
            ON u.id = r.user_id

        WHERE
            r.society_id = ?
            AND r.status = 'approved'

        ORDER BY
            t.name,
            f.flat_number
    ");

    if (!$stmt) {
        ApiResponse::error($this->conn->error, 500);
    }

    $stmt->bind_param("i", $societyId);
    $stmt->execute();

    $result = $stmt->get_result();

    $flats = [];

    while ($row = $result->fetch_assoc()) {

        $flats[] = [
            "flat_id" => (int)$row["flat_id"],
            "flat_number" => $row["flat_number"],
            "tower_name" => $row["tower_name"],
            "resident_id" => (int)$row["resident_id"],
            "resident_name" => $row["resident_name"],
            "phone" => $row["phone"]
        ];
    }

    ApiResponse::success(
        $flats,
        "Occupied flats retrieved successfully"
    );
}


private function getPendingBills($societyId, $flatId)
{
    $stmt = $this->conn->prepare("
        SELECT
            id AS bill_id,
            month,
            year,
            total_amount,
            penalty_amount,
            due_date,
            status
        FROM tbl_maintenance_bill
        WHERE society_id = ?
          AND flat_id = ?
          AND status IN ('pending', 'overdue', 'partially_paid')
        ORDER BY year ASC, month ASC
    ");

    if (!$stmt) {
        ApiResponse::error($this->conn->error, 500);
    }

    $stmt->bind_param("ii", $societyId, $flatId);
    $stmt->execute();

    $result = $stmt->get_result();

    $bills = [];

    while ($row = $result->fetch_assoc()) {

        $bills[] = [
            "bill_id"         => (int)$row["bill_id"],
            "month"           => (int)$row["month"],
            "year"            => (int)$row["year"],
            "total_amount"    => (float)$row["total_amount"],
            "penalty_amount"  => (float)$row["penalty_amount"],
            "due_date"        => $row["due_date"],
            "status"          => $row["status"]
        ];
    }

    ApiResponse::success(
        $bills,
        "Pending bills retrieved successfully"
    );
}

private function getPendingApprovals($societyId)
{
    try {

        $stmt = $this->conn->prepare("
            SELECT
                r.id,
                r.user_id,
                u.name,
                u.phone,
                u.avatar,
                r.resident_type,
                r.status,
                r.created_at,
                f.flat_number,
                t.name AS tower_name

            FROM tbl_resident r

            LEFT JOIN tbl_user u
                ON u.id = r.user_id

            LEFT JOIN tbl_flat f
                ON f.id = r.flat_id

            LEFT JOIN tbl_tower t
                ON t.id = f.tower_id

            WHERE
                r.society_id = ?
                AND r.status = 'pending'

            ORDER BY r.created_at DESC
        ");

        if (!$stmt) {
            ApiResponse::error($this->conn->error, 500);
        }

        $stmt->bind_param("i", $societyId);
        $stmt->execute();

        $result = $stmt->get_result();

        $requests = [];

        while ($row = $result->fetch_assoc()) {

            $requests[] = [

                "resident_id" => (int)$row["id"],
                "user_id" => (int)$row["user_id"],

                "name" => $row["name"],

                "phone" => $row["phone"],

                "avatar" => !empty($row["avatar"])
                    ? "https://securisglobal.com/community/" . ltrim($row["avatar"], "/")
                    : null,

                "resident_type" => $row["resident_type"],

                "flat_number" => $row["flat_number"],

                "tower_name" => $row["tower_name"],

                "status" => $row["status"],

                "requested_on" => $row["created_at"]
            ];
        }

        ApiResponse::success(
            $requests,
            "Pending approvals retrieved successfully"
        );

    } catch (Exception $e) {

        ApiResponse::error($e->getMessage(),500);

    }
}
private function listMeetings($societyId)
{
    try {

        $status = strtolower($_GET['status'] ?? 'all');

        $where = "WHERE society_id = ?";

        if ($status == "upcoming") {

            $where .= " AND meeting_date > NOW()";

        } elseif ($status == "completed") {

            $where .= " AND meeting_date < NOW()";

        } elseif ($status == "ongoing") {

            $where .= " AND DATE(meeting_date)=CURDATE()";

        }

        $stmt = $this->conn->prepare("
           SELECT
    id,
    title,
    meeting_date,
    venue,
    meeting_type,
    agenda,
    status,
    created_at
            FROM tbl_meeting
            $where
            ORDER BY meeting_date DESC
        ");

        if (!$stmt) {
            ApiResponse::error($this->conn->error,500);
        }

        $stmt->bind_param("i",$societyId);

        $stmt->execute();

        $result = $stmt->get_result();

        $meetings = [];

        while($row = $result->fetch_assoc()){

           if($row["status"] == "cancelled"){

    $meetingStatus = "cancelled";

}elseif($row["status"] == "completed"){

    $meetingStatus = "completed";

}elseif($row["status"] == "in_progress"){

    $meetingStatus = "ongoing";

}elseif(strtotime($row["meeting_date"]) > time()){

    $meetingStatus = "upcoming";

}elseif(date("Y-m-d",strtotime($row["meeting_date"])) == date("Y-m-d")){

    $meetingStatus = "ongoing";

}else{

    $meetingStatus = "completed";

}

            $meetings[] = [

                "id" => (int)$row["id"],
                "title" => $row["title"],
                "meeting_date" => $row["meeting_date"],
                "venue" => $row["venue"],
                "meeting_type" => $row["meeting_type"],
                "agenda" => $row["agenda"],
                "status" => $meetingStatus,
                "created_at" => $row["created_at"]

            ];
        }

        ApiResponse::success(
            $meetings,
            "Meetings retrieved successfully"
        );

    } catch(Exception $e){

        ApiResponse::error($e->getMessage(),500);

    }
}


private function cancelMeeting($meetingId, $societyId)
{
    try {

        // Check meeting exists

        $stmt = $this->conn->prepare("
            SELECT id
            FROM tbl_meeting
            WHERE id = ?
            AND society_id = ?
        ");

        $stmt->bind_param("ii",$meetingId,$societyId);

        $stmt->execute();

        $result = $stmt->get_result();

        if($result->num_rows==0){

            ApiResponse::notFound("Meeting not found");

        }

        $stmt->close();

        // Delete Meeting

        $stmt = $this->conn->prepare("
    UPDATE tbl_meeting
    SET status='cancelled'
    WHERE id=?
    AND society_id=?
");

        $stmt->bind_param("ii",$meetingId,$societyId);

        if(!$stmt->execute()){

            ApiResponse::error($stmt->error,500);

        }

        ApiResponse::success(
            null,
            "Meeting cancelled successfully"
        );

    }catch(Exception $e){

        ApiResponse::error($e->getMessage(),500);

    }
}


private function uploadMeetingMinutes($meetingId,$societyId)
{
    try{

        $stmt = $this->conn->prepare("
SELECT id,status
FROM tbl_meeting
WHERE id=?
AND society_id=?
");

$stmt->bind_param(
    "ii",
    $meetingId,
    $societyId
);

$stmt->execute();

$result = $stmt->get_result();

if($result->num_rows==0){

    ApiResponse::notFound("Meeting not found");

}

$meeting = $result->fetch_assoc();

if($meeting["status"] != "completed"){

    ApiResponse::error(
        "Minutes of Meeting can only be uploaded after the meeting is completed.",
        400
    );

}

$stmt->close();

        $minutes = $_POST['minutes'] ?? null;

        if(!isset($_FILES['file'])){

            ApiResponse::error("MOM document is required",400);

        }

        $uploadDir = __DIR__."/../../../../uploads/meetings/";

        if(!is_dir($uploadDir)){

            mkdir($uploadDir,0755,true);

        }

        $extension = strtolower(pathinfo($_FILES['file']['name'],PATHINFO_EXTENSION));

        $allowed = ["pdf","doc","docx"];

        if(!in_array($extension,$allowed)){

            ApiResponse::error(
                "Only PDF, DOC and DOCX are allowed",
                400
            );

        }

        $filename = "mom_".uniqid().".".$extension;

        $destination = $uploadDir.$filename;

        if(!move_uploaded_file($_FILES['file']['tmp_name'],$destination)){

            ApiResponse::error(
                "Failed to upload file",
                500
            );

        }

        $filePath = "/uploads/meetings/".$filename;

        $stmt = $this->conn->prepare("
            UPDATE tbl_meeting
            SET
                minutes=?,
                minutes_file=?
            WHERE id=?
            AND society_id=?
        ");

        $stmt->bind_param(
            "ssii",
            $minutes,
            $filePath,
            $meetingId,
            $societyId
        );

        if(!$stmt->execute()){

            ApiResponse::error($stmt->error,500);

        }

        ApiResponse::success(

            [

                "meeting_id"=>$meetingId,

                "minutes"=>$minutes,

                "minutes_file"=>
                    "https://securisglobal.com/community".$filePath

            ],

            "Meeting MOM uploaded successfully"

        );

    }

    catch(Exception $e){

        ApiResponse::error($e->getMessage(),500);

    }
}



private function getMeetingDetails($meetingId, $societyId)
{
    try {

        $stmt = $this->conn->prepare("
            SELECT
                id,
                society_id,
                title,
                description,
                meeting_type,
                meeting_date,
                venue,
                agenda,
                minutes,
                minutes_file,
                attendees_json,
                status,
                created_by,
                created_at
            FROM tbl_meeting
            WHERE id = ?
            AND society_id = ?
            LIMIT 1
        ");

        if (!$stmt) {
            ApiResponse::error($this->conn->error,500);
        }

        $stmt->bind_param("ii", $meetingId, $societyId);

        $stmt->execute();

        $result = $stmt->get_result();

        if ($result->num_rows == 0) {
            ApiResponse::notFound("Meeting not found");
        }

        $meeting = $result->fetch_assoc();

        ApiResponse::success([

            "id" => (int)$meeting["id"],
            "society_id" => (int)$meeting["society_id"],
            "title" => $meeting["title"],
            "description" => $meeting["description"],
            "meeting_type" => $meeting["meeting_type"],
            "meeting_date" => $meeting["meeting_date"],
            "venue" => $meeting["venue"],
            "agenda" => $meeting["agenda"],
            "minutes" => $meeting["minutes"],
            "minutes_file" => !empty($meeting["minutes_file"])
                ? "https://securisglobal.com/community".$meeting["minutes_file"]
                : null,
            "attendees" => !empty($meeting["attendees_json"])
                ? json_decode($meeting["attendees_json"], true)
                : [],
            "status" => $meeting["status"],
            "created_by" => (int)$meeting["created_by"],
            "created_at" => $meeting["created_at"]

        ], "Meeting details retrieved successfully");

    } catch (Exception $e) {

        ApiResponse::error($e->getMessage(),500);

    }
}



private function getMeetingAttendance($meetingId, $societyId)
{
    try {

        // Verify meeting exists
        $stmt = $this->conn->prepare("
            SELECT id
            FROM tbl_meeting
            WHERE id = ?
            AND society_id = ?
        ");

        $stmt->bind_param("ii", $meetingId, $societyId);
        $stmt->execute();

        $result = $stmt->get_result();

        if ($result->num_rows == 0) {
            ApiResponse::notFound("Meeting not found");
        }

        $stmt->close();

        // Fetch residents with attendance
        $stmt = $this->conn->prepare("
            SELECT
                r.id AS resident_id,
                r.user_id,
                u.name,
                u.phone,
                u.avatar,
                f.flat_number,
                ma.attendance_status

            FROM tbl_resident r

            INNER JOIN tbl_user u
                ON u.id = r.user_id

            INNER JOIN tbl_flat f
                ON f.id = r.flat_id

            LEFT JOIN tbl_meeting_attendance ma
                ON ma.meeting_id = ?
               AND ma.resident_id = r.id

            WHERE
                r.society_id = ?
                AND r.status = 'approved'

            ORDER BY
                f.flat_number,
                u.name
        ");

        $stmt->bind_param("ii", $meetingId, $societyId);

        $stmt->execute();

        $result = $stmt->get_result();

        $attendance = [];

        while ($row = $result->fetch_assoc()) {

            $attendance[] = [

                "resident_id" => (int)$row["resident_id"],
                "user_id" => (int)$row["user_id"],
                "resident_name" => $row["name"],
                "phone" => $row["phone"],
                "avatar" => $row["avatar"],
                "flat_number" => $row["flat_number"],
                "attendance_status" => $row["attendance_status"]

            ];

        }

        ApiResponse::success(
            $attendance,
            "Meeting attendance retrieved successfully"
        );

    } catch (Exception $e) {

        ApiResponse::error($e->getMessage(),500);

    }
}




private function markMeetingAttendance($meetingId, $societyId)
{
    try {

        // Verify meeting exists
        $stmt = $this->conn->prepare("
            SELECT id
            FROM tbl_meeting
            WHERE id = ?
            AND society_id = ?
        ");

        $stmt->bind_param("ii", $meetingId, $societyId);
        $stmt->execute();

        if ($stmt->get_result()->num_rows == 0) {
            ApiResponse::notFound("Meeting not found");
        }

        $stmt->close();

        // Validate request body
        if (
            !isset($this->input["attendance"]) ||
            !is_array($this->input["attendance"])
        ) {
            ApiResponse::error("Attendance array is required", 400);
        }

        // Prepare UPSERT statement
        $stmt = $this->conn->prepare("
            INSERT INTO tbl_meeting_attendance
            (
                meeting_id,
                resident_id,
                attendance_status,
                marked_by
            )
            VALUES
            (
                ?, ?, ?, ?
            )
            ON DUPLICATE KEY UPDATE
                attendance_status = VALUES(attendance_status),
                marked_by = VALUES(marked_by),
                marked_at = CURRENT_TIMESTAMP
        ");

        if (!$stmt) {
            ApiResponse::error($this->conn->error, 500);
        }

        $markedBy = $this->auth->getUserId();

        foreach ($this->input["attendance"] as $row) {

            if (
                empty($row["resident_id"]) ||
                empty($row["attendance_status"])
            ) {
                continue;
            }

            $residentId = (int)$row["resident_id"];
            $status = strtolower($row["attendance_status"]);

            if (!in_array($status, ["present", "absent"])) {
                continue;
            }

            $stmt->bind_param(
                "iisi",
                $meetingId,
                $residentId,
                $status,
                $markedBy
            );

            $stmt->execute();
        }

        ApiResponse::success(
            null,
            "Meeting attendance saved successfully"
        );

    } catch (Exception $e) {

        ApiResponse::error($e->getMessage(), 500);

    }
}

private function createGuard($societyId)
{
    try {

        if (empty($this->input['name'])) {
            ApiResponse::error("Guard name is required",400);
        }

        if (empty($this->input['email'])) {
            ApiResponse::error("Email is required",400);
        }

        if (empty($this->input['password'])) {
            ApiResponse::error("Password is required",400);
        }

        $name = trim($this->input['name']);
      $email = strtolower(trim($this->input["email"] ?? ""));
        $password = password_hash($this->input['password'], PASSWORD_DEFAULT);

        $phone = $this->input['phone'] ?? '';

        $phone = trim($phone);

if (!preg_match('/^[0-9]{10}$/', $phone)) {
    ApiResponse::error("Invalid phone number",400);
    return;
}


        $address = $this->input['address'] ?? '';

        // Check duplicate email
        $stmt = $this->conn->prepare("
            SELECT id
            FROM tbl_guard
            WHERE email=?
            LIMIT 1
        ");

        $stmt->bind_param("s",$email);
        $stmt->execute();

        $result = $stmt->get_result();


if($result->num_rows > 0){

    $stmt->close();

    ApiResponse::error("Email already exists",409);

    return;
}

        $stmt->close();

        $stmt = $this->conn->prepare("
INSERT INTO tbl_guard
(
    society_id,
    name,
    phone,
    email,
    password_hash,
    address,
    status,
    created_by
)
VALUES
(
    ?,?,?,?,?,?,
    'active',
    ?
)
");

       $createdBy = $this->auth->getUserId();

$stmt->bind_param(
    "isssssi",
    $societyId,
    $name,
    $phone,
    $email,
    $password,
    $address,
    $createdBy
);
        if(!$stmt->execute()){

            ApiResponse::error($stmt->error,500);

        }

        ApiResponse::created(

            [
                "guard_id"=>$stmt->insert_id
            ],

            "Guard created successfully"

        );

    }

    catch(Exception $e){

        ApiResponse::error($e->getMessage(),500);

    }
}



private function listGuards($societyId)
{
    try {

        $stmt = $this->conn->prepare("
            SELECT
                id,
                name,
                email,
                phone,
                address,
                photo,
                shift_id,
                status,
                created_at
            FROM tbl_guard
            WHERE society_id = ?
            ORDER BY id DESC
        ");

        if (!$stmt) {
            ApiResponse::error($this->conn->error,500);
        }

        $stmt->bind_param("i",$societyId);

        $stmt->execute();

        $result = $stmt->get_result();

        $guards = [];

        while($row = $result->fetch_assoc()){

            $guards[] = [

                "guard_id"   => (int)$row["id"],
                "name"       => $row["name"],
                "email"      => $row["email"],
                "phone"      => $row["phone"],
                "address"    => $row["address"],
                "photo"      => !empty($row["photo"])
                    ? "https://securisglobal.com/community".$row["photo"]
                    : null,
                "shift_id"   => $row["shift_id"] ? (int)$row["shift_id"] : null,
                "status"     => $row["status"],
                "created_at" => $row["created_at"]

            ];

        }

        ApiResponse::success(
            $guards,
            "Guards retrieved successfully"
        );

    } catch(Exception $e){

        ApiResponse::error($e->getMessage(),500);

    }
}

private function getGuard($guardId, $societyId)
{
    try {

        $stmt = $this->conn->prepare("
            SELECT
                id,
                society_id,
                name,
                email,
                phone,
                address,
                photo,
                shift_id,
                status,
                created_at,
                updated_at
            FROM tbl_guard
            WHERE id = ?
            AND society_id = ?
            LIMIT 1
        ");

        if (!$stmt) {
            ApiResponse::error($this->conn->error, 500);
        }

        $stmt->bind_param("ii", $guardId, $societyId);

        $stmt->execute();

        $result = $stmt->get_result();

        if ($result->num_rows == 0) {

            ApiResponse::notFound("Guard not found");

        }

        $row = $result->fetch_assoc();

        ApiResponse::success([

            "guard_id"    => (int)$row["id"],
            "society_id"  => (int)$row["society_id"],
            "name"        => $row["name"],
            "email"       => $row["email"],
            "phone"       => $row["phone"],
            "address"     => $row["address"],
            "photo"       => !empty($row["photo"])
                                ? "https://securisglobal.com/community".$row["photo"]
                                : null,
            "shift_id"    => $row["shift_id"]
                                ? (int)$row["shift_id"]
                                : null,
            "status"      => $row["status"],
            "created_at"  => $row["created_at"],
            "updated_at"  => $row["updated_at"]

        ], "Guard details retrieved successfully");

    }

    catch (Exception $e) {

        ApiResponse::error($e->getMessage(), 500);

    }
}


private function updateGuard($guardId, $societyId)
{
    try {

        // Check if guard exists
        $stmt = $this->conn->prepare("
            SELECT id
            FROM tbl_guard
            WHERE id = ?
            AND society_id = ?
            LIMIT 1
        ");

        $stmt->bind_param("ii", $guardId, $societyId);
        $stmt->execute();

        if ($stmt->get_result()->num_rows == 0) {

            ApiResponse::notFound("Guard not found");

        }

        $stmt->close();

        $name      = trim($this->input["name"] ?? "");
        $phone     = trim($this->input["phone"] ?? "");
        $email     = trim($this->input["email"] ?? "");
        $address   = trim($this->input["address"] ?? "");
        $shiftId   = !empty($this->input["shift_id"]) ? (int)$this->input["shift_id"] : null;
        $status    = $this->input["status"] ?? "active";

        // Check duplicate email
        $stmt = $this->conn->prepare("
            SELECT id
            FROM tbl_guard
            WHERE email = ?
            AND id != ?
            LIMIT 1
        ");

        $stmt->bind_param("si", $email, $guardId);
        $stmt->execute();

        if ($stmt->get_result()->num_rows > 0) {

            ApiResponse::error("Email already exists",409);

        }

        $stmt->close();

        $stmt = $this->conn->prepare("
            UPDATE tbl_guard
            SET
                name = ?,
                phone = ?,
                email = ?,
                address = ?,
                shift_id = ?,
                status = ?
            WHERE
                id = ?
            AND society_id = ?
        ");

        $stmt->bind_param(
            "ssssisii",
            $name,
            $phone,
            $email,
            $address,
            $shiftId,
            $status,    
            $guardId,
            $societyId
        );

        if (!$stmt->execute()) {

            ApiResponse::error($stmt->error,500);

        }

        ApiResponse::success(
            null,
            "Guard updated successfully"
        );

    }

    catch (Exception $e) {

        ApiResponse::error($e->getMessage(),500);

    }
}



private function deactivateGuard($guardId, $societyId)
{
    try {

        $stmt = $this->conn->prepare("
            SELECT id,status
            FROM tbl_guard
            WHERE id=?
            AND society_id=?
        ");

        $stmt->bind_param("ii",$guardId,$societyId);

        $stmt->execute();

        $result = $stmt->get_result();

        if($result->num_rows==0){

            ApiResponse::notFound("Guard not found");

        }

        $guard = $result->fetch_assoc();

        if($guard["status"]=="inactive"){

            ApiResponse::success(
                null,
                "Guard already deactivated"
            );

        }

        $stmt->close();

        $stmt = $this->conn->prepare("
            UPDATE tbl_guard
            SET status='inactive'
            WHERE id=?
            AND society_id=?
        ");

        $stmt->bind_param(
            "ii",
            $guardId,
            $societyId
        );

        if(!$stmt->execute()){

            ApiResponse::error($stmt->error,500);

        }

        ApiResponse::success(
            null,
            "Guard deactivated successfully"
        );

    }

    catch(Exception $e){

        ApiResponse::error($e->getMessage(),500);

    }
}
private function deleteGuard($guardId,$societyId)
{
    try{

        $stmt=$this->conn->prepare("
            SELECT id
            FROM tbl_guard
            WHERE id=?
            AND society_id=?
        ");

        if(!$stmt){

            ApiResponse::error($this->conn->error,500);

        }

        $stmt->bind_param(
            "ii",
            $guardId,
            $societyId
        );

        $stmt->execute();

        if($stmt->get_result()->num_rows==0){

            ApiResponse::notFound("Guard not found");

        }

        $stmt->close();

        $stmt=$this->conn->prepare("
            DELETE FROM tbl_guard
            WHERE id=?
            AND society_id=?
        ");

        if(!$stmt){

            ApiResponse::error($this->conn->error,500);

        }

        $stmt->bind_param(
            "ii",
            $guardId,
            $societyId
        );

        if(!$stmt->execute()){

            ApiResponse::error($stmt->error,500);

        }

        ApiResponse::success(
            null,
            "Guard deleted permanently"
        );

    }

    catch(Exception $e){

        ApiResponse::error($e->getMessage(),500);

    }
}



private function activateGuard($guardId,$societyId)
{
    try{

        $stmt=$this->conn->prepare("
            SELECT id,status
            FROM tbl_guard
            WHERE id=?
            AND society_id=?
        ");

        $stmt->bind_param(
            "ii",
            $guardId,
            $societyId
        );

        $stmt->execute();

        $result=$stmt->get_result();

        if($result->num_rows==0){

            ApiResponse::notFound("Guard not found");

        }

        $guard=$result->fetch_assoc();

        if($guard["status"]=="active"){

            ApiResponse::success(
                null,
                "Guard already active"
            );

        }

        $stmt->close();

        $stmt=$this->conn->prepare("
            UPDATE tbl_guard
            SET status='active'
            WHERE id=?
            AND society_id=?
        ");

        $stmt->bind_param(
            "ii",
            $guardId,
            $societyId
        );

        if(!$stmt->execute()){

            ApiResponse::error($stmt->error,500);

        }

        ApiResponse::success(
            null,
            "Guard activated successfully"
        );

    }

    catch(Exception $e){

        ApiResponse::error($e->getMessage(),500);

    }
}



}