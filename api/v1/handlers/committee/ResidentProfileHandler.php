<?php
/**
 * ResidentProfileHandler – Handles resident profile data for committee members
 * GET /committee/resident-profile/{residentId}
 * GET /committee/resident-profile/{residentId}/family
 * GET /committee/resident-profile/{residentId}/vehicles
 * GET /committee/resident-profile/{residentId}/complaints
 * GET /committee/resident-profile/{residentId}/bills
 * GET /committee/resident-profile/{residentId}/dashboard
 */

require_once __DIR__ . '/../../../../include/security.php';
require_once __DIR__ . '/../../../../include/helpers.php';

if (!class_exists('ApiResponse')) {
    require_once __DIR__ . '/../ApiResponse.php';
}

class ResidentProfileHandler {
    private $conn;
    private $auth;
    private $input;

    public function __construct($conn, $auth, $input) {
        $this->conn = $conn;
        $this->auth = $auth;
        $this->input = $input;
    }

    /**
     * Main routing method
     */
    public function handle($method, $action, $id, $subAction = null) {
        // Only GET requests are supported
        if ($method !== 'GET') {
            ApiResponse::error('Method not allowed. Only GET requests are supported.', 405);
            return;
        }

        // Resident ID is required
        if (!$id || !is_numeric($id)) {
            ApiResponse::error('Resident ID is required and must be numeric', 400);
            return;
        }

        $residentId = (int)$id;

        try {
            // Authenticate user
            $this->auth->authenticate();
            $societyId = $this->auth->requireSociety();

            // Verify resident belongs to this society and get user_id / flat_id
            $residentData = $this->verifyAndGetResidentData($residentId, $societyId);
            if ($residentData === null) {
                // verifyAndGetResidentData already sent the response
                return;
            }
            $userId = $residentData['user_id'];
            $flatId = $residentData['flat_id'];

            // Route to appropriate method
            switch ($action) {
                case 'resident-profile':
                    switch ($subAction) {
                        case 'family':
                            $this->respond($this->getFamilyMembersData($residentId), 'Family members retrieved successfully');
                            break;
                        case 'vehicles':
                            $this->respond($this->getVehiclesData($residentId), 'Vehicles retrieved successfully');
                            break;
                        case 'complaints':
                            $this->respond($this->getRecentComplaintsData($userId), 'Recent complaints retrieved successfully');
                            break;
                        case 'bills':
                            $this->respond($this->getRecentBillsData($flatId), 'Recent bills retrieved successfully');
                            break;
                        case 'dashboard':
                            $this->getDashboard($residentId, $userId, $flatId);
                            break;
                        default:
                            $residentDetails = $this->getResidentDetailsData($residentId);
                            if ($residentDetails === null) {
                                ApiResponse::notFound('Resident not found');
                                return;
                            }
                            $this->respond($residentDetails, 'Resident details retrieved successfully');
                    }
                    break;
                default:
                    ApiResponse::notFound('Endpoint not found');
            }
        } catch (Exception $e) {
            error_log("ResidentProfileHandler error: " . $e->getMessage() . " in " . $e->getFile() . ":" . $e->getLine());
            ApiResponse::error('Internal server error', 500);
        }
    }

    /**
     * Small helper so every endpoint doesn't repeat the same success call
     */
    private function respond($data, $message) {
        ApiResponse::success($data, $message);
    }

    /**
     * Prepares a statement and bails out with a clean error response if it fails,
     * instead of letting PHP throw a fatal "call to member function on bool".
     */
    private function prepareOrFail($sql) {
        $stmt = $this->conn->prepare($sql);
        if (!$stmt) {
            throw new Exception('Query prepare failed: ' . $this->conn->error);
        }
        return $stmt;
    }

    /**
     * Builds the public avatar URL, or null if none is set.
     */
    private function buildAvatarUrl($avatar) {
        if (empty($avatar)) {
            return null;
        }
        return "https://securisglobal.com/community/" . ltrim($avatar, '/');
    }

    /**
     * Verify resident belongs to society and get user_id and flat_id.
     * Returns null (after sending the error response) if not found.
     */
    private function verifyAndGetResidentData($residentId, $societyId) {
        $stmt = $this->prepareOrFail("
            SELECT id, user_id, flat_id, status
            FROM tbl_resident
            WHERE id = ? AND society_id = ?
        ");
        $stmt->bind_param("ii", $residentId, $societyId);
        $stmt->execute();
        $result = $stmt->get_result();

        if ($result->num_rows === 0) {
            $stmt->close();
            ApiResponse::forbidden('Resident not found or does not belong to your society');
            return null;
        }

        $row = $result->fetch_assoc();
        $stmt->close();

        return [
            'user_id' => $row['user_id'],
            'flat_id' => $row['flat_id']
        ];
    }

    /**
     * Resident details — single source of truth, used by both the direct
     * endpoint and the dashboard.
     */
    private function getResidentDetailsData($residentId) {
        $stmt = $this->prepareOrFail("
            SELECT
                r.id AS resident_id,
                r.user_id,
                r.resident_type,
                r.is_primary,
                r.status,
                r.move_in_date,
                r.society_id,
                u.name,
                u.phone,
                u.email,
                u.avatar,
                f.id AS flat_id,
                f.flat_number,
                t.id AS tower_id,
                t.name AS tower_name,
                s.id AS society_id,
                s.name AS society_name
            FROM tbl_resident r
            LEFT JOIN tbl_user u ON u.id = r.user_id
            LEFT JOIN tbl_flat f ON f.id = r.flat_id
            LEFT JOIN tbl_tower t ON t.id = f.tower_id
            LEFT JOIN tbl_society s ON s.id = r.society_id
            WHERE r.id = ?
        ");

        $stmt->bind_param("i", $residentId);
        $stmt->execute();
        $result = $stmt->get_result();

        if ($result->num_rows === 0) {
            $stmt->close();
            return null;
        }

        $row = $result->fetch_assoc();
        $stmt->close();

        return [
            'resident_id' => (int)$row['resident_id'],
            'user_id' => (int)$row['user_id'],
            'name' => $row['name'],
            'phone' => $row['phone'],
            'email' => $row['email'],
            'avatar' => $this->buildAvatarUrl($row['avatar']),
            'resident_type' => $row['resident_type'],
            'is_primary' => (bool)$row['is_primary'],
            'status' => $row['status'],
            'move_in_date' => $row['move_in_date'],
            'flat' => [
                'id' => $row['flat_id'] ? (int)$row['flat_id'] : null,
                'flat_number' => $row['flat_number']
            ],
            'tower' => [
                'id' => $row['tower_id'] ? (int)$row['tower_id'] : null,
                'name' => $row['tower_name']
            ],
            'society' => [
                'id' => (int)$row['society_id'],
                'name' => $row['society_name']
            ]
        ];
    }

    /**
     * Family members — single source of truth.
     */
    private function getFamilyMembersData($residentId) {
        $stmt = $this->prepareOrFail("
            SELECT id, name, relation, phone, age
            FROM tbl_family_member
            WHERE resident_id = ?
            ORDER BY relation ASC, name ASC
        ");

        $stmt->bind_param("i", $residentId);
        $stmt->execute();
        $result = $stmt->get_result();

        $members = [];
        while ($row = $result->fetch_assoc()) {
            $members[] = [
                'id' => (int)$row['id'],
                'name' => $row['name'],
                'relation' => $row['relation'],
                'phone' => $row['phone'],
                'age' => $row['age'] !== null ? (int)$row['age'] : null
            ];
        }

        $stmt->close();
        return $members;
    }

    /**
     * Vehicles — single source of truth.
     */
    private function getVehiclesData($residentId) {
        $stmt = $this->prepareOrFail("
            SELECT id, vehicle_number, vehicle_type, model, color
            FROM tbl_vehicle
            WHERE resident_id = ?
            ORDER BY vehicle_type ASC, vehicle_number ASC
        ");

        $stmt->bind_param("i", $residentId);
        $stmt->execute();
        $result = $stmt->get_result();

        $vehicles = [];
        while ($row = $result->fetch_assoc()) {
            $vehicles[] = [
                'id' => (int)$row['id'],
                'vehicle_number' => $row['vehicle_number'],
                'vehicle_type' => $row['vehicle_type'],
                'model' => $row['model'],
                'color' => $row['color']
            ];
        }

        $stmt->close();
        return $vehicles;
    }

    /**
     * Recent complaints (latest 5) — single source of truth.
     * Uses raised_by (user_id). If your tbl_complaint actually stores
     * resident_id instead, change the WHERE clause and the $userId param
     * passed in from handle()/getDashboard() accordingly.
     */
    private function getRecentComplaintsData($userId) {
        $stmt = $this->prepareOrFail("
            SELECT
                c.id,
                c.title,
                c.category_id,
                cc.name AS category_name,
                c.status,
                c.priority,
                c.created_at
            FROM tbl_complaint c
            LEFT JOIN tbl_complaint_category cc ON cc.id = c.category_id
            WHERE c.raised_by = ?
            ORDER BY c.created_at DESC
            LIMIT 5
        ");

        $stmt->bind_param("i", $userId);
        $stmt->execute();
        $result = $stmt->get_result();

        $complaints = [];
        while ($row = $result->fetch_assoc()) {
            $complaints[] = [
                'id' => (int)$row['id'],
                'title' => $row['title'],
                'category_id' => (int)$row['category_id'],
                'category_name' => $row['category_name'],
                'status' => $row['status'],
                'priority' => $row['priority'],
                'created_at' => $row['created_at']
            ];
        }

        $stmt->close();
        return $complaints;
    }

    /**
     * Recent bills (latest 5) — single source of truth.
     */
    private function getRecentBillsData($flatId) {
        $stmt = $this->prepareOrFail("
            SELECT
                id AS bill_id,
                month,
                year,
                total_amount,
                penalty_amount,
                status,
                due_date,
                paid_at
            FROM tbl_maintenance_bill
            WHERE flat_id = ?
            ORDER BY year DESC, month DESC, generated_at DESC
            LIMIT 5
        ");

        $stmt->bind_param("i", $flatId);
        $stmt->execute();
        $result = $stmt->get_result();

        $bills = [];
        while ($row = $result->fetch_assoc()) {
            $bills[] = [
                'bill_id' => (int)$row['bill_id'],
                'month' => (int)$row['month'],
                'year' => (int)$row['year'],
                'total_amount' => (float)$row['total_amount'],
                'penalty_amount' => (float)$row['penalty_amount'],
                'status' => $row['status'],
                'due_date' => $row['due_date'],
                'paid_at' => $row['paid_at']
            ];
        }

        $stmt->close();
        return $bills;
    }

    /**
     * Dashboard — just composes the same data methods used by the
     * individual endpoints above. No duplicate SQL.
     */
    private function getDashboard($residentId, $userId, $flatId) {
        $residentData = $this->getResidentDetailsData($residentId);
        if ($residentData === null) {
            ApiResponse::notFound('Resident not found');
            return;
        }

        $dashboard = [
            'resident' => $residentData,
            'family' => $this->getFamilyMembersData($residentId),
            'vehicles' => $this->getVehiclesData($residentId),
            'recent_complaints' => $this->getRecentComplaintsData($userId),
            'recent_bills' => $this->getRecentBillsData($flatId)
        ];

        $this->respond($dashboard, 'Resident dashboard retrieved successfully');
    }
}