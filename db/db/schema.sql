-- XRDA3 Smart Society Platform Database Schema
-- Version: 1.0 (MVP)
-- Layers: 1 (Society Core) + 3 (Smart Access & Security)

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
    total_blocks INT DEFAULT 0,
    total_flats INT DEFAULT 0,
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
    device_type ENUM('android','ios') DEFAULT 'android',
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
    is_guard TINYINT(1) DEFAULT 0,
    move_in_date DATE,
    move_out_date DATE,
    status ENUM('pending','approved','rejected','moved_out') DEFAULT 'pending',
    approved_by INT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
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
    paid_at TIMESTAMP NULL,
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
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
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
    label VARCHAR(200),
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
    visitor_id INT,
    access_type ENUM('qr','pin','app','manual') DEFAULT 'qr',
    direction ENUM('entry','exit') DEFAULT 'entry',
    status ENUM('granted','denied') DEFAULT 'granted',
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
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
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
CREATE INDEX idx_resident_status ON tbl_resident(status);
CREATE INDEX idx_flat_tower ON tbl_flat(tower_id);
CREATE INDEX idx_bill_society ON tbl_maintenance_bill(society_id);
CREATE INDEX idx_bill_flat ON tbl_maintenance_bill(flat_id);
CREATE INDEX idx_bill_status ON tbl_maintenance_bill(status);
CREATE INDEX idx_notice_society ON tbl_notice(society_id);
CREATE INDEX idx_notice_active ON tbl_notice(is_active, created_at);
CREATE INDEX idx_complaint_society ON tbl_complaint(society_id);
CREATE INDEX idx_complaint_status ON tbl_complaint(status);
CREATE INDEX idx_complaint_raised ON tbl_complaint(raised_by);
CREATE INDEX idx_visitor_society ON tbl_visitor(society_id);
CREATE INDEX idx_visitor_status ON tbl_visitor(status);
CREATE INDEX idx_visitor_flat ON tbl_visitor(flat_id);
CREATE INDEX idx_access_log_point ON tbl_access_log(access_point_id);
CREATE INDEX idx_access_log_time ON tbl_access_log(timestamp);
CREATE INDEX idx_digital_key_user ON tbl_digital_key(issued_to);
CREATE INDEX idx_digital_key_qr ON tbl_digital_key(qr_code);
CREATE INDEX idx_digital_key_pin ON tbl_digital_key(pin_code);
CREATE INDEX idx_notification_user ON tbl_notification(user_id, is_read);
CREATE INDEX idx_user_phone ON tbl_user(phone);
CREATE INDEX idx_user_firebase ON tbl_user(firebase_uid);
CREATE INDEX idx_user_token ON tbl_user(auth_token);
CREATE INDEX idx_staff_society ON tbl_staff_entry(society_id);
CREATE INDEX idx_payment_bill ON tbl_payment(bill_id);

-- =============================================
-- SEED DATA
-- =============================================

-- Default super admin (password: Admin@123 — change immediately)
INSERT INTO tbl_admin (name, email, password_hash, role) VALUES
('XRDA3 Admin', 'admin@xrda3.com', '$2y$12$LJ3m4yPqxE8uN.Wd0okeOeFZbQ7VxDL2rXqbSZf3YgYN7cE8GXKi6', 'super_admin');
