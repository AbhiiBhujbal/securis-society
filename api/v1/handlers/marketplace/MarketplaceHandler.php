<?php
/**
 * Marketplace Handler – COMPLETE
 * Handles: Classifieds, Services, Reviews, Carpool
 */

error_reporting(0);
ini_set('display_errors', 0);

require_once __DIR__ . '/../../../../include/security.php';

// Ensure ApiResponse exists
if (!class_exists('ApiResponse')) {
    class ApiResponse {
        public static function success($data, $msg = 'Success', $code = 200) {
            http_response_code($code);
            echo json_encode(['success' => true, 'message' => $msg, 'data' => $data, 'timestamp' => date('c')]);
            exit;
        }
        public static function created($data, $msg = 'Created') { self::success($data, $msg, 201); }
        public static function error($msg, $code = 500) {
            http_response_code($code);
            echo json_encode(['success' => false, 'message' => $msg, 'timestamp' => date('c')]);
            exit;
        }
        public static function notFound($msg = 'Not found') { self::error($msg, 404); }
        public static function paginated($data, $total, $page, $perPage, $msg = 'Success') {
            http_response_code(200);
            echo json_encode([
                'success' => true,
                'message' => $msg,
                'data' => $data,
                'pagination' => [
                    'total' => (int)$total,
                    'per_page' => (int)$perPage,
                    'current_page' => (int)$page,
                    'last_page' => ceil($total / $perPage)
                ],
                'timestamp' => date('c')
            ]);
            exit;
        }
    }
}

// Fallback helpers
if (!function_exists('sanitizeInput')) {
    function sanitizeInput($input) { return htmlspecialchars(strip_tags(trim($input)), ENT_QUOTES, 'UTF-8'); }
}
if (!function_exists('getPage')) {
    function getPage($input) { return isset($input['page']) ? (int)$input['page'] : 1; }
}
if (!function_exists('getPerPage')) {
    function getPerPage($input) { return isset($input['per_page']) ? (int)$input['per_page'] : 20; }
}
if (!function_exists('getOffset')) {
    function getOffset($page, $perPage) { return ($page - 1) * $perPage; }
}

class MarketplaceHandler {
    private $conn;
    private $auth;
    private $input;
    private $user;
    private $societyId;

    public function __construct($conn, $auth, $input) {
        $this->conn = $conn;
        $this->auth = $auth;
        $this->input = $input;
        $this->ensureTables();
    }

    private function ensureTables() {
        // tbl_service_provider
        $this->conn->query("CREATE TABLE IF NOT EXISTS tbl_service_provider (
            id INT PRIMARY KEY AUTO_INCREMENT,
            society_id INT NOT NULL,
            name VARCHAR(100) NOT NULL,
            service_category VARCHAR(50) NOT NULL,
            phone VARCHAR(20),
            description TEXT,
            photo VARCHAR(255),
            avg_rating DECIMAL(3,2) DEFAULT 0.00,
            total_reviews INT DEFAULT 0,
            is_verified TINYINT(1) DEFAULT 0,
            added_by INT NOT NULL,
            status ENUM('active','inactive') DEFAULT 'active',
            created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
            INDEX(society_id)
        )");
        $this->conn->query("ALTER TABLE tbl_service_provider MODIFY id INT NOT NULL AUTO_INCREMENT");

        // tbl_classified
        $this->conn->query("CREATE TABLE IF NOT EXISTS tbl_classified (
            id INT PRIMARY KEY AUTO_INCREMENT,
            society_id INT NOT NULL,
            user_id INT NOT NULL,
            type ENUM('sell','buy','rent','free','lost','found') NOT NULL,
            category VARCHAR(50) DEFAULT 'general',
            title VARCHAR(255) NOT NULL,
            description TEXT,
            price DECIMAL(10,2) DEFAULT NULL,
            images_json TEXT DEFAULT NULL,
            contact_phone VARCHAR(20),
            status ENUM('active','sold','expired','removed') DEFAULT 'active',
            expires_at DATETIME DEFAULT NULL,
            created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
            INDEX(society_id),
            INDEX(user_id)
        )");
        $this->conn->query("ALTER TABLE tbl_classified MODIFY id INT NOT NULL AUTO_INCREMENT");

        // tbl_service_review
        $this->conn->query("CREATE TABLE IF NOT EXISTS tbl_service_review (
            id INT PRIMARY KEY AUTO_INCREMENT,
            provider_id INT NOT NULL,
            user_id INT NOT NULL,
            rating INT NOT NULL,
            review TEXT,
            created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
            UNIQUE KEY unique_review (provider_id, user_id)
        )");
        $this->conn->query("ALTER TABLE tbl_service_review MODIFY id INT NOT NULL AUTO_INCREMENT");

        // tbl_carpool
        $this->conn->query("CREATE TABLE IF NOT EXISTS tbl_carpool (
            id INT PRIMARY KEY AUTO_INCREMENT,
            society_id INT NOT NULL,
            user_id INT NOT NULL,
            type ENUM('offer','request') NOT NULL,
            from_location VARCHAR(255) NOT NULL,
            to_location VARCHAR(255) NOT NULL,
            departure_time VARCHAR(20),
            days_json TEXT,
            seats_available INT DEFAULT 1,
            vehicle_type VARCHAR(50),
            notes TEXT,
            status ENUM('active','inactive','expired') DEFAULT 'active',
            created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
            INDEX(society_id)
        )");
        $this->conn->query("ALTER TABLE tbl_carpool MODIFY id INT NOT NULL AUTO_INCREMENT");
    }

    private function uploadFile($file, $folder = 'marketplace') {
        $uploadDir = $_SERVER['DOCUMENT_ROOT'] . '/community/uploads/' . $folder . '/';
        if (!file_exists($uploadDir)) mkdir($uploadDir, 0777, true);
        $ext = strtolower(pathinfo($file['name'], PATHINFO_EXTENSION));
        $allowed = ['jpg','jpeg','png','webp','gif'];
        if (!in_array($ext, $allowed)) return ['error' => 'Invalid file type'];
        $fileName = uniqid() . '.' . $ext;
        $targetPath = $uploadDir . $fileName;
        if (move_uploaded_file($file['tmp_name'], $targetPath)) {
            return ['path' => '/community/uploads/' . $folder . '/' . $fileName, 'name' => $fileName];
        }
        return ['error' => 'Upload failed'];
    }

    public function handle($method, $action, $id, $subAction = null) {
        try {
            $this->user = $this->auth->authenticate();
            $this->societyId = $this->auth->requireSociety();

            // If action is 'carpool' or 'carpools' (for backward compatibility)
            if ($action === 'carpool' || $action === 'carpools') {
                $action = 'carpool';
            }

            switch ($method) {
                case 'GET':
                    if ($action === 'services') {
                        if ($id) $this->getServiceProvider($id);
                        else $this->listServiceProviders();
                    } elseif ($action === 'classifieds') {
                        if ($id) $this->getClassified($id);
                        else $this->listClassifieds();
                    } elseif ($action === 'carpool') {
                        $this->listCarpool();
                    } else {
                        ApiResponse::error('Invalid action', 400);
                    }
                    break;

                case 'POST':
                    if ($action === 'services') {
                        $this->addServiceProvider();
                    } elseif ($action === 'classifieds') {
                        $this->createClassified();
                    } elseif ($action === 'carpool') {
                        $this->createCarpool();
                    } elseif ($action === 'reviews') {
                        $this->addReview();
                    } else {
                        ApiResponse::error('Invalid action', 400);
                    }
                    break;

                case 'PUT':
                    if (!$id) ApiResponse::error('ID required', 400);
                    if ($action === 'classifieds') {
                        if (strpos($_SERVER['REQUEST_URI'] ?? '', '/mark-sold') !== false)
                            $this->markClassifiedSold($id);
                        else $this->updateClassified($id);
                    } elseif ($action === 'services') {
                        if (strpos($_SERVER['REQUEST_URI'] ?? '', '/verify') !== false)
                            $this->verifyServiceProvider($id);
                        else ApiResponse::error('Invalid action', 400);
                    } elseif ($action === 'carpool') {
                        $this->updateCarpool($id);
                    } else {
                        ApiResponse::error('Invalid action', 400);
                    }
                    break;

                case 'DELETE':
                    if (!$id) ApiResponse::error('ID required', 400);
                    if ($action === 'classifieds') $this->deleteClassified($id);
                    elseif ($action === 'carpool') $this->deleteCarpool($id);
                    else ApiResponse::error('Invalid action', 400);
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

    // ==================== SERVICES ====================

    private function listServiceProviders() {
        $page = getPage($this->input);
        $perPage = getPerPage($this->input);
        $offset = getOffset($page, $perPage);

        $where = "society_id = ? AND status = 'active'";
        $params = [$this->societyId];
        $types = 'i';

        if (!empty($this->input['service_category'])) {
            $where .= " AND service_category = ?";
            $params[] = $this->input['service_category'];
            $types .= 's';
        }

        $countStmt = $this->conn->prepare("SELECT COUNT(*) as total FROM tbl_service_provider WHERE $where");
        $countStmt->bind_param($types, ...$params);
        $countStmt->execute();
        $total = $countStmt->get_result()->fetch_assoc()['total'];
        $countStmt->close();

        $sql = "SELECT * FROM tbl_service_provider WHERE $where ORDER BY avg_rating DESC LIMIT ? OFFSET ?";
        $params[] = $perPage;
        $params[] = $offset;
        $types .= 'ii';
        $stmt = $this->conn->prepare($sql);
        $stmt->bind_param($types, ...$params);
        $stmt->execute();
        $result = $stmt->get_result();

        $data = [];
        while ($row = $result->fetch_assoc()) {
            $row['id'] = (int)$row['id'];
            $row['avg_rating'] = (float)$row['avg_rating'];
            $row['total_reviews'] = (int)$row['total_reviews'];
            $data[] = $row;
        }
        $stmt->close();

        ApiResponse::paginated($data, $total, $page, $perPage, 'Service providers retrieved');
    }

    private function getServiceProvider($id) {
        $stmt = $this->conn->prepare(
            "SELECT * FROM tbl_service_provider WHERE id = ? AND society_id = ?"
        );
        $stmt->bind_param('ii', $id, $this->societyId);
        $stmt->execute();
        $row = $stmt->get_result()->fetch_assoc();
        $stmt->close();
        if (!$row) ApiResponse::notFound('Service provider not found');
        $row['id'] = (int)$row['id'];
        $row['avg_rating'] = (float)$row['avg_rating'];
        $row['total_reviews'] = (int)$row['total_reviews'];
        ApiResponse::success($row, 'Provider detail');
    }

    private function addServiceProvider() {
        $userId = $this->auth->getUserId();

        $name = sanitizeInput($this->input['name'] ?? '');
        $serviceCategory = sanitizeInput($this->input['service_category'] ?? '');
        $phone = sanitizeInput($this->input['phone'] ?? '');
        $description = sanitizeInput($this->input['description'] ?? '');

        if (empty($name)) ApiResponse::error('Name is required', 400);
        if (empty($serviceCategory)) ApiResponse::error('Category is required', 400);
        if (empty($phone)) ApiResponse::error('Phone is required', 400);

        $photo = null;
        if (isset($_FILES['photo']) && $_FILES['photo']['error'] === UPLOAD_ERR_OK) {
            $upload = $this->uploadFile($_FILES['photo'], 'services');
            if (isset($upload['error'])) ApiResponse::error($upload['error'], 400);
            $photo = $upload['path'];
        }

        $stmt = $this->conn->prepare(
            "INSERT INTO tbl_service_provider (society_id, name, service_category, phone, description, photo, added_by, status)
             VALUES (?, ?, ?, ?, ?, ?, ?, 'active')"
        );
        $stmt->bind_param('isssssi', $this->societyId, $name, $serviceCategory, $phone, $description, $photo, $userId);
        if (!$stmt->execute()) {
            ApiResponse::error('Failed to add provider: ' . $stmt->error, 500);
        }
        $id = $stmt->insert_id;
        $stmt->close();

        $this->getServiceProvider($id);
    }

    private function verifyServiceProvider($id) {
        // Primary only
        $this->auth->requirePrimary();
        $stmt = $this->conn->prepare("UPDATE tbl_service_provider SET is_verified = 1 WHERE id = ? AND society_id = ?");
        $stmt->bind_param('ii', $id, $this->societyId);
        if (!$stmt->execute()) ApiResponse::error('Failed to verify', 500);
        $stmt->close();
        ApiResponse::success(['id' => (int)$id, 'verified' => true], 'Provider verified');
    }

    // ==================== REVIEWS ====================

    private function addReview() {
        $userId = $this->auth->getUserId();
        $providerId = (int)($this->input['provider_id'] ?? 0);
        $rating = (int)($this->input['rating'] ?? 0);
        $review = sanitizeInput($this->input['review'] ?? '');

        if (!$providerId) ApiResponse::error('provider_id required', 400);
        if ($rating < 1 || $rating > 5) ApiResponse::error('Rating 1-5', 400);

        // Check if provider exists
        $check = $this->conn->prepare("SELECT id FROM tbl_service_provider WHERE id = ? AND society_id = ?");
        $check->bind_param('ii', $providerId, $this->societyId);
        $check->execute();
        if ($check->get_result()->num_rows === 0) ApiResponse::notFound('Provider not found');
        $check->close();

        // Check duplicate review
        $dup = $this->conn->prepare("SELECT id FROM tbl_service_review WHERE provider_id = ? AND user_id = ?");
        $dup->bind_param('ii', $providerId, $userId);
        $dup->execute();
        if ($dup->get_result()->num_rows > 0) ApiResponse::error('You already reviewed this provider', 409);
        $dup->close();

        $stmt = $this->conn->prepare("INSERT INTO tbl_service_review (provider_id, user_id, rating, review) VALUES (?, ?, ?, ?)");
        $stmt->bind_param('iiis', $providerId, $userId, $rating, $review);
        if (!$stmt->execute()) ApiResponse::error('Failed to add review', 500);
        $stmt->close();

        // Update provider's average rating
        $this->conn->query("UPDATE tbl_service_provider 
            SET avg_rating = (SELECT AVG(rating) FROM tbl_service_review WHERE provider_id = $providerId),
                total_reviews = (SELECT COUNT(*) FROM tbl_service_review WHERE provider_id = $providerId)
            WHERE id = $providerId");

        ApiResponse::created(['provider_id' => $providerId, 'rating' => $rating], 'Review added');
    }

    // ==================== CLASSIFIEDS ====================

    private function listClassifieds() {
        $page = getPage($this->input);
        $perPage = getPerPage($this->input);
        $offset = getOffset($page, $perPage);

        $where = "society_id = ? AND status = 'active'";
        $params = [$this->societyId];
        $types = 'i';

        if (!empty($this->input['type'])) {
            $where .= " AND type = ?";
            $params[] = $this->input['type'];
            $types .= 's';
        }
        if (!empty($this->input['category'])) {
            $where .= " AND category = ?";
            $params[] = $this->input['category'];
            $types .= 's';
        }

        $countStmt = $this->conn->prepare("SELECT COUNT(*) as total FROM tbl_classified WHERE $where");
        $countStmt->bind_param($types, ...$params);
        $countStmt->execute();
        $total = $countStmt->get_result()->fetch_assoc()['total'];
        $countStmt->close();

        $sql = "SELECT c.*, u.name as user_name, u.avatar as user_avatar
                FROM tbl_classified c
                LEFT JOIN tbl_user u ON u.id = c.user_id
                WHERE $where
                ORDER BY c.created_at DESC
                LIMIT ? OFFSET ?";
        $params[] = $perPage;
        $params[] = $offset;
        $types .= 'ii';
        $stmt = $this->conn->prepare($sql);
        $stmt->bind_param($types, ...$params);
        $stmt->execute();
        $result = $stmt->get_result();

        $data = [];
        while ($row = $result->fetch_assoc()) {
            $row['id'] = (int)$row['id'];
            $row['images'] = $row['images_json'] ? json_decode($row['images_json'], true) : [];
            unset($row['images_json']);
            $data[] = $row;
        }
        $stmt->close();

        ApiResponse::paginated($data, $total, $page, $perPage, 'Classifieds retrieved');
    }

    private function getClassified($id) {
        $stmt = $this->conn->prepare(
            "SELECT c.*, u.name as user_name, u.avatar as user_avatar
             FROM tbl_classified c
             LEFT JOIN tbl_user u ON u.id = c.user_id
             WHERE c.id = ? AND c.society_id = ?"
        );
        $stmt->bind_param('ii', $id, $this->societyId);
        $stmt->execute();
        $row = $stmt->get_result()->fetch_assoc();
        $stmt->close();
        if (!$row) ApiResponse::notFound('Classified not found');
        $row['id'] = (int)$row['id'];
        $row['images'] = $row['images_json'] ? json_decode($row['images_json'], true) : [];
        unset($row['images_json']);
        ApiResponse::success($row, 'Classified detail');
    }

    private function createClassified() {
        $userId = $this->auth->getUserId();

        $type = sanitizeInput($this->input['type'] ?? '');
        $category = sanitizeInput($this->input['category'] ?? 'general');
        $title = sanitizeInput($this->input['title'] ?? '');
        $description = sanitizeInput($this->input['description'] ?? '');
        $price = isset($this->input['price']) ? (float)$this->input['price'] : null;
        $contactPhone = sanitizeInput($this->input['contact_phone'] ?? '');

        if (empty($type) || !in_array($type, ['sell','buy','rent','free','lost','found']))
            ApiResponse::error('Invalid type', 400);
        if (empty($title)) ApiResponse::error('Title is required', 400);

        $imagesJson = null;
        if (isset($_FILES['images'])) {
            $images = [];
            $files = $_FILES['images'];
            if (is_array($files['name'])) {
                for ($i = 0; $i < count($files['name']); $i++) {
                    if ($files['error'][$i] === UPLOAD_ERR_OK) {
                        $single = ['name' => $files['name'][$i], 'type' => $files['type'][$i], 'tmp_name' => $files['tmp_name'][$i], 'error' => $files['error'][$i], 'size' => $files['size'][$i]];
                        $upload = $this->uploadFile($single, 'classifieds');
                        if (isset($upload['error'])) ApiResponse::error($upload['error'], 400);
                        $images[] = $upload['path'];
                    }
                }
            } else {
                if ($files['error'] === UPLOAD_ERR_OK) {
                    $upload = $this->uploadFile($files, 'classifieds');
                    if (isset($upload['error'])) ApiResponse::error($upload['error'], 400);
                    $images[] = $upload['path'];
                }
            }
            if (!empty($images)) $imagesJson = json_encode($images);
        }

        $expiresAt = date('Y-m-d H:i:s', strtotime('+30 days'));

        $stmt = $this->conn->prepare(
            "INSERT INTO tbl_classified (society_id, user_id, type, category, title, description, price, images_json, contact_phone, status, expires_at)
             VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, 'active', ?)"
        );
        $stmt->bind_param('iissssdsss', $this->societyId, $userId, $type, $category, $title, $description, $price, $imagesJson, $contactPhone, $expiresAt);
        if (!$stmt->execute()) ApiResponse::error('Failed to create: ' . $stmt->error, 500);
        $id = $stmt->insert_id;
        $stmt->close();

        $this->getClassified($id);
    }

    private function updateClassified($id) {
        $userId = $this->auth->getUserId();
        // Check ownership
        $check = $this->conn->prepare("SELECT user_id FROM tbl_classified WHERE id = ? AND society_id = ?");
        $check->bind_param('ii', $id, $this->societyId);
        $check->execute();
        $row = $check->get_result()->fetch_assoc();
        $check->close();
        if (!$row || (int)$row['user_id'] !== $userId) ApiResponse::forbidden('You can only edit your own');

        $fields = []; $params = []; $types = '';
        if (isset($this->input['type'])) {
            $type = sanitizeInput($this->input['type']);
            if (!in_array($type, ['sell','buy','rent','free','lost','found'])) ApiResponse::error('Invalid type', 400);
            $fields[] = 'type = ?'; $params[] = $type; $types .= 's';
        }
        if (isset($this->input['category'])) {
            $fields[] = 'category = ?'; $params[] = sanitizeInput($this->input['category']); $types .= 's';
        }
        if (isset($this->input['title'])) {
            $title = sanitizeInput($this->input['title']);
            if (empty($title)) ApiResponse::error('Title cannot be empty', 400);
            $fields[] = 'title = ?'; $params[] = $title; $types .= 's';
        }
        if (isset($this->input['description'])) {
            $fields[] = 'description = ?'; $params[] = sanitizeInput($this->input['description']); $types .= 's';
        }
        if (isset($this->input['price'])) {
            $fields[] = 'price = ?'; $params[] = (float)$this->input['price']; $types .= 'd';
        }
        if (isset($this->input['contact_phone'])) {
            $fields[] = 'contact_phone = ?'; $params[] = sanitizeInput($this->input['contact_phone']); $types .= 's';
        }
        if (empty($fields)) ApiResponse::error('No fields to update', 400);

        $sql = "UPDATE tbl_classified SET " . implode(', ', $fields) . " WHERE id = ?";
        $params[] = $id; $types .= 'i';
        $stmt = $this->conn->prepare($sql);
        $stmt->bind_param($types, ...$params);
        if (!$stmt->execute()) ApiResponse::error('Failed to update', 500);
        $stmt->close();

        $this->getClassified($id);
    }

    private function markClassifiedSold($id) {
        $userId = $this->auth->getUserId();
        $check = $this->conn->prepare("SELECT user_id, status FROM tbl_classified WHERE id = ? AND society_id = ?");
        $check->bind_param('ii', $id, $this->societyId);
        $check->execute();
        $row = $check->get_result()->fetch_assoc();
        $check->close();
        if (!$row || (int)$row['user_id'] !== $userId) ApiResponse::forbidden('Only owner');
        if ($row['status'] !== 'active') ApiResponse::error('Only active items can be marked sold', 400);

        $stmt = $this->conn->prepare("UPDATE tbl_classified SET status = 'sold' WHERE id = ?");
        $stmt->bind_param('i', $id);
        if (!$stmt->execute()) ApiResponse::error('Failed to update', 500);
        $stmt->close();
        ApiResponse::success(['id' => (int)$id, 'status' => 'sold'], 'Marked as sold');
    }

    private function deleteClassified($id) {
        $userId = $this->auth->getUserId();
        $isPrimary = $this->user['is_primary'];
        $check = $this->conn->prepare("SELECT user_id FROM tbl_classified WHERE id = ? AND society_id = ?");
        $check->bind_param('ii', $id, $this->societyId);
        $check->execute();
        $row = $check->get_result()->fetch_assoc();
        $check->close();
        if (!$row || ((int)$row['user_id'] !== $userId && !$isPrimary)) ApiResponse::forbidden('Cannot delete');

        $stmt = $this->conn->prepare("UPDATE tbl_classified SET status = 'removed' WHERE id = ?");
        $stmt->bind_param('i', $id);
        if (!$stmt->execute()) ApiResponse::error('Failed to delete', 500);
        $stmt->close();
        ApiResponse::success(null, 'Classified removed');
    }

    // ==================== CARPOOL ====================

    private function listCarpool() {
        $page = getPage($this->input);
        $perPage = getPerPage($this->input);
        $offset = getOffset($page, $perPage);

        $where = "society_id = ? AND status = 'active'";
        $params = [$this->societyId];
        $types = 'i';

        if (!empty($this->input['type'])) {
            $where .= " AND type = ?";
            $params[] = $this->input['type'];
            $types .= 's';
        }

        $countStmt = $this->conn->prepare("SELECT COUNT(*) as total FROM tbl_carpool WHERE $where");
        $countStmt->bind_param($types, ...$params);
        $countStmt->execute();
        $total = $countStmt->get_result()->fetch_assoc()['total'];
        $countStmt->close();

        $sql = "SELECT c.*, u.name as user_name, u.avatar as user_avatar
                FROM tbl_carpool c
                LEFT JOIN tbl_user u ON u.id = c.user_id
                WHERE $where
                ORDER BY c.created_at DESC
                LIMIT ? OFFSET ?";
        $params[] = $perPage;
        $params[] = $offset;
        $types .= 'ii';
        $stmt = $this->conn->prepare($sql);
        $stmt->bind_param($types, ...$params);
        $stmt->execute();
        $result = $stmt->get_result();

        $data = [];
        while ($row = $result->fetch_assoc()) {
            $row['id'] = (int)$row['id'];
            $row['days'] = $row['days_json'] ? json_decode($row['days_json'], true) : [];
            unset($row['days_json']);
            $data[] = $row;
        }
        $stmt->close();

        ApiResponse::paginated($data, $total, $page, $perPage, 'Carpool listings retrieved');
    }

    private function createCarpool() {
        $userId = $this->auth->getUserId();

        $type = sanitizeInput($this->input['type'] ?? '');
        $fromLocation = sanitizeInput($this->input['from_location'] ?? '');
        $toLocation = sanitizeInput($this->input['to_location'] ?? '');
        $departureTime = sanitizeInput($this->input['departure_time'] ?? '');
        $daysJson = isset($this->input['days']) ? json_encode($this->input['days']) : null;
        $seatsAvailable = isset($this->input['seats_available']) ? (int)$this->input['seats_available'] : 1;
        $vehicleType = sanitizeInput($this->input['vehicle_type'] ?? '');
        $notes = sanitizeInput($this->input['notes'] ?? '');

        if (empty($type) || !in_array($type, ['offer','request'])) ApiResponse::error('Invalid type', 400);
        if (empty($fromLocation)) ApiResponse::error('From location is required', 400);
        if (empty($toLocation)) ApiResponse::error('To location is required', 400);

        $stmt = $this->conn->prepare(
            "INSERT INTO tbl_carpool (society_id, user_id, type, from_location, to_location, departure_time, days_json, seats_available, vehicle_type, notes, status)
             VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 'active')"
        );
        $stmt->bind_param('iisssssisss', $this->societyId, $userId, $type, $fromLocation, $toLocation, $departureTime, $daysJson, $seatsAvailable, $vehicleType, $notes);
        if (!$stmt->execute()) ApiResponse::error('Failed to create carpool: ' . $stmt->error, 500);
        $id = $stmt->insert_id;
        $stmt->close();

        // Fetch and return created
        $fetch = $this->conn->prepare("SELECT c.*, u.name as user_name, u.avatar as user_avatar
            FROM tbl_carpool c LEFT JOIN tbl_user u ON u.id = c.user_id WHERE c.id = ?");
        $fetch->bind_param('i', $id);
        $fetch->execute();
        $row = $fetch->get_result()->fetch_assoc();
        $fetch->close();
        $row['id'] = (int)$row['id'];
        $row['days'] = $row['days_json'] ? json_decode($row['days_json'], true) : [];
        unset($row['days_json']);
        ApiResponse::created($row, 'Carpool listing created successfully');
    }

    private function updateCarpool($id) {
        $userId = $this->auth->getUserId();
        $check = $this->conn->prepare("SELECT user_id FROM tbl_carpool WHERE id = ? AND society_id = ?");
        $check->bind_param('ii', $id, $this->societyId);
        $check->execute();
        $row = $check->get_result()->fetch_assoc();
        $check->close();
        if (!$row || (int)$row['user_id'] !== $userId) ApiResponse::forbidden('You can only update your own');

        $fields = []; $params = []; $types = '';
        if (isset($this->input['type'])) {
            $type = sanitizeInput($this->input['type']);
            if (!in_array($type, ['offer','request'])) ApiResponse::error('Invalid type', 400);
            $fields[] = 'type = ?'; $params[] = $type; $types .= 's';
        }
        if (isset($this->input['from_location'])) {
            $fields[] = 'from_location = ?'; $params[] = sanitizeInput($this->input['from_location']); $types .= 's';
        }
        if (isset($this->input['to_location'])) {
            $fields[] = 'to_location = ?'; $params[] = sanitizeInput($this->input['to_location']); $types .= 's';
        }
        if (isset($this->input['departure_time'])) {
            $fields[] = 'departure_time = ?'; $params[] = sanitizeInput($this->input['departure_time']); $types .= 's';
        }
        if (isset($this->input['days'])) {
            $fields[] = 'days_json = ?'; $params[] = json_encode($this->input['days']); $types .= 's';
        }
        if (isset($this->input['seats_available'])) {
            $fields[] = 'seats_available = ?'; $params[] = (int)$this->input['seats_available']; $types .= 'i';
        }
        if (isset($this->input['vehicle_type'])) {
            $fields[] = 'vehicle_type = ?'; $params[] = sanitizeInput($this->input['vehicle_type']); $types .= 's';
        }
        if (isset($this->input['notes'])) {
            $fields[] = 'notes = ?'; $params[] = sanitizeInput($this->input['notes']); $types .= 's';
        }
        if (empty($fields)) ApiResponse::error('No fields to update', 400);

        $sql = "UPDATE tbl_carpool SET " . implode(', ', $fields) . " WHERE id = ?";
        $params[] = $id; $types .= 'i';
        $stmt = $this->conn->prepare($sql);
        $stmt->bind_param($types, ...$params);
        if (!$stmt->execute()) ApiResponse::error('Failed to update carpool', 500);
        $stmt->close();

        // Fetch updated
        $fetch = $this->conn->prepare("SELECT c.*, u.name as user_name, u.avatar as user_avatar
            FROM tbl_carpool c LEFT JOIN tbl_user u ON u.id = c.user_id WHERE c.id = ?");
        $fetch->bind_param('i', $id);
        $fetch->execute();
        $row = $fetch->get_result()->fetch_assoc();
        $fetch->close();
        $row['id'] = (int)$row['id'];
        $row['days'] = $row['days_json'] ? json_decode($row['days_json'], true) : [];
        unset($row['days_json']);
        ApiResponse::success($row, 'Carpool updated successfully');
    }

    private function deleteCarpool($id) {
        $userId = $this->auth->getUserId();
        $check = $this->conn->prepare("SELECT user_id FROM tbl_carpool WHERE id = ? AND society_id = ?");
        $check->bind_param('ii', $id, $this->societyId);
        $check->execute();
        $row = $check->get_result()->fetch_assoc();
        $check->close();
        if (!$row || (int)$row['user_id'] !== $userId) ApiResponse::forbidden('You can only delete your own');

        $stmt = $this->conn->prepare("DELETE FROM tbl_carpool WHERE id = ?");
        $stmt->bind_param('i', $id);
        if (!$stmt->execute()) ApiResponse::error('Failed to delete carpool', 500);
        $stmt->close();
        ApiResponse::success(null, 'Carpool deleted successfully');
    }
}