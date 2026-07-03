# XRDA3 Smart Society Platform — Implementation Plan

> **For Claude:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Build an MVP society management platform with smart access (QR/PIN) as the USP, using Flutter mobile app + PHP REST API + MySQL backend + PHP admin panels.

**Architecture:** Monorepo with 3 sub-projects (Flutter app, PHP API backend, PHP admin panels). Single router API pattern mirroring portermain. Multi-tenant design with `society_id` isolation. Role-based access (Resident, Tenant, Guard, Society Admin, Super Admin).

**Tech Stack:** Flutter/Dart + GetX, PHP 8+ (procedural), MySQL 8.0, Firebase Auth (Phone OTP), Firebase Cloud Messaging, Bootstrap 5 (admin panels)

**Reference Project:** `F:\projects\portermain` — follow same patterns for API router, auth middleware, response formatting, Flutter app structure, GetX controllers.

---

## Phase 1: Foundation (Database + Backend Core + Flutter Shell)

### Task 1: Database Schema Setup

**Files:**
- Create: `db/schema.sql`

**Step 1: Write the complete MySQL schema**

```sql
-- XRDA3 Smart Society Platform Database Schema
-- Version: 1.0 (MVP)

CREATE DATABASE IF NOT EXISTS xrda3_society;
USE xrda3_society;

-- =============================================
-- FOUNDATION TABLES
-- =============================================

CREATE TABLE tbl_society (
    id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(200) NOT NULL,
    address TEXT,
    city VARCHAR(100),
    state VARCHAR(100),
    pincode VARCHAR(10),
    logo VARCHAR(500),
    invite_code VARCHAR(20) UNIQUE,
    subscription_plan VARCHAR(50) DEFAULT 'free',
    status ENUM('active','inactive','suspended') DEFAULT 'active',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE tbl_tower (
    id INT AUTO_INCREMENT PRIMARY KEY,
    society_id INT NOT NULL,
    name VARCHAR(100) NOT NULL,
    total_floors INT DEFAULT 0,
    total_flats INT DEFAULT 0,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (society_id) REFERENCES tbl_society(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE tbl_flat (
    id INT AUTO_INCREMENT PRIMARY KEY,
    tower_id INT NOT NULL,
    flat_number VARCHAR(20) NOT NULL,
    floor INT DEFAULT 0,
    type VARCHAR(50),
    area_sqft DECIMAL(10,2),
    status ENUM('occupied','vacant','locked') DEFAULT 'vacant',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (tower_id) REFERENCES tbl_tower(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- =============================================
-- USER TABLES
-- =============================================

CREATE TABLE tbl_user (
    id INT AUTO_INCREMENT PRIMARY KEY,
    phone VARCHAR(15) NOT NULL UNIQUE,
    name VARCHAR(200),
    email VARCHAR(200),
    avatar VARCHAR(500),
    firebase_uid VARCHAR(200),
    auth_token VARCHAR(500),
    token_expires_at TIMESTAMP NULL,
    fcm_token VARCHAR(500),
    status ENUM('active','inactive','blocked') DEFAULT 'active',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE tbl_resident (
    id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    society_id INT NOT NULL,
    flat_id INT NOT NULL,
    resident_type ENUM('owner','tenant') DEFAULT 'owner',
    is_primary TINYINT(1) DEFAULT 0,
    move_in_date DATE,
    move_out_date DATE,
    status ENUM('pending','approved','rejected','moved_out') DEFAULT 'pending',
    approved_by INT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES tbl_user(id) ON DELETE CASCADE,
    FOREIGN KEY (society_id) REFERENCES tbl_society(id) ON DELETE CASCADE,
    FOREIGN KEY (flat_id) REFERENCES tbl_flat(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE tbl_family_member (
    id INT AUTO_INCREMENT PRIMARY KEY,
    resident_id INT NOT NULL,
    name VARCHAR(200) NOT NULL,
    relation VARCHAR(50),
    phone VARCHAR(15),
    age INT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (resident_id) REFERENCES tbl_resident(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE tbl_vehicle (
    id INT AUTO_INCREMENT PRIMARY KEY,
    resident_id INT NOT NULL,
    vehicle_type ENUM('car','bike','scooter','bicycle','other') DEFAULT 'car',
    vehicle_number VARCHAR(20) NOT NULL,
    model VARCHAR(100),
    color VARCHAR(50),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (resident_id) REFERENCES tbl_resident(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- =============================================
-- MAINTENANCE & BILLING
-- =============================================

CREATE TABLE tbl_maintenance_head (
    id INT AUTO_INCREMENT PRIMARY KEY,
    society_id INT NOT NULL,
    name VARCHAR(200) NOT NULL,
    amount DECIMAL(10,2) NOT NULL,
    frequency ENUM('monthly','quarterly','yearly','one_time') DEFAULT 'monthly',
    is_active TINYINT(1) DEFAULT 1,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (society_id) REFERENCES tbl_society(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE tbl_maintenance_bill (
    id INT AUTO_INCREMENT PRIMARY KEY,
    society_id INT NOT NULL,
    flat_id INT NOT NULL,
    month INT NOT NULL,
    year INT NOT NULL,
    total_amount DECIMAL(10,2) NOT NULL,
    due_date DATE NOT NULL,
    penalty_amount DECIMAL(10,2) DEFAULT 0,
    status ENUM('pending','paid','overdue','partially_paid') DEFAULT 'pending',
    generated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (society_id) REFERENCES tbl_society(id) ON DELETE CASCADE,
    FOREIGN KEY (flat_id) REFERENCES tbl_flat(id) ON DELETE CASCADE,
    UNIQUE KEY unique_bill (flat_id, month, year)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE tbl_bill_item (
    id INT AUTO_INCREMENT PRIMARY KEY,
    bill_id INT NOT NULL,
    head_id INT,
    amount DECIMAL(10,2) NOT NULL,
    description VARCHAR(200),
    FOREIGN KEY (bill_id) REFERENCES tbl_maintenance_bill(id) ON DELETE CASCADE,
    FOREIGN KEY (head_id) REFERENCES tbl_maintenance_head(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE tbl_payment (
    id INT AUTO_INCREMENT PRIMARY KEY,
    bill_id INT NOT NULL,
    resident_id INT NOT NULL,
    amount DECIMAL(10,2) NOT NULL,
    payment_mode ENUM('cash','upi','bank_transfer','cheque','online') DEFAULT 'cash',
    transaction_id VARCHAR(200),
    payment_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    receipt_number VARCHAR(50),
    recorded_by INT,
    notes TEXT,
    FOREIGN KEY (bill_id) REFERENCES tbl_maintenance_bill(id) ON DELETE CASCADE,
    FOREIGN KEY (resident_id) REFERENCES tbl_resident(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- =============================================
-- COMMUNICATION
-- =============================================

CREATE TABLE tbl_notice (
    id INT AUTO_INCREMENT PRIMARY KEY,
    society_id INT NOT NULL,
    tower_id INT,
    title VARCHAR(300) NOT NULL,
    content TEXT NOT NULL,
    type ENUM('general','emergency','event','maintenance') DEFAULT 'general',
    attachment VARCHAR(500),
    posted_by INT NOT NULL,
    is_active TINYINT(1) DEFAULT 1,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    expires_at TIMESTAMP NULL,
    FOREIGN KEY (society_id) REFERENCES tbl_society(id) ON DELETE CASCADE,
    FOREIGN KEY (tower_id) REFERENCES tbl_tower(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE tbl_poll (
    id INT AUTO_INCREMENT PRIMARY KEY,
    society_id INT NOT NULL,
    question VARCHAR(500) NOT NULL,
    options_json JSON NOT NULL,
    end_date TIMESTAMP NOT NULL,
    is_active TINYINT(1) DEFAULT 1,
    created_by INT NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (society_id) REFERENCES tbl_society(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE tbl_poll_vote (
    id INT AUTO_INCREMENT PRIMARY KEY,
    poll_id INT NOT NULL,
    user_id INT NOT NULL,
    option_index INT NOT NULL,
    voted_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (poll_id) REFERENCES tbl_poll(id) ON DELETE CASCADE,
    FOREIGN KEY (user_id) REFERENCES tbl_user(id) ON DELETE CASCADE,
    UNIQUE KEY unique_vote (poll_id, user_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- =============================================
-- COMPLAINTS
-- =============================================

CREATE TABLE tbl_complaint_category (
    id INT AUTO_INCREMENT PRIMARY KEY,
    society_id INT NOT NULL,
    name VARCHAR(200) NOT NULL,
    default_sla_hours INT DEFAULT 48,
    is_active TINYINT(1) DEFAULT 1,
    FOREIGN KEY (society_id) REFERENCES tbl_society(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE tbl_complaint (
    id INT AUTO_INCREMENT PRIMARY KEY,
    society_id INT NOT NULL,
    flat_id INT NOT NULL,
    raised_by INT NOT NULL,
    category_id INT,
    title VARCHAR(300) NOT NULL,
    description TEXT,
    images_json JSON,
    assigned_to INT,
    priority ENUM('low','medium','high','urgent') DEFAULT 'medium',
    status ENUM('open','in_progress','resolved','closed','reopened') DEFAULT 'open',
    resolution_note TEXT,
    sla_hours INT DEFAULT 48,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    resolved_at TIMESTAMP NULL,
    closed_at TIMESTAMP NULL,
    FOREIGN KEY (society_id) REFERENCES tbl_society(id) ON DELETE CASCADE,
    FOREIGN KEY (flat_id) REFERENCES tbl_flat(id) ON DELETE CASCADE,
    FOREIGN KEY (raised_by) REFERENCES tbl_user(id) ON DELETE CASCADE,
    FOREIGN KEY (category_id) REFERENCES tbl_complaint_category(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- =============================================
-- FACILITY BOOKING
-- =============================================

CREATE TABLE tbl_facility (
    id INT AUTO_INCREMENT PRIMARY KEY,
    society_id INT NOT NULL,
    name VARCHAR(200) NOT NULL,
    description TEXT,
    capacity INT,
    image VARCHAR(500),
    booking_rules_json JSON,
    is_active TINYINT(1) DEFAULT 1,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (society_id) REFERENCES tbl_society(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE tbl_facility_booking (
    id INT AUTO_INCREMENT PRIMARY KEY,
    facility_id INT NOT NULL,
    resident_id INT NOT NULL,
    booking_date DATE NOT NULL,
    start_time TIME NOT NULL,
    end_time TIME NOT NULL,
    purpose VARCHAR(300),
    status ENUM('pending','approved','rejected','cancelled','completed') DEFAULT 'pending',
    approved_by INT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (facility_id) REFERENCES tbl_facility(id) ON DELETE CASCADE,
    FOREIGN KEY (resident_id) REFERENCES tbl_resident(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- =============================================
-- SMART ACCESS (USP)
-- =============================================

CREATE TABLE tbl_access_point (
    id INT AUTO_INCREMENT PRIMARY KEY,
    society_id INT NOT NULL,
    name VARCHAR(200) NOT NULL,
    type ENUM('main_gate','tower_gate','door','parking_gate') DEFAULT 'main_gate',
    location VARCHAR(300),
    device_id VARCHAR(200),
    status ENUM('active','inactive','maintenance') DEFAULT 'active',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (society_id) REFERENCES tbl_society(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE tbl_digital_key (
    id INT AUTO_INCREMENT PRIMARY KEY,
    access_point_id INT NOT NULL,
    issued_to INT NOT NULL,
    issued_by INT NOT NULL,
    key_type ENUM('permanent','temporary','one_time','scheduled') DEFAULT 'temporary',
    qr_code VARCHAR(500) NOT NULL,
    pin_code VARCHAR(10) NOT NULL,
    valid_from TIMESTAMP NOT NULL,
    valid_until TIMESTAMP NOT NULL,
    is_active TINYINT(1) DEFAULT 1,
    used_count INT DEFAULT 0,
    max_uses INT DEFAULT 0,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (access_point_id) REFERENCES tbl_access_point(id) ON DELETE CASCADE,
    FOREIGN KEY (issued_to) REFERENCES tbl_user(id) ON DELETE CASCADE,
    FOREIGN KEY (issued_by) REFERENCES tbl_user(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE tbl_access_log (
    id INT AUTO_INCREMENT PRIMARY KEY,
    access_point_id INT NOT NULL,
    user_id INT,
    key_id INT,
    access_type ENUM('qr','pin','app','manual') DEFAULT 'qr',
    direction ENUM('entry','exit') DEFAULT 'entry',
    verified_by INT,
    notes VARCHAR(300),
    timestamp TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (access_point_id) REFERENCES tbl_access_point(id) ON DELETE CASCADE,
    FOREIGN KEY (key_id) REFERENCES tbl_digital_key(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- =============================================
-- VISITOR MANAGEMENT
-- =============================================

CREATE TABLE tbl_visitor (
    id INT AUTO_INCREMENT PRIMARY KEY,
    society_id INT NOT NULL,
    flat_id INT NOT NULL,
    name VARCHAR(200) NOT NULL,
    phone VARCHAR(15),
    purpose VARCHAR(300),
    vehicle_number VARCHAR(20),
    visitor_type ENUM('guest','delivery','staff','vendor','cab') DEFAULT 'guest',
    photo VARCHAR(500),
    pre_registered TINYINT(1) DEFAULT 0,
    qr_code VARCHAR(500),
    pin_code VARCHAR(10),
    valid_from TIMESTAMP NULL,
    valid_until TIMESTAMP NULL,
    status ENUM('expected','approved','checked_in','checked_out','rejected','expired') DEFAULT 'expected',
    approved_by INT,
    checked_in_at TIMESTAMP NULL,
    checked_out_at TIMESTAMP NULL,
    created_by INT NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (society_id) REFERENCES tbl_society(id) ON DELETE CASCADE,
    FOREIGN KEY (flat_id) REFERENCES tbl_flat(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE tbl_visitor_blacklist (
    id INT AUTO_INCREMENT PRIMARY KEY,
    society_id INT NOT NULL,
    phone VARCHAR(15),
    name VARCHAR(200),
    reason TEXT,
    blacklisted_by INT NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (society_id) REFERENCES tbl_society(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE tbl_staff_entry (
    id INT AUTO_INCREMENT PRIMARY KEY,
    society_id INT NOT NULL,
    staff_name VARCHAR(200) NOT NULL,
    staff_type ENUM('maid','driver','cook','vendor','gardener','other') DEFAULT 'maid',
    phone VARCHAR(15),
    flat_id INT,
    photo VARCHAR(500),
    check_in TIMESTAMP NULL,
    check_out TIMESTAMP NULL,
    approved_by INT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (society_id) REFERENCES tbl_society(id) ON DELETE CASCADE,
    FOREIGN KEY (flat_id) REFERENCES tbl_flat(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- =============================================
-- ADMIN & PLATFORM
-- =============================================

CREATE TABLE tbl_admin (
    id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(200) NOT NULL,
    email VARCHAR(200) NOT NULL UNIQUE,
    password_hash VARCHAR(255) NOT NULL,
    role ENUM('super_admin','society_admin','committee_member') DEFAULT 'society_admin',
    society_id INT,
    phone VARCHAR(15),
    avatar VARCHAR(500),
    permissions_json JSON,
    status ENUM('active','inactive','blocked') DEFAULT 'active',
    last_login TIMESTAMP NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (society_id) REFERENCES tbl_society(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE tbl_subscription (
    id INT AUTO_INCREMENT PRIMARY KEY,
    society_id INT NOT NULL,
    plan_name VARCHAR(100) NOT NULL,
    max_flats INT DEFAULT 50,
    features_json JSON,
    amount DECIMAL(10,2) DEFAULT 0,
    start_date DATE NOT NULL,
    end_date DATE NOT NULL,
    status ENUM('active','expired','cancelled','trial') DEFAULT 'trial',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (society_id) REFERENCES tbl_society(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE tbl_audit_log (
    id INT AUTO_INCREMENT PRIMARY KEY,
    society_id INT,
    user_id INT,
    admin_id INT,
    action VARCHAR(200) NOT NULL,
    entity_type VARCHAR(100),
    entity_id INT,
    details JSON,
    ip_address VARCHAR(50),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE tbl_notification (
    id INT AUTO_INCREMENT PRIMARY KEY,
    society_id INT NOT NULL,
    user_id INT NOT NULL,
    title VARCHAR(300) NOT NULL,
    body TEXT,
    type VARCHAR(50),
    reference_type VARCHAR(50),
    reference_id INT,
    is_read TINYINT(1) DEFAULT 0,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (society_id) REFERENCES tbl_society(id) ON DELETE CASCADE,
    FOREIGN KEY (user_id) REFERENCES tbl_user(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- =============================================
-- INDEXES
-- =============================================

CREATE INDEX idx_resident_society ON tbl_resident(society_id);
CREATE INDEX idx_resident_user ON tbl_resident(user_id);
CREATE INDEX idx_resident_flat ON tbl_resident(flat_id);
CREATE INDEX idx_flat_tower ON tbl_flat(tower_id);
CREATE INDEX idx_bill_society ON tbl_maintenance_bill(society_id);
CREATE INDEX idx_bill_flat ON tbl_maintenance_bill(flat_id);
CREATE INDEX idx_bill_status ON tbl_maintenance_bill(status);
CREATE INDEX idx_notice_society ON tbl_notice(society_id);
CREATE INDEX idx_complaint_society ON tbl_complaint(society_id);
CREATE INDEX idx_complaint_status ON tbl_complaint(status);
CREATE INDEX idx_visitor_society ON tbl_visitor(society_id);
CREATE INDEX idx_visitor_status ON tbl_visitor(status);
CREATE INDEX idx_access_log_point ON tbl_access_log(access_point_id);
CREATE INDEX idx_digital_key_user ON tbl_digital_key(issued_to);
CREATE INDEX idx_notification_user ON tbl_notification(user_id, is_read);
CREATE INDEX idx_user_phone ON tbl_user(phone);
CREATE INDEX idx_user_firebase ON tbl_user(firebase_uid);

-- =============================================
-- SEED DATA
-- =============================================

INSERT INTO tbl_admin (name, email, password_hash, role) VALUES
('XRDA3 Admin', 'admin@xrda3.com', '$2y$10$placeholder_hash_replace_me', 'super_admin');
```

**Step 2: Import schema into MySQL**

Run: `mysql -u root -p < db/schema.sql`
Expected: Database `xrda3_society` created with all tables

**Step 3: Commit**

```bash
git add db/schema.sql
git commit -m "feat: add complete database schema for XRDA3 MVP"
```

---

### Task 2: Backend API Foundation (Router + Auth + Response)

**Files:**
- Create: `backend/api/v1/router.php`
- Create: `backend/api/v1/ApiAuth.php`
- Create: `backend/api/v1/ApiResponse.php`
- Create: `backend/include/dbconfig.php`
- Create: `backend/include/security.php`
- Create: `backend/include/helpers.php`
- Create: `backend/.htaccess`

**Reference:** Study `F:\projects\portermain\backend\api\v1\router.php` and `F:\projects\portermain\backend\api\v1\ApiAuth.php` for patterns.

**Step 1: Create database config**

```php
<?php
// backend/include/dbconfig.php

$db_host = 'localhost';
$db_user = 'root';
$db_pass = '';
$db_name = 'xrda3_society';

$conn = new mysqli($db_host, $db_user, $db_pass, $db_name);
if ($conn->connect_error) {
    http_response_code(500);
    echo json_encode(['success' => false, 'message' => 'Database connection failed']);
    exit;
}
$conn->set_charset('utf8mb4');
```

**Step 2: Create API response helper**

```php
<?php
// backend/api/v1/ApiResponse.php

class ApiResponse {
    public static function success($data = null, $message = 'Success', $code = 200) {
        http_response_code($code);
        echo json_encode([
            'success' => true,
            'message' => $message,
            'data' => $data,
            'timestamp' => date('c')
        ]);
        exit;
    }

    public static function error($message = 'Error', $code = 400, $errors = null) {
        http_response_code($code);
        $response = [
            'success' => false,
            'message' => $message,
            'timestamp' => date('c')
        ];
        if ($errors) $response['errors'] = $errors;
        echo json_encode($response);
        exit;
    }

    public static function paginated($data, $total, $page, $per_page, $message = 'Success') {
        http_response_code(200);
        echo json_encode([
            'success' => true,
            'message' => $message,
            'data' => $data,
            'pagination' => [
                'total' => (int)$total,
                'page' => (int)$page,
                'per_page' => (int)$per_page,
                'pages' => ceil($total / $per_page)
            ],
            'timestamp' => date('c')
        ]);
        exit;
    }
}
```

**Step 3: Create auth middleware**

```php
<?php
// backend/api/v1/ApiAuth.php

class ApiAuth {
    private $conn;
    private $user = null;
    private $resident = null;

    public function __construct($conn) {
        $this->conn = $conn;
    }

    public function authenticate() {
        $token = $this->getBearerToken();
        if (!$token) {
            ApiResponse::error('Authorization token required', 401);
        }

        $stmt = $this->conn->prepare(
            "SELECT u.*, r.id as resident_id, r.society_id, r.flat_id, r.resident_type, r.is_primary
             FROM tbl_user u
             LEFT JOIN tbl_resident r ON r.user_id = u.id AND r.status = 'approved'
             WHERE u.auth_token = ? AND u.status = 'active'"
        );
        $stmt->bind_param('s', $token);
        $stmt->execute();
        $result = $stmt->get_result();

        if ($result->num_rows === 0) {
            ApiResponse::error('Invalid or expired token', 401);
        }

        $this->user = $result->fetch_assoc();
        return $this->user;
    }

    public function authenticateOptional() {
        $token = $this->getBearerToken();
        if (!$token) return null;

        $stmt = $this->conn->prepare(
            "SELECT u.*, r.id as resident_id, r.society_id, r.flat_id, r.resident_type
             FROM tbl_user u
             LEFT JOIN tbl_resident r ON r.user_id = u.id AND r.status = 'approved'
             WHERE u.auth_token = ? AND u.status = 'active'"
        );
        $stmt->bind_param('s', $token);
        $stmt->execute();
        $result = $stmt->get_result();

        if ($result->num_rows > 0) {
            $this->user = $result->fetch_assoc();
        }
        return $this->user;
    }

    public function getUser() {
        return $this->user;
    }

    public function requireSociety() {
        if (!$this->user || !$this->user['society_id']) {
            ApiResponse::error('You must be part of a society', 403);
        }
        return $this->user['society_id'];
    }

    public function requireRole($roles) {
        if (!is_array($roles)) $roles = [$roles];
        // Role check is based on context (resident_type, is_primary, etc.)
        // Guard role is determined by a separate guard flag or assignment
        return true;
    }

    private function getBearerToken() {
        $headers = [];
        if (function_exists('getallheaders')) {
            $headers = getallheaders();
        }
        $authHeader = $headers['Authorization'] ?? $headers['authorization'] ?? $_SERVER['HTTP_AUTHORIZATION'] ?? '';
        if (preg_match('/Bearer\s+(.+)/i', $authHeader, $matches)) {
            return $matches[1];
        }
        return null;
    }
}
```

**Step 4: Create the main router**

```php
<?php
// backend/api/v1/router.php

header('Content-Type: application/json');
header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Methods: GET, POST, PUT, DELETE, OPTIONS');
header('Access-Control-Allow-Headers: Content-Type, Authorization');

if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') {
    http_response_code(200);
    exit;
}

require_once __DIR__ . '/../../include/dbconfig.php';
require_once __DIR__ . '/ApiResponse.php';
require_once __DIR__ . '/ApiAuth.php';

// Parse URI
$requestUri = $_SERVER['REQUEST_URI'];
$basePath = '/api/v1/';
$path = parse_url($requestUri, PHP_URL_PATH);
$path = substr($path, strpos($path, $basePath) + strlen($basePath));
$path = rtrim($path, '/');
$segments = explode('/', $path);
$method = $_SERVER['REQUEST_METHOD'];

// Get request body
$input = json_decode(file_get_contents('php://input'), true) ?? [];
$input = array_merge($input, $_GET);

$auth = new ApiAuth($conn);

// Route mapping
$module = $segments[0] ?? '';
$action = $segments[1] ?? '';
$id = $segments[2] ?? '';
$subAction = $segments[3] ?? '';

// If segment[1] is numeric, it's an ID
if (is_numeric($action)) {
    $id = $action;
    $action = $segments[2] ?? '';
    $subAction = $segments[3] ?? '';
}

try {
    switch ($module) {
        case 'auth':
            require_once __DIR__ . '/handlers/auth/AuthHandler.php';
            $handler = new AuthHandler($conn, $auth, $input);
            $handler->handle($method, $action, $id);
            break;

        case 'society':
            require_once __DIR__ . '/handlers/society/SocietyHandler.php';
            $handler = new SocietyHandler($conn, $auth, $input);
            $handler->handle($method, $action, $id, $subAction);
            break;

        case 'resident':
            require_once __DIR__ . '/handlers/resident/ResidentHandler.php';
            $handler = new ResidentHandler($conn, $auth, $input);
            $handler->handle($method, $action, $id);
            break;

        case 'maintenance':
            require_once __DIR__ . '/handlers/maintenance/MaintenanceHandler.php';
            $handler = new MaintenanceHandler($conn, $auth, $input);
            $handler->handle($method, $action, $id);
            break;

        case 'notices':
            require_once __DIR__ . '/handlers/communication/NoticeHandler.php';
            $handler = new NoticeHandler($conn, $auth, $input);
            $handler->handle($method, $action, $id);
            break;

        case 'polls':
            require_once __DIR__ . '/handlers/communication/PollHandler.php';
            $handler = new PollHandler($conn, $auth, $input);
            $handler->handle($method, $action, $id);
            break;

        case 'complaints':
            require_once __DIR__ . '/handlers/complaint/ComplaintHandler.php';
            $handler = new ComplaintHandler($conn, $auth, $input);
            $handler->handle($method, $action, $id);
            break;

        case 'facilities':
            require_once __DIR__ . '/handlers/facility/FacilityHandler.php';
            $handler = new FacilityHandler($conn, $auth, $input);
            $handler->handle($method, $action, $id);
            break;

        case 'access':
            require_once __DIR__ . '/handlers/access/AccessHandler.php';
            $handler = new AccessHandler($conn, $auth, $input);
            $handler->handle($method, $action, $id);
            break;

        case 'visitors':
            require_once __DIR__ . '/handlers/visitor/VisitorHandler.php';
            $handler = new VisitorHandler($conn, $auth, $input);
            $handler->handle($method, $action, $id);
            break;

        default:
            ApiResponse::error('Endpoint not found', 404);
    }
} catch (Exception $e) {
    ApiResponse::error('Internal server error: ' . $e->getMessage(), 500);
}
```

**Step 5: Create .htaccess for URL rewriting**

```apache
# backend/.htaccess
RewriteEngine On

# Route all API requests to router
RewriteCond %{REQUEST_FILENAME} !-f
RewriteCond %{REQUEST_FILENAME} !-d
RewriteRule ^api/v1/(.*)$ api/v1/router.php [QSA,L]

# Block access to sensitive files
<FilesMatch "^(dbconfig|security|helpers)\.php$">
    Deny from all
</FilesMatch>

# Block access to include directory
RewriteRule ^include/ - [F,L]
```

**Step 6: Create security helpers**

```php
<?php
// backend/include/security.php

function generateToken($length = 64) {
    return bin2hex(random_bytes($length / 2));
}

function generatePinCode($length = 6) {
    return str_pad(random_int(0, pow(10, $length) - 1), $length, '0', STR_PAD_LEFT);
}

function generateQRCode() {
    return 'XRDA3-' . strtoupper(bin2hex(random_bytes(8)));
}

function generateInviteCode() {
    $chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    $code = '';
    for ($i = 0; $i < 8; $i++) {
        $code .= $chars[random_int(0, strlen($chars) - 1)];
    }
    return $code;
}

function hashPassword($password) {
    return password_hash($password, PASSWORD_BCRYPT, ['cost' => 12]);
}

function verifyPassword($password, $hash) {
    return password_verify($password, $hash);
}

function sanitizeInput($input) {
    if (is_array($input)) {
        return array_map('sanitizeInput', $input);
    }
    return htmlspecialchars(strip_tags(trim($input)), ENT_QUOTES, 'UTF-8');
}
```

**Step 7: Create general helpers**

```php
<?php
// backend/include/helpers.php

function getPage($input) {
    return max(1, intval($input['page'] ?? 1));
}

function getPerPage($input, $default = 20, $max = 100) {
    return min($max, max(1, intval($input['per_page'] ?? $default)));
}

function uploadFile($file, $directory, $allowedTypes = ['jpg', 'jpeg', 'png', 'pdf']) {
    $uploadDir = __DIR__ . '/../uploads/' . $directory . '/';
    if (!is_dir($uploadDir)) {
        mkdir($uploadDir, 0755, true);
    }

    $extension = strtolower(pathinfo($file['name'], PATHINFO_EXTENSION));
    if (!in_array($extension, $allowedTypes)) {
        return ['error' => 'Invalid file type'];
    }

    if ($file['size'] > 5 * 1024 * 1024) { // 5MB limit
        return ['error' => 'File too large (max 5MB)'];
    }

    $filename = uniqid() . '_' . time() . '.' . $extension;
    $filepath = $uploadDir . $filename;

    if (move_uploaded_file($file['tmp_name'], $filepath)) {
        return ['path' => 'uploads/' . $directory . '/' . $filename];
    }

    return ['error' => 'Upload failed'];
}

function sendFCMNotification($fcm_token, $title, $body, $data = []) {
    // Firebase Cloud Messaging - implement when FCM is configured
    // This is a placeholder for the notification service
    return true;
}
```

**Step 8: Commit**

```bash
git add backend/
git commit -m "feat: add backend API foundation - router, auth, response helpers"
```

---

### Task 3: Auth Handler (OTP Login Flow)

**Files:**
- Create: `backend/api/v1/handlers/auth/AuthHandler.php`

**Step 1: Create auth handler with OTP verification flow**

```php
<?php
// backend/api/v1/handlers/auth/AuthHandler.php

require_once __DIR__ . '/../../../../include/security.php';
require_once __DIR__ . '/../../../../include/helpers.php';

class AuthHandler {
    private $conn;
    private $auth;
    private $input;

    public function __construct($conn, $auth, $input) {
        $this->conn = $conn;
        $this->auth = $auth;
        $this->input = $input;
    }

    public function handle($method, $action, $id) {
        switch ($action) {
            case 'send-otp':
                if ($method !== 'POST') ApiResponse::error('Method not allowed', 405);
                $this->sendOtp();
                break;
            case 'verify-otp':
                if ($method !== 'POST') ApiResponse::error('Method not allowed', 405);
                $this->verifyOtp();
                break;
            case 'profile':
                $user = $this->auth->authenticate();
                if ($method === 'GET') $this->getProfile();
                elseif ($method === 'PUT') $this->updateProfile();
                else ApiResponse::error('Method not allowed', 405);
                break;
            case 'societies':
                $this->auth->authenticate();
                if ($method === 'GET') $this->getUserSocieties();
                else ApiResponse::error('Method not allowed', 405);
                break;
            default:
                ApiResponse::error('Invalid auth action', 404);
        }
    }

    private function sendOtp() {
        $phone = sanitizeInput($this->input['phone'] ?? '');
        if (empty($phone) || strlen($phone) < 10) {
            ApiResponse::error('Valid phone number required');
        }

        // Check if user exists, create if not
        $stmt = $this->conn->prepare("SELECT id FROM tbl_user WHERE phone = ?");
        $stmt->bind_param('s', $phone);
        $stmt->execute();
        $result = $stmt->get_result();

        if ($result->num_rows === 0) {
            $stmt = $this->conn->prepare("INSERT INTO tbl_user (phone) VALUES (?)");
            $stmt->bind_param('s', $phone);
            $stmt->execute();
        }

        // OTP is handled by Firebase on the client side
        // This endpoint just ensures the user record exists
        ApiResponse::success(null, 'OTP will be sent via Firebase');
    }

    private function verifyOtp() {
        $phone = sanitizeInput($this->input['phone'] ?? '');
        $firebase_uid = sanitizeInput($this->input['firebase_uid'] ?? '');
        $fcm_token = sanitizeInput($this->input['fcm_token'] ?? '');

        if (empty($phone) || empty($firebase_uid)) {
            ApiResponse::error('Phone and firebase_uid required');
        }

        // Generate auth token
        $token = generateToken();
        $expiresAt = date('Y-m-d H:i:s', strtotime('+30 days'));

        $stmt = $this->conn->prepare(
            "UPDATE tbl_user SET firebase_uid = ?, auth_token = ?, token_expires_at = ?, fcm_token = ? WHERE phone = ?"
        );
        $stmt->bind_param('sssss', $firebase_uid, $token, $expiresAt, $fcm_token, $phone);
        $stmt->execute();

        if ($stmt->affected_rows === 0) {
            // New user - insert
            $stmt = $this->conn->prepare(
                "INSERT INTO tbl_user (phone, firebase_uid, auth_token, token_expires_at, fcm_token) VALUES (?, ?, ?, ?, ?)"
            );
            $stmt->bind_param('sssss', $phone, $firebase_uid, $token, $expiresAt, $fcm_token);
            $stmt->execute();
        }

        // Fetch user with resident info
        $stmt = $this->conn->prepare(
            "SELECT u.id, u.phone, u.name, u.email, u.avatar, u.auth_token,
                    r.id as resident_id, r.society_id, r.flat_id, r.resident_type, r.is_primary
             FROM tbl_user u
             LEFT JOIN tbl_resident r ON r.user_id = u.id AND r.status = 'approved'
             WHERE u.phone = ?"
        );
        $stmt->bind_param('s', $phone);
        $stmt->execute();
        $user = $stmt->get_result()->fetch_assoc();

        $isNewUser = empty($user['name']);

        ApiResponse::success([
            'token' => $token,
            'user' => [
                'id' => (int)$user['id'],
                'phone' => $user['phone'],
                'name' => $user['name'],
                'email' => $user['email'],
                'avatar' => $user['avatar'],
                'is_new_user' => $isNewUser,
                'has_society' => !empty($user['society_id']),
                'society_id' => $user['society_id'] ? (int)$user['society_id'] : null,
                'resident_type' => $user['resident_type'],
            ]
        ], $isNewUser ? 'Welcome! Please complete your profile' : 'Login successful');
    }

    private function getProfile() {
        $user = $this->auth->getUser();

        // Get all societies for user
        $stmt = $this->conn->prepare(
            "SELECT r.*, s.name as society_name, t.name as tower_name, f.flat_number
             FROM tbl_resident r
             JOIN tbl_society s ON s.id = r.society_id
             JOIN tbl_flat f ON f.id = r.flat_id
             JOIN tbl_tower t ON t.id = f.tower_id
             WHERE r.user_id = ? AND r.status = 'approved'"
        );
        $stmt->bind_param('i', $user['id']);
        $stmt->execute();
        $residences = $stmt->get_result()->fetch_all(MYSQLI_ASSOC);

        // Get family members
        $families = [];
        if (!empty($user['resident_id'])) {
            $stmt = $this->conn->prepare("SELECT * FROM tbl_family_member WHERE resident_id = ?");
            $stmt->bind_param('i', $user['resident_id']);
            $stmt->execute();
            $families = $stmt->get_result()->fetch_all(MYSQLI_ASSOC);
        }

        // Get vehicles
        $vehicles = [];
        if (!empty($user['resident_id'])) {
            $stmt = $this->conn->prepare("SELECT * FROM tbl_vehicle WHERE resident_id = ?");
            $stmt->bind_param('i', $user['resident_id']);
            $stmt->execute();
            $vehicles = $stmt->get_result()->fetch_all(MYSQLI_ASSOC);
        }

        ApiResponse::success([
            'user' => [
                'id' => (int)$user['id'],
                'phone' => $user['phone'],
                'name' => $user['name'],
                'email' => $user['email'],
                'avatar' => $user['avatar'],
            ],
            'residences' => $residences,
            'family_members' => $families,
            'vehicles' => $vehicles
        ]);
    }

    private function updateProfile() {
        $user = $this->auth->getUser();
        $name = sanitizeInput($this->input['name'] ?? '');
        $email = sanitizeInput($this->input['email'] ?? '');

        if (empty($name)) {
            ApiResponse::error('Name is required');
        }

        $stmt = $this->conn->prepare("UPDATE tbl_user SET name = ?, email = ? WHERE id = ?");
        $stmt->bind_param('ssi', $name, $email, $user['id']);
        $stmt->execute();

        ApiResponse::success(null, 'Profile updated successfully');
    }

    private function getUserSocieties() {
        $user = $this->auth->getUser();

        $stmt = $this->conn->prepare(
            "SELECT r.id as resident_id, r.resident_type, r.is_primary, r.status,
                    s.id as society_id, s.name as society_name, s.address, s.city, s.logo,
                    t.name as tower_name, f.flat_number
             FROM tbl_resident r
             JOIN tbl_society s ON s.id = r.society_id
             JOIN tbl_flat f ON f.id = r.flat_id
             JOIN tbl_tower t ON t.id = f.tower_id
             WHERE r.user_id = ? AND r.status IN ('approved', 'pending')
             ORDER BY r.created_at DESC"
        );
        $stmt->bind_param('i', $user['id']);
        $stmt->execute();
        $societies = $stmt->get_result()->fetch_all(MYSQLI_ASSOC);

        ApiResponse::success($societies);
    }
}
```

**Step 2: Commit**

```bash
git add backend/api/v1/handlers/auth/
git commit -m "feat: add auth handler - OTP login, profile, society listing"
```

---

### Task 4: Society & Resident Handlers

**Files:**
- Create: `backend/api/v1/handlers/society/SocietyHandler.php`
- Create: `backend/api/v1/handlers/resident/ResidentHandler.php`

**Step 1: Create society handler**

Society handler should support:
- `GET /society/{id}` — Get society details
- `GET /society/{id}/directory` — Resident directory
- `GET /society/{id}/towers` — Towers and flats
- `POST /society/join` — Join society via invite code

Reference `portermain/backend/api/v1/handlers/franchise/` for the handler pattern.

**Step 2: Create resident handler**

Resident handler should support:
- `GET /resident/family` — List family members
- `POST /resident/family` — Add family member
- `DELETE /resident/family/{id}` — Remove family member
- `GET /resident/vehicles` — List vehicles
- `POST /resident/vehicles` — Add vehicle
- `DELETE /resident/vehicles/{id}` — Remove vehicle

**Step 3: Commit**

```bash
git add backend/api/v1/handlers/society/ backend/api/v1/handlers/resident/
git commit -m "feat: add society and resident handlers"
```

---

### Task 5: Maintenance & Billing Handler

**Files:**
- Create: `backend/api/v1/handlers/maintenance/MaintenanceHandler.php`

**Step 1: Create maintenance handler**

Endpoints:
- `GET /maintenance/bills` — List bills for resident (filtered by flat) or all (admin)
- `GET /maintenance/bills/{id}` — Bill detail with line items
- `POST /maintenance/bills` — Generate bills for a month (admin only)
- `POST /maintenance/pay/{id}` — Record payment (manual — no gateway yet)
- `GET /maintenance/receipts` — Payment history
- `GET /maintenance/heads` — List maintenance heads (admin)
- `POST /maintenance/heads` — Create maintenance head (admin)

Key logic: Bill generation iterates all occupied flats, creates a `tbl_maintenance_bill` per flat with `tbl_bill_item` rows from active `tbl_maintenance_head` entries.

**Step 2: Commit**

```bash
git add backend/api/v1/handlers/maintenance/
git commit -m "feat: add maintenance billing handler"
```

---

### Task 6: Communication Handlers (Notices + Polls)

**Files:**
- Create: `backend/api/v1/handlers/communication/NoticeHandler.php`
- Create: `backend/api/v1/handlers/communication/PollHandler.php`

**Step 1: Create notice handler**

- `GET /notices` — List notices for society (with tower filter)
- `POST /notices` — Create notice (admin/committee)
- `GET /notices/{id}` — Notice detail
- `DELETE /notices/{id}` — Delete notice (admin)

**Step 2: Create poll handler**

- `GET /polls` — Active polls
- `POST /polls` — Create poll (admin)
- `POST /polls/{id}/vote` — Cast vote (one per user enforced by unique key)
- `GET /polls/{id}/results` — Poll results

**Step 3: Commit**

```bash
git add backend/api/v1/handlers/communication/
git commit -m "feat: add notice and poll handlers"
```

---

### Task 7: Complaint Handler

**Files:**
- Create: `backend/api/v1/handlers/complaint/ComplaintHandler.php`

**Step 1: Create complaint handler**

- `GET /complaints` — List complaints (resident sees own, admin sees all)
- `POST /complaints` — Raise complaint (with image upload via multipart)
- `GET /complaints/{id}` — Complaint detail
- `PUT /complaints/{id}/assign` — Assign to staff (admin)
- `PUT /complaints/{id}/resolve` — Mark resolved with note
- `PUT /complaints/{id}/close` — Close complaint
- `GET /complaints/categories` — List categories
- `POST /complaints/categories` — Create category (admin)

**Step 2: Commit**

```bash
git add backend/api/v1/handlers/complaint/
git commit -m "feat: add complaint handler with image upload"
```

---

### Task 8: Facility Booking Handler

**Files:**
- Create: `backend/api/v1/handlers/facility/FacilityHandler.php`

**Step 1: Create facility handler**

- `GET /facilities` — List facilities in society
- `GET /facilities/{id}/slots` — Available slots for a date
- `POST /facilities/book` — Book a facility
- `GET /facilities/bookings` — My bookings (resident) / All (admin)
- `PUT /facilities/bookings/{id}` — Approve/reject (admin)
- `PUT /facilities/bookings/{id}/cancel` — Cancel booking

Key logic: Slot availability checks for overlapping bookings on the same date/time.

**Step 2: Commit**

```bash
git add backend/api/v1/handlers/facility/
git commit -m "feat: add facility booking handler"
```

---

### Task 9: Smart Access Handler (USP)

**Files:**
- Create: `backend/api/v1/handlers/access/AccessHandler.php`

**Step 1: Create access handler**

- `GET /access/my-keys` — Active digital keys for current user
- `POST /access/generate-key` — Generate temp key (QR + PIN) for a guest/access point
- `POST /access/verify` — Verify a QR code or PIN at access point (guard/system)
- `GET /access/logs` — Access history for society
- `GET /access/points` — List access points in society
- `POST /access/points` — Create access point (admin)

Key logic for `generate-key`:
1. Generate unique QR code string via `generateQRCode()` from security.php
2. Generate 6-digit PIN via `generatePinCode()`
3. Set validity window (e.g., valid_from = now, valid_until = +24 hours for temporary)
4. Store in `tbl_digital_key`
5. Return QR string and PIN to share with guest

Key logic for `verify`:
1. Accept QR code or PIN
2. Look up `tbl_digital_key` matching the code
3. Check: is_active, valid_from <= now <= valid_until, used_count < max_uses (if max_uses > 0)
4. If valid: increment used_count, log to `tbl_access_log`, return success
5. If one_time key: deactivate after use

**Step 2: Commit**

```bash
git add backend/api/v1/handlers/access/
git commit -m "feat: add smart access handler - QR/PIN generation and verification"
```

---

### Task 10: Visitor Management Handler

**Files:**
- Create: `backend/api/v1/handlers/visitor/VisitorHandler.php`

**Step 1: Create visitor handler**

- `POST /visitors/pre-register` — Pre-register visitor (resident)
- `GET /visitors` — List visitors (expected/active for resident, all for guard)
- `PUT /visitors/{id}/approve` — Approve visitor entry (resident)
- `PUT /visitors/{id}/reject` — Reject visitor (resident)
- `PUT /visitors/{id}/checkin` — Check in visitor (guard)
- `PUT /visitors/{id}/checkout` — Check out visitor (guard)
- `POST /visitors/walk-in` — Register walk-in visitor (guard)
- `POST /visitors/blacklist` — Blacklist a visitor
- `GET /visitors/blacklist` — Blacklisted visitors
- `GET /visitors/logs` — Visitor history
- `GET /visitors/staff-entries` — Staff entry logs

Key logic for pre-registration:
1. Create visitor record with status='expected'
2. Generate QR code + PIN for gate entry
3. Set validity window (valid_from, valid_until)
4. Send notification to guard (FCM placeholder)
5. Return QR + PIN for resident to share with visitor

Walk-in flow (guard):
1. Guard registers visitor → status='expected'
2. Notification sent to resident for approval
3. Resident approves → status='approved', QR/PIN generated
4. Guard checks in → status='checked_in'

**Step 2: Commit**

```bash
git add backend/api/v1/handlers/visitor/
git commit -m "feat: add visitor management handler with QR pre-registration"
```

---

## Phase 2: Flutter Mobile App

### Task 11: Flutter Project Setup

**Files:**
- Create: `app/` (Flutter project via `flutter create`)
- Modify: `app/pubspec.yaml` — add dependencies
- Modify: `app/lib/main.dart` — configure GetX and Firebase

**Step 1: Create Flutter project**

Run: `cd F:/projects/smartlockfull && flutter create --org com.xrda3 app`

**Step 2: Add dependencies to pubspec.yaml**

```yaml
dependencies:
  flutter:
    sdk: flutter
  get: ^4.6.6
  get_storage: ^2.1.1
  http: ^1.2.0
  firebase_core: ^3.9.0
  firebase_auth: ^5.5.0
  firebase_messaging: ^15.2.5
  qr_flutter: ^4.1.0
  mobile_scanner: ^6.0.2
  image_picker: ^1.1.2
  cached_network_image: ^3.3.1
  shimmer: ^3.0.0
  shared_preferences: ^2.3.5
  intl: ^0.19.0
  url_launcher: ^6.2.5
  permission_handler: ^11.3.1
  flutter_svg: ^2.0.9
  pull_to_refresh: ^2.0.0
```

**Step 3: Create app structure**

```
app/lib/
├── api/
│   ├── api_client.dart          # HTTP client with auth headers
│   └── api_config.dart          # Base URL, endpoints
├── controllers/
│   ├── auth_controller.dart     # Login/OTP state
│   ├── home_controller.dart     # Home page data
│   ├── society_controller.dart  # Society, directory
│   ├── maintenance_controller.dart
│   ├── notice_controller.dart
│   ├── complaint_controller.dart
│   ├── facility_controller.dart
│   ├── access_controller.dart   # Smart access / digital keys
│   └── visitor_controller.dart
├── models/
│   ├── user_model.dart
│   ├── society_model.dart
│   ├── resident_model.dart
│   ├── bill_model.dart
│   ├── notice_model.dart
│   ├── complaint_model.dart
│   ├── facility_model.dart
│   ├── digital_key_model.dart
│   └── visitor_model.dart
├── screens/
│   ├── splash/
│   ├── auth/
│   ├── home/
│   ├── society/
│   ├── maintenance/
│   ├── notices/
│   ├── complaints/
│   ├── facilities/
│   ├── access/
│   ├── visitors/
│   └── profile/
├── widgets/
│   ├── custom_app_bar.dart
│   ├── custom_button.dart
│   ├── custom_text_field.dart
│   ├── loading_widget.dart
│   ├── empty_state_widget.dart
│   └── status_badge.dart
├── utils/
│   ├── colors.dart
│   ├── constants.dart
│   ├── text_styles.dart
│   └── helpers.dart
├── services/
│   ├── firebase_service.dart
│   ├── notification_service.dart
│   └── storage_service.dart
└── main.dart
```

**Step 4: Set up main.dart with GetX**

Reference: `F:\projects\portermain\customer\lib\main.dart` for GetMaterialApp pattern.

```dart
// app/lib/main.dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:firebase_core/firebase_core.dart';
import 'screens/splash/splash_screen.dart';
import 'utils/colors.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await GetStorage.init();
  await Firebase.initializeApp();
  runApp(const XRDAApp());
}

class XRDAApp extends StatelessWidget {
  const XRDAApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'XRDA3 Smart Society',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primaryColor: AppColors.primary,
        colorScheme: ColorScheme.fromSeed(seedColor: AppColors.primary),
        useMaterial3: true,
        fontFamily: 'Poppins',
      ),
      home: const SplashScreen(),
    );
  }
}
```

**Step 5: Create API client**

Reference: `F:\projects\portermain\customer\lib\Api\ApiClient.dart` for pattern.

```dart
// app/lib/api/api_config.dart
class ApiConfig {
  static const String baseUrl = 'http://10.0.2.2/smartlockfull/backend/api/v1'; // Android emulator
  // static const String baseUrl = 'http://localhost/smartlockfull/backend/api/v1'; // iOS
}

// app/lib/api/api_client.dart
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:get_storage/get_storage.dart';
import 'api_config.dart';

class ApiClient {
  static final _storage = GetStorage();

  static String? get token => _storage.read('auth_token');

  static Map<String, String> get _headers => {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
    if (token != null) 'Authorization': 'Bearer $token',
  };

  static Future<Map<String, dynamic>> get(String endpoint, {Map<String, String>? params}) async {
    var uri = Uri.parse('${ApiConfig.baseUrl}/$endpoint');
    if (params != null) uri = uri.replace(queryParameters: params);

    final response = await http.get(uri, headers: _headers);
    return _handleResponse(response);
  }

  static Future<Map<String, dynamic>> post(String endpoint, {Map<String, dynamic>? body}) async {
    final response = await http.post(
      Uri.parse('${ApiConfig.baseUrl}/$endpoint'),
      headers: _headers,
      body: body != null ? jsonEncode(body) : null,
    );
    return _handleResponse(response);
  }

  static Future<Map<String, dynamic>> put(String endpoint, {Map<String, dynamic>? body}) async {
    final response = await http.put(
      Uri.parse('${ApiConfig.baseUrl}/$endpoint'),
      headers: _headers,
      body: body != null ? jsonEncode(body) : null,
    );
    return _handleResponse(response);
  }

  static Future<Map<String, dynamic>> delete(String endpoint) async {
    final response = await http.delete(
      Uri.parse('${ApiConfig.baseUrl}/$endpoint'),
      headers: _headers,
    );
    return _handleResponse(response);
  }

  static Map<String, dynamic> _handleResponse(http.Response response) {
    final data = jsonDecode(response.body);
    if (response.statusCode == 401) {
      // Token expired - redirect to login
      _storage.remove('auth_token');
    }
    return data;
  }

  static void saveToken(String token) {
    _storage.write('auth_token', token);
  }

  static void clearToken() {
    _storage.remove('auth_token');
  }

  static bool get isLoggedIn => token != null;
}
```

**Step 6: Create utils (colors, constants)**

```dart
// app/lib/utils/colors.dart
import 'package:flutter/material.dart';

class AppColors {
  static const Color primary = Color(0xFF1A73E8);      // Blue
  static const Color primaryDark = Color(0xFF0D47A1);
  static const Color accent = Color(0xFF00C853);         // Green
  static const Color background = Color(0xFFF5F5F5);
  static const Color surface = Colors.white;
  static const Color error = Color(0xFFE53935);
  static const Color warning = Color(0xFFFFA726);
  static const Color textPrimary = Color(0xFF212121);
  static const Color textSecondary = Color(0xFF757575);
  static const Color divider = Color(0xFFE0E0E0);
  static const Color cardShadow = Color(0x1A000000);
}
```

**Step 7: Commit**

```bash
git add app/
git commit -m "feat: flutter project setup with GetX, Firebase, API client"
```

---

### Task 12: Auth Flow Screens (Splash → Login → Society Select)

**Files:**
- Create: `app/lib/controllers/auth_controller.dart`
- Create: `app/lib/screens/splash/splash_screen.dart`
- Create: `app/lib/screens/auth/login_screen.dart`
- Create: `app/lib/screens/auth/otp_screen.dart`
- Create: `app/lib/screens/auth/profile_setup_screen.dart`
- Create: `app/lib/screens/society/society_select_screen.dart`
- Create: `app/lib/screens/society/join_society_screen.dart`

**Step 1: Create AuthController**

Reference: `F:\projects\portermain\customer\lib\controller\LoginController.dart`

AuthController manages: phone input → Firebase OTP → verify → API call to `/auth/verify-otp` → store token → navigate based on profile completeness.

Flow:
1. SplashScreen: Check if token exists in GetStorage → if yes, go to Home; if no, go to Login
2. LoginScreen: Phone number input → Firebase verifyPhoneNumber
3. OTPScreen: 6-digit OTP input → Firebase signInWithCredential → call API verify-otp with firebase_uid
4. If new user (no name): ProfileSetupScreen
5. If no society: SocietySelectScreen (join existing or await admin adding)
6. If everything set: HomeScreen

**Step 2: Build each screen**

Follow portermain's login screen patterns. Use GetX `Obx` for reactive state.

**Step 3: Commit**

```bash
git add app/lib/controllers/auth_controller.dart app/lib/screens/splash/ app/lib/screens/auth/ app/lib/screens/society/
git commit -m "feat: auth flow - splash, login, OTP, profile setup, society select"
```

---

### Task 13: Home Screen (Role-Based Dashboard)

**Files:**
- Create: `app/lib/controllers/home_controller.dart`
- Create: `app/lib/screens/home/home_screen.dart`
- Create: `app/lib/screens/home/resident_home.dart`
- Create: `app/lib/screens/home/guard_home.dart`
- Create: `app/lib/widgets/` — reusable widgets

**Step 1: Create HomeController**

Fetches dashboard data: recent notices, pending visitors, unpaid bills count, recent complaints.

**Step 2: Build ResidentHome**

Layout:
- Society name + flat info at top
- Quick action buttons: Unlock Door, Approve Visitors, Pay Bills, Raise Complaint
- Recent notices card list
- Pending approvals badge
- Bottom navigation: Home, Access, Visitors, Bills, More

**Step 3: Build GuardHome**

Layout:
- Expected visitors list
- Scan QR button (prominent)
- Staff entry log
- Recent access logs
- Bottom navigation: Home, Scan, Visitors, Staff, Logs

**Step 4: Commit**

```bash
git add app/lib/controllers/home_controller.dart app/lib/screens/home/ app/lib/widgets/
git commit -m "feat: role-based home screens for resident and guard"
```

---

### Task 14: Smart Access Screens (USP)

**Files:**
- Create: `app/lib/controllers/access_controller.dart`
- Create: `app/lib/models/digital_key_model.dart`
- Create: `app/lib/screens/access/my_keys_screen.dart`
- Create: `app/lib/screens/access/generate_key_screen.dart`
- Create: `app/lib/screens/access/scan_qr_screen.dart`
- Create: `app/lib/screens/access/access_logs_screen.dart`

**Step 1: Create DigitalKeyModel**

```dart
class DigitalKeyModel {
  final int id;
  final String accessPointName;
  final String keyType;
  final String qrCode;
  final String pinCode;
  final DateTime validFrom;
  final DateTime validUntil;
  final bool isActive;
  final int usedCount;
  // ... constructor, fromJson, toJson
}
```

**Step 2: Create AccessController**

Methods: fetchMyKeys(), generateKey(), verifyAccess(qrOrPin)

**Step 3: Build screens**

- **MyKeysScreen**: List of active digital keys with QR code display. Each key shows: access point name, validity, QR image (via `qr_flutter`), PIN text, share button.
- **GenerateKeyScreen**: Form to create temp key — select access point, set validity duration, optional max uses. Returns QR + PIN to share.
- **ScanQRScreen**: Camera-based QR scanner (via `mobile_scanner`). Guard scans visitor/resident QR → calls verify API → shows result (green check / red X).
- **AccessLogsScreen**: Chronological list of entry/exit events.

**Step 4: Commit**

```bash
git add app/lib/controllers/access_controller.dart app/lib/models/digital_key_model.dart app/lib/screens/access/
git commit -m "feat: smart access screens - QR keys, scanner, access logs"
```

---

### Task 15: Visitor Management Screens

**Files:**
- Create: `app/lib/controllers/visitor_controller.dart`
- Create: `app/lib/models/visitor_model.dart`
- Create: `app/lib/screens/visitors/visitor_list_screen.dart`
- Create: `app/lib/screens/visitors/pre_register_screen.dart`
- Create: `app/lib/screens/visitors/visitor_approval_screen.dart`
- Create: `app/lib/screens/visitors/visitor_detail_screen.dart`

**Step 1: Create VisitorModel and VisitorController**

**Step 2: Build screens**

- **VisitorListScreen**: Tabs (Expected, Active, History). Each card shows visitor name, purpose, time, status badge.
- **PreRegisterScreen**: Form — visitor name, phone, purpose, vehicle number, expected time. On submit: generates QR + PIN displayed in a share dialog.
- **VisitorApprovalScreen**: Push notification lands here. Shows visitor details, approve/reject buttons.
- **VisitorDetailScreen**: Full visitor info with QR code, timeline (created → approved → checked in → checked out).

**Step 3: Commit**

```bash
git add app/lib/controllers/visitor_controller.dart app/lib/models/visitor_model.dart app/lib/screens/visitors/
git commit -m "feat: visitor management screens with pre-registration"
```

---

### Task 16: Maintenance & Billing Screens

**Files:**
- Create: `app/lib/controllers/maintenance_controller.dart`
- Create: `app/lib/models/bill_model.dart`
- Create: `app/lib/screens/maintenance/bill_list_screen.dart`
- Create: `app/lib/screens/maintenance/bill_detail_screen.dart`
- Create: `app/lib/screens/maintenance/payment_history_screen.dart`

**Step 1: Create models and controller**

**Step 2: Build screens**

- **BillListScreen**: List of bills with month/year, amount, status (paid/pending/overdue chip).
- **BillDetailScreen**: Itemized bill with maintenance heads. Shows due date, penalty if overdue. "Record Payment" button (admin/manual for now).
- **PaymentHistoryScreen**: Receipts list with download/view option.

**Step 3: Commit**

```bash
git add app/lib/controllers/maintenance_controller.dart app/lib/models/bill_model.dart app/lib/screens/maintenance/
git commit -m "feat: maintenance billing screens"
```

---

### Task 17: Communication Screens (Notices + Polls)

**Files:**
- Create: `app/lib/controllers/notice_controller.dart`
- Create: `app/lib/models/notice_model.dart`
- Create: `app/lib/screens/notices/notice_list_screen.dart`
- Create: `app/lib/screens/notices/notice_detail_screen.dart`
- Create: `app/lib/screens/notices/poll_screen.dart`

Build notice feed (card list with type badges), detail view, and poll voting UI with results bar chart.

**Step 1-3: Implement and commit**

```bash
git add app/lib/controllers/notice_controller.dart app/lib/models/notice_model.dart app/lib/screens/notices/
git commit -m "feat: notices and polls screens"
```

---

### Task 18: Complaint Screens

**Files:**
- Create: `app/lib/controllers/complaint_controller.dart`
- Create: `app/lib/models/complaint_model.dart`
- Create: `app/lib/screens/complaints/complaint_list_screen.dart`
- Create: `app/lib/screens/complaints/raise_complaint_screen.dart`
- Create: `app/lib/screens/complaints/complaint_detail_screen.dart`

- **RaiseComplaintScreen**: Category picker, title, description, image picker (up to 3 images), priority selector.
- **ComplaintListScreen**: Filterable by status. SLA indicator (green/yellow/red based on time remaining).
- **ComplaintDetailScreen**: Timeline view (raised → assigned → resolved → closed).

**Step 1-3: Implement and commit**

```bash
git add app/lib/controllers/complaint_controller.dart app/lib/models/complaint_model.dart app/lib/screens/complaints/
git commit -m "feat: complaint screens with image upload"
```

---

### Task 19: Facility Booking Screens

**Files:**
- Create: `app/lib/controllers/facility_controller.dart`
- Create: `app/lib/models/facility_model.dart`
- Create: `app/lib/screens/facilities/facility_list_screen.dart`
- Create: `app/lib/screens/facilities/booking_screen.dart`
- Create: `app/lib/screens/facilities/my_bookings_screen.dart`

- **FacilityListScreen**: Grid/list of facilities with images, capacity info.
- **BookingScreen**: Date picker → available slots → book.
- **MyBookingsScreen**: Upcoming and past bookings.

**Step 1-3: Implement and commit**

```bash
git add app/lib/controllers/facility_controller.dart app/lib/models/facility_model.dart app/lib/screens/facilities/
git commit -m "feat: facility booking screens"
```

---

### Task 20: Profile & Settings Screens

**Files:**
- Create: `app/lib/screens/profile/profile_screen.dart`
- Create: `app/lib/screens/profile/family_screen.dart`
- Create: `app/lib/screens/profile/vehicles_screen.dart`
- Create: `app/lib/screens/profile/settings_screen.dart`

Build profile management, family member CRUD, vehicle CRUD, and settings (notifications toggle, logout).

**Step 1-3: Implement and commit**

```bash
git add app/lib/screens/profile/
git commit -m "feat: profile, family, vehicles, settings screens"
```

---

## Phase 3: Admin Web Panels

### Task 21: Society Admin Panel — Foundation

**Files:**
- Create: `backend/society_admin/index.php` (login page)
- Create: `backend/society_admin/dashboard.php`
- Create: `backend/society_admin/includes/header.php`
- Create: `backend/society_admin/includes/sidebar.php`
- Create: `backend/society_admin/includes/footer.php`
- Create: `backend/society_admin/includes/auth_check.php`
- Create: `backend/society_admin/assets/css/style.css`

**Step 1: Build admin panel skeleton**

Reference: `F:\projects\portermain\backend\client\` for Bootstrap admin panel patterns.

Use Bootstrap 5 + jQuery. Session-based auth (email/password from `tbl_admin`).

Sidebar menu items:
- Dashboard (stats overview)
- Residents (approve/manage)
- Towers & Flats
- Maintenance Billing
- Notices & Polls
- Complaints
- Facilities
- Visitors & Access
- Settings

**Step 2: Commit**

```bash
git add backend/society_admin/
git commit -m "feat: society admin panel foundation with Bootstrap 5"
```

---

### Task 22: Society Admin — Resident Management Pages

**Files:**
- Create: `backend/society_admin/residents.php`
- Create: `backend/society_admin/resident_detail.php`
- Create: `backend/society_admin/towers.php`
- Create: `backend/society_admin/flats.php`

Pages for: listing residents (pending/approved), approving residents, managing towers and flats, viewing resident details.

**Step 1-2: Implement and commit**

```bash
git add backend/society_admin/residents.php backend/society_admin/resident_detail.php backend/society_admin/towers.php backend/society_admin/flats.php
git commit -m "feat: admin panel - resident and tower management"
```

---

### Task 23: Society Admin — Billing, Notices, Complaints Pages

**Files:**
- Create: `backend/society_admin/billing.php`
- Create: `backend/society_admin/generate_bills.php`
- Create: `backend/society_admin/payments.php`
- Create: `backend/society_admin/notices.php`
- Create: `backend/society_admin/create_notice.php`
- Create: `backend/society_admin/complaints.php`

Admin pages for: generating monthly bills, viewing payments, posting notices/polls, managing complaints (assign, resolve).

**Step 1-2: Implement and commit**

```bash
git add backend/society_admin/billing.php backend/society_admin/generate_bills.php backend/society_admin/payments.php backend/society_admin/notices.php backend/society_admin/create_notice.php backend/society_admin/complaints.php
git commit -m "feat: admin panel - billing, notices, complaints management"
```

---

### Task 24: Society Admin — Access & Visitor Management Pages

**Files:**
- Create: `backend/society_admin/access_points.php`
- Create: `backend/society_admin/access_logs.php`
- Create: `backend/society_admin/visitors.php`
- Create: `backend/society_admin/visitor_blacklist.php`
- Create: `backend/society_admin/facilities.php`

Admin pages for: managing access points, viewing access logs, visitor logs/blacklist, configuring facilities.

**Step 1-2: Implement and commit**

```bash
git add backend/society_admin/access_points.php backend/society_admin/access_logs.php backend/society_admin/visitors.php backend/society_admin/visitor_blacklist.php backend/society_admin/facilities.php
git commit -m "feat: admin panel - access, visitors, facilities management"
```

---

### Task 25: XRDA3 Super Admin Panel

**Files:**
- Create: `backend/admin/index.php` (login)
- Create: `backend/admin/dashboard.php`
- Create: `backend/admin/societies.php`
- Create: `backend/admin/create_society.php`
- Create: `backend/admin/subscriptions.php`
- Create: `backend/admin/admins.php`
- Create: `backend/admin/audit_logs.php`
- Create: `backend/admin/includes/header.php`
- Create: `backend/admin/includes/sidebar.php`

Super Admin capabilities: create societies, manage subscriptions, create society admins, view audit logs, platform analytics.

**Step 1-2: Implement and commit**

```bash
git add backend/admin/
git commit -m "feat: XRDA3 super admin panel - societies, subscriptions, admins"
```

---

## Phase 4: Integration & Polish

### Task 26: Push Notifications Setup

**Files:**
- Modify: `backend/include/helpers.php` — implement `sendFCMNotification()`
- Modify: `app/lib/services/notification_service.dart`

Set up Firebase Cloud Messaging for:
- Visitor approval requests
- Complaint status updates
- New notices (emergency)
- Bill reminders
- Access alerts

**Step 1-2: Implement and commit**

```bash
git add backend/include/helpers.php app/lib/services/notification_service.dart
git commit -m "feat: FCM push notification integration"
```

---

### Task 27: End-to-End Testing

**Step 1: Test auth flow**

Run: Start PHP server, launch Flutter app on emulator.
Test: Phone OTP → login → profile setup → join society → home screen.

**Step 2: Test visitor flow**

Test: Resident pre-registers → QR generated → Guard scans QR → Verified → Check-in → Check-out.

**Step 3: Test billing flow**

Test: Admin generates bills → Resident views bills → Admin records payment → Status changes to paid.

**Step 4: Test smart access flow**

Test: Resident generates temp key → Key shows QR + PIN → Guard verifies → Access logged.

**Step 5: Fix any issues found during testing**

**Step 6: Commit**

```bash
git add .
git commit -m "fix: resolve issues found during integration testing"
```

---

## Summary

| Phase | Tasks | Description |
|-------|-------|-------------|
| Phase 1 | Tasks 1-10 | Database + Backend API (all 7 modules) |
| Phase 2 | Tasks 11-20 | Flutter Mobile App (all screens) |
| Phase 3 | Tasks 21-25 | Admin Web Panels (Society + Super Admin) |
| Phase 4 | Tasks 26-27 | Push Notifications + Integration Testing |

**Total: 27 tasks across 4 phases**

Build order prioritizes the backend API first (all modules), then Flutter app screens that consume those APIs, then admin panels, and finally integration.
