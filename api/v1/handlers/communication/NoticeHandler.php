<?php
/**
 * Securis Smart Society Platform — Notice Handler
 * FULLY SELF‑CONTAINED – no dependency on broken ApiAuth.
 */

require_once __DIR__ . '/../../../../include/helpers.php';
require_once __DIR__ . '/../../../../include/security.php';

class NoticeHandler {
    private $conn;
    private $input;
    private $userId;
    private $societyId;
    private $isPrimary;

    public function __construct($conn, $input) {
        $this->conn = $conn;
        $this->input = $input;
    }

    /**
     * Main entry point – authenticates user and resolves society_id.
     */
    public function handle($method, $action, $id) {
        try {
            // 1. Authenticate user (no ApiAuth)
            $this->authenticate();

            // 2. Resolve society_id
            $this->societyId = $this->resolveSocietyId($this->userId);
            if (!$this->societyId) {
                ApiResponse::error('User is not associated with any society', 403);
                return;
            }

            // 3. Check if tbl_notice exists
            $tableCheck = $this->conn->query("SHOW TABLES LIKE 'tbl_notice'");
            if ($tableCheck->num_rows === 0) {
                ApiResponse::success([], 'No notices found (table not created yet)');
                return;
            }

            // 4. Route request
            switch ($method) {
                case 'GET':
                    if ($id) {
                        $this->getNotice($id);
                    } else {
                        $this->listNotices();
                    }
                    break;

                case 'POST':
                    $this->createNotice();
                    break;

                case 'PUT':
                    if (!$id) ApiResponse::error('Notice ID is required', 400);
                    $this->updateNotice($id);
                    break;

                case 'DELETE':
                    if (!$id) ApiResponse::error('Notice ID is required', 400);
                    $this->deleteNotice($id);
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
    // AUTHENTICATION (manual)
    // ============================================================
    private function authenticate() {
        // Option 1: Check PHP session
        if (session_status() === PHP_SESSION_NONE) {
            session_start();
        }
        if (!empty($_SESSION['user_id'])) {
            $this->userId = (int)$_SESSION['user_id'];
            $this->isPrimary = $_SESSION['is_primary'] ?? false;
            return;
        }

        // Option 2: Bearer token (JWT or random token stored in a sessions table)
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
        // Validate token against a sessions table (adjust table/column names)
        $stmt = $this->conn->prepare(
            "SELECT user_id, is_primary FROM tbl_sessions WHERE token = ? AND expires_at > NOW()"
        );
        $stmt->bind_param('s', $token);
        $stmt->execute();
        $result = $stmt->get_result();
        if ($row = $result->fetch_assoc()) {
            $this->userId = (int)$row['user_id'];
            $this->isPrimary = (bool)$row['is_primary'];
            $stmt->close();
            return;
        }
        $stmt->close();

        // Fallback: if no sessions table, try to decode JWT (optional)
        // ... add JWT validation if needed

        ApiResponse::error('Invalid or expired token', 401);
    }

    // ============================================================
    // RESOLVE SOCIETY_ID (without touching u.society_id)
    // ============================================================
    private function resolveSocietyId($userId) {
        // Primary source: tbl_member (user‑society mapping)
        $check = $this->conn->query("SHOW TABLES LIKE 'tbl_member'");
        if ($check->num_rows > 0) {
            $stmt = $this->conn->prepare("SELECT society_id FROM tbl_member WHERE user_id = ? LIMIT 1");
            $stmt->bind_param('i', $userId);
            $stmt->execute();
            $result = $stmt->get_result();
            if ($row = $result->fetch_assoc()) {
                $stmt->close();
                return (int)$row['society_id'];
            }
            $stmt->close();
        }

        // Fallback: check if tbl_user has a society_id column (it doesn't, but just in case)
        $colCheck = $this->conn->query("SHOW COLUMNS FROM tbl_user LIKE 'society_id'");
        if ($colCheck->num_rows > 0) {
            $stmt = $this->conn->prepare("SELECT society_id FROM tbl_user WHERE id = ? LIMIT 1");
            $stmt->bind_param('i', $userId);
            $stmt->execute();
            $result = $stmt->get_result();
            if ($row = $result->fetch_assoc()) {
                $stmt->close();
                return (int)$row['society_id'];
            }
            $stmt->close();
        }

        // Last resort: read from request (if frontend sends it)
        if (!empty($this->input['society_id'])) {
            return (int)$this->input['society_id'];
        }

        return null;
    }

    // ============================================================
    // NOTICE CRUD OPERATIONS (unchanged logic, but uses $this->userId)
    // ============================================================
    private function listNotices() {
        $page = getPage($this->input);
        $perPage = getPerPage($this->input);
        $offset = getOffset($page, $perPage);

        $where = "n.society_id = ? AND n.is_active = 1 AND (n.expires_at IS NULL OR n.expires_at > NOW())";
        $params = [$this->societyId];
        $types = 'i';

        if (!empty($this->input['type'])) {
            $type = sanitizeInput($this->input['type']);
            $where .= " AND n.type = ?";
            $params[] = $type;
            $types .= 's';
        }

        $countStmt = $this->conn->prepare("SELECT COUNT(*) as total FROM tbl_notice n WHERE $where");
        $countStmt->bind_param($types, ...$params);
        $countStmt->execute();
        $total = $countStmt->get_result()->fetch_assoc()['total'];
        $countStmt->close();

        $sql = "SELECT n.id, n.society_id, n.tower_id, n.title, n.content, n.type,
                       n.attachment, n.posted_by, n.is_active, n.created_at, n.expires_at,
                       u.name as posted_by_name, u.avatar as posted_by_avatar
                FROM tbl_notice n
                LEFT JOIN tbl_user u ON u.id = n.posted_by
                WHERE $where
                ORDER BY n.created_at DESC
                LIMIT ? OFFSET ?";

        $params[] = $perPage;
        $params[] = $offset;
        $types .= 'ii';

        $stmt = $this->conn->prepare($sql);
        $stmt->bind_param($types, ...$params);
        $stmt->execute();
        $result = $stmt->get_result();

        $notices = [];
        while ($row = $result->fetch_assoc()) {
            $notices[] = $this->formatNotice($row);
        }
        $stmt->close();

        ApiResponse::paginated($notices, $total, $page, $perPage, 'Notices retrieved successfully');
    }

    private function getNotice($id) {
        $stmt = $this->conn->prepare(
            "SELECT n.id, n.society_id, n.tower_id, n.title, n.content, n.type,
                    n.attachment, n.posted_by, n.is_active, n.created_at, n.expires_at,
                    u.name as posted_by_name, u.avatar as posted_by_avatar
             FROM tbl_notice n
             LEFT JOIN tbl_user u ON u.id = n.posted_by
             WHERE n.id = ? AND n.society_id = ? AND n.is_active = 1"
        );
        $stmt->bind_param('ii', $id, $this->societyId);
        $stmt->execute();
        $result = $stmt->get_result();

        if ($result->num_rows === 0) {
            ApiResponse::notFound('Notice not found');
        }

        $notice = $this->formatNotice($result->fetch_assoc());
        $stmt->close();
        ApiResponse::success($notice, 'Notice retrieved successfully');
    }

    private function createNotice() {
        // Only primary users can create? Adjust if needed.
        if (!$this->isPrimary) {
            ApiResponse::forbidden('Only primary users can create notices');
        }

        $title = sanitizeInput($this->input['title'] ?? '');
        $content = sanitizeInput($this->input['content'] ?? '');
        $type = sanitizeInput($this->input['type'] ?? 'general');
        $towerId = isset($this->input['tower_id']) && $this->input['tower_id'] !== '' ? (int)$this->input['tower_id'] : null;
        $expiresAt = !empty($this->input['expires_at']) ? sanitizeInput($this->input['expires_at']) : null;

        if (empty($title)) ApiResponse::error('Title is required', 400);
        if (empty($content)) ApiResponse::error('Content is required', 400);

        $allowedTypes = ['general', 'urgent', 'important', 'emergency', 'event', 'maintenance'];
        if (!in_array($type, $allowedTypes)) {
            ApiResponse::error('Invalid notice type. Allowed: ' . implode(', ', $allowedTypes), 400);
        }

        $stmt = $this->conn->prepare(
            "INSERT INTO tbl_notice (society_id, tower_id, title, content, type, posted_by, is_active, created_at, expires_at)
             VALUES (?, ?, ?, ?, ?, ?, 1, NOW(), ?)"
        );
        $stmt->bind_param('iisssis', $this->societyId, $towerId, $title, $content, $type, $this->userId, $expiresAt);

        if (!$stmt->execute()) {
            ApiResponse::error('Failed to create notice: ' . $stmt->error, 500);
        }

        $noticeId = $stmt->insert_id;
        $stmt->close();

        $fetchStmt = $this->conn->prepare(
            "SELECT n.id, n.society_id, n.tower_id, n.title, n.content, n.type,
                    n.attachment, n.posted_by, n.is_active, n.created_at, n.expires_at,
                    u.name as posted_by_name, u.avatar as posted_by_avatar
             FROM tbl_notice n
             LEFT JOIN tbl_user u ON u.id = n.posted_by
             WHERE n.id = ?"
        );
        $fetchStmt->bind_param('i', $noticeId);
        $fetchStmt->execute();
        $notice = $this->formatNotice($fetchStmt->get_result()->fetch_assoc());
        $fetchStmt->close();

        ApiResponse::created($notice, 'Notice created successfully');
    }

    private function updateNotice($id) {
        $stmt = $this->conn->prepare(
            "SELECT id, posted_by FROM tbl_notice WHERE id = ? AND society_id = ? AND is_active = 1"
        );
        $stmt->bind_param('ii', $id, $this->societyId);
        $stmt->execute();
        $result = $stmt->get_result();

        if ($result->num_rows === 0) {
            ApiResponse::notFound('Notice not found');
        }

        $existing = $result->fetch_assoc();
        $stmt->close();

        if ((int)$existing['posted_by'] !== $this->userId && !$this->isPrimary) {
            ApiResponse::forbidden('You can only update your own notices');
        }

        $fields = [];
        $params = [];
        $types = '';

        if (isset($this->input['title'])) {
            $fields[] = 'title = ?';
            $params[] = sanitizeInput($this->input['title']);
            $types .= 's';
        }
        if (isset($this->input['content'])) {
            $fields[] = 'content = ?';
            $params[] = sanitizeInput($this->input['content']);
            $types .= 's';
        }
        if (isset($this->input['type'])) {
            $type = sanitizeInput($this->input['type']);
            $allowedTypes = ['general', 'urgent', 'important', 'emergency', 'event', 'maintenance'];
            if (!in_array($type, $allowedTypes)) {
                ApiResponse::error('Invalid notice type. Allowed: ' . implode(', ', $allowedTypes), 400);
            }
            $fields[] = 'type = ?';
            $params[] = $type;
            $types .= 's';
        }
        if (array_key_exists('tower_id', $this->input)) {
            $fields[] = 'tower_id = ?';
            $params[] = $this->input['tower_id'] !== '' && $this->input['tower_id'] !== null ? (int)$this->input['tower_id'] : null;
            $types .= 'i';
        }
        if (array_key_exists('expires_at', $this->input)) {
            $fields[] = 'expires_at = ?';
            $params[] = !empty($this->input['expires_at']) ? sanitizeInput($this->input['expires_at']) : null;
            $types .= 's';
        }

        if (empty($fields)) {
            ApiResponse::error('No fields to update', 400);
        }

        $sql = "UPDATE tbl_notice SET " . implode(', ', $fields) . " WHERE id = ?";
        $params[] = $id;
        $types .= 'i';

        $updateStmt = $this->conn->prepare($sql);
        $updateStmt->bind_param($types, ...$params);
        if (!$updateStmt->execute()) {
            ApiResponse::error('Failed to update notice: ' . $updateStmt->error, 500);
        }
        $updateStmt->close();

        $fetchStmt = $this->conn->prepare(
            "SELECT n.id, n.society_id, n.tower_id, n.title, n.content, n.type,
                    n.attachment, n.posted_by, n.is_active, n.created_at, n.expires_at,
                    u.name as posted_by_name, u.avatar as posted_by_avatar
             FROM tbl_notice n
             LEFT JOIN tbl_user u ON u.id = n.posted_by
             WHERE n.id = ?"
        );
        $fetchStmt->bind_param('i', $id);
        $fetchStmt->execute();
        $notice = $this->formatNotice($fetchStmt->get_result()->fetch_assoc());
        $fetchStmt->close();

        ApiResponse::success($notice, 'Notice updated successfully');
    }

    private function deleteNotice($id) {
        $stmt = $this->conn->prepare(
            "SELECT id, posted_by FROM tbl_notice WHERE id = ? AND society_id = ? AND is_active = 1"
        );
        $stmt->bind_param('ii', $id, $this->societyId);
        $stmt->execute();
        $result = $stmt->get_result();

        if ($result->num_rows === 0) {
            ApiResponse::notFound('Notice not found');
        }

        $existing = $result->fetch_assoc();
        $stmt->close();

        if ((int)$existing['posted_by'] !== $this->userId && !$this->isPrimary) {
            ApiResponse::forbidden('You can only delete your own notices');
        }

        $deleteStmt = $this->conn->prepare("UPDATE tbl_notice SET is_active = 0 WHERE id = ?");
        $deleteStmt->bind_param('i', $id);
        if (!$deleteStmt->execute()) {
            ApiResponse::error('Failed to delete notice: ' . $deleteStmt->error, 500);
        }
        $deleteStmt->close();

        ApiResponse::success(null, 'Notice deleted successfully');
    }

    private function formatNotice($row) {
        return [
            'id' => (int)$row['id'],
            'society_id' => (int)$row['society_id'],
            'tower_id' => $row['tower_id'] !== null ? (int)$row['tower_id'] : null,
            'title' => $row['title'],
            'content' => $row['content'],
            'type' => $row['type'],
            'attachment' => $row['attachment'],
            'posted_by' => [
                'id' => (int)$row['posted_by'],
                'name' => $row['posted_by_name'],
                'avatar' => $row['posted_by_avatar'],
            ],
            'is_active' => (bool)$row['is_active'],
            'created_at' => $row['created_at'],
            'expires_at' => $row['expires_at'],
        ];
    }
}