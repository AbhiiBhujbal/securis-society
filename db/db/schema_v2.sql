-- XRDA3 Smart Society Platform — Schema V2 (All Features)
-- Run AFTER schema.sql

-- =============================================
-- PAYMENT GATEWAY & ACCOUNTING
-- =============================================

CREATE TABLE tbl_payment_gateway (
    id INT AUTO_INCREMENT PRIMARY KEY,
    society_id INT NOT NULL,
    gateway_name ENUM('razorpay','paytm','phonepe','stripe') DEFAULT 'razorpay',
    api_key VARCHAR(500),
    api_secret VARCHAR(500),
    webhook_secret VARCHAR(500),
    is_active TINYINT(1) DEFAULT 1,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (society_id) REFERENCES tbl_society(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE tbl_online_payment (
    id INT AUTO_INCREMENT PRIMARY KEY,
    payment_id INT NOT NULL,
    gateway_name VARCHAR(50) NOT NULL,
    gateway_order_id VARCHAR(200),
    gateway_payment_id VARCHAR(200),
    gateway_signature VARCHAR(500),
    amount DECIMAL(10,2) NOT NULL,
    currency VARCHAR(10) DEFAULT 'INR',
    status ENUM('created','authorized','captured','failed','refunded') DEFAULT 'created',
    response_json JSON,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (payment_id) REFERENCES tbl_payment(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE tbl_auto_debit (
    id INT AUTO_INCREMENT PRIMARY KEY,
    society_id INT NOT NULL,
    resident_id INT NOT NULL,
    gateway_subscription_id VARCHAR(200),
    plan_id VARCHAR(200),
    amount DECIMAL(10,2) NOT NULL,
    frequency ENUM('monthly','quarterly','yearly') DEFAULT 'monthly',
    status ENUM('active','paused','cancelled','completed') DEFAULT 'active',
    next_charge_date DATE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (society_id) REFERENCES tbl_society(id) ON DELETE CASCADE,
    FOREIGN KEY (resident_id) REFERENCES tbl_resident(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE tbl_expense (
    id INT AUTO_INCREMENT PRIMARY KEY,
    society_id INT NOT NULL,
    category VARCHAR(100) NOT NULL,
    title VARCHAR(300) NOT NULL,
    description TEXT,
    amount DECIMAL(10,2) NOT NULL,
    payment_mode ENUM('cash','upi','bank_transfer','cheque') DEFAULT 'cash',
    vendor_name VARCHAR(200),
    receipt_image VARCHAR(500),
    expense_date DATE NOT NULL,
    recorded_by INT NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (society_id) REFERENCES tbl_society(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE tbl_expense_category (
    id INT AUTO_INCREMENT PRIMARY KEY,
    society_id INT NOT NULL,
    name VARCHAR(200) NOT NULL,
    is_active TINYINT(1) DEFAULT 1,
    FOREIGN KEY (society_id) REFERENCES tbl_society(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE tbl_ledger (
    id INT AUTO_INCREMENT PRIMARY KEY,
    society_id INT NOT NULL,
    type ENUM('income','expense') NOT NULL,
    category VARCHAR(100),
    description VARCHAR(500),
    amount DECIMAL(10,2) NOT NULL,
    reference_type VARCHAR(50),
    reference_id INT,
    transaction_date DATE NOT NULL,
    financial_year VARCHAR(10),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (society_id) REFERENCES tbl_society(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- =============================================
-- LAYER 2: STAFF & VENDOR MANAGEMENT
-- =============================================

CREATE TABLE tbl_domestic_staff (
    id INT AUTO_INCREMENT PRIMARY KEY,
    society_id INT NOT NULL,
    name VARCHAR(200) NOT NULL,
    phone VARCHAR(15),
    photo VARCHAR(500),
    staff_type ENUM('maid','driver','cook','gardener','watchman','nanny','other') NOT NULL,
    id_proof_type VARCHAR(50),
    id_proof_number VARCHAR(100),
    id_proof_image VARCHAR(500),
    address TEXT,
    is_verified TINYINT(1) DEFAULT 0,
    status ENUM('active','inactive','blacklisted') DEFAULT 'active',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (society_id) REFERENCES tbl_society(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE tbl_staff_assignment (
    id INT AUTO_INCREMENT PRIMARY KEY,
    staff_id INT NOT NULL,
    flat_id INT NOT NULL,
    schedule_json JSON,
    start_date DATE,
    end_date DATE,
    is_active TINYINT(1) DEFAULT 1,
    approved_by INT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (staff_id) REFERENCES tbl_domestic_staff(id) ON DELETE CASCADE,
    FOREIGN KEY (flat_id) REFERENCES tbl_flat(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE tbl_staff_attendance (
    id INT AUTO_INCREMENT PRIMARY KEY,
    staff_id INT NOT NULL,
    flat_id INT NOT NULL,
    attendance_date DATE NOT NULL,
    check_in_time TIMESTAMP NULL,
    check_out_time TIMESTAMP NULL,
    status ENUM('present','absent','half_day','leave') DEFAULT 'present',
    marked_by INT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (staff_id) REFERENCES tbl_domestic_staff(id) ON DELETE CASCADE,
    UNIQUE KEY unique_attendance (staff_id, flat_id, attendance_date)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE tbl_vendor (
    id INT AUTO_INCREMENT PRIMARY KEY,
    society_id INT NOT NULL,
    name VARCHAR(200) NOT NULL,
    company_name VARCHAR(300),
    phone VARCHAR(15),
    email VARCHAR(200),
    service_type VARCHAR(100),
    address TEXT,
    gst_number VARCHAR(50),
    rating DECIMAL(2,1) DEFAULT 0,
    total_reviews INT DEFAULT 0,
    status ENUM('active','inactive') DEFAULT 'active',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (society_id) REFERENCES tbl_society(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- =============================================
-- LAYER 2: COMMITTEE & DOCUMENTS
-- =============================================

CREATE TABLE tbl_committee_member (
    id INT AUTO_INCREMENT PRIMARY KEY,
    society_id INT NOT NULL,
    user_id INT NOT NULL,
    designation VARCHAR(100) NOT NULL,
    tenure_start DATE,
    tenure_end DATE,
    is_active TINYINT(1) DEFAULT 1,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (society_id) REFERENCES tbl_society(id) ON DELETE CASCADE,
    FOREIGN KEY (user_id) REFERENCES tbl_user(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE tbl_society_document (
    id INT AUTO_INCREMENT PRIMARY KEY,
    society_id INT NOT NULL,
    title VARCHAR(300) NOT NULL,
    category ENUM('rules','bylaws','circular','minutes','financial','other') DEFAULT 'other',
    file_path VARCHAR(500) NOT NULL,
    file_size INT,
    uploaded_by INT NOT NULL,
    is_public TINYINT(1) DEFAULT 1,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (society_id) REFERENCES tbl_society(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE tbl_meeting (
    id INT AUTO_INCREMENT PRIMARY KEY,
    society_id INT NOT NULL,
    title VARCHAR(300) NOT NULL,
    description TEXT,
    meeting_type ENUM('agm','sgm','committee','emergency') DEFAULT 'committee',
    meeting_date DATETIME NOT NULL,
    venue VARCHAR(200),
    agenda TEXT,
    minutes TEXT,
    minutes_file VARCHAR(500),
    attendees_json JSON,
    status ENUM('scheduled','in_progress','completed','cancelled') DEFAULT 'scheduled',
    created_by INT NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (society_id) REFERENCES tbl_society(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- =============================================
-- LAYER 2: ASSET MANAGEMENT
-- =============================================

CREATE TABLE tbl_asset (
    id INT AUTO_INCREMENT PRIMARY KEY,
    society_id INT NOT NULL,
    name VARCHAR(200) NOT NULL,
    category ENUM('lift','generator','pump','transformer','cctv','fire_equipment','other') NOT NULL,
    location VARCHAR(200),
    serial_number VARCHAR(100),
    purchase_date DATE,
    purchase_cost DECIMAL(10,2),
    warranty_end DATE,
    vendor_id INT,
    status ENUM('working','under_repair','not_working','decommissioned') DEFAULT 'working',
    last_service_date DATE,
    next_service_date DATE,
    notes TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (society_id) REFERENCES tbl_society(id) ON DELETE CASCADE,
    FOREIGN KEY (vendor_id) REFERENCES tbl_vendor(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE tbl_asset_maintenance_log (
    id INT AUTO_INCREMENT PRIMARY KEY,
    asset_id INT NOT NULL,
    maintenance_type ENUM('preventive','corrective','emergency') DEFAULT 'preventive',
    description TEXT,
    cost DECIMAL(10,2),
    vendor_id INT,
    technician_name VARCHAR(200),
    service_date DATE NOT NULL,
    next_service_date DATE,
    images_json JSON,
    recorded_by INT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (asset_id) REFERENCES tbl_asset(id) ON DELETE CASCADE,
    FOREIGN KEY (vendor_id) REFERENCES tbl_vendor(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE tbl_amc (
    id INT AUTO_INCREMENT PRIMARY KEY,
    society_id INT NOT NULL,
    asset_id INT,
    vendor_id INT,
    title VARCHAR(300) NOT NULL,
    contract_number VARCHAR(100),
    start_date DATE NOT NULL,
    end_date DATE NOT NULL,
    amount DECIMAL(10,2),
    frequency ENUM('monthly','quarterly','half_yearly','yearly') DEFAULT 'yearly',
    terms TEXT,
    document_path VARCHAR(500),
    status ENUM('active','expired','cancelled') DEFAULT 'active',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (society_id) REFERENCES tbl_society(id) ON DELETE CASCADE,
    FOREIGN KEY (asset_id) REFERENCES tbl_asset(id) ON DELETE SET NULL,
    FOREIGN KEY (vendor_id) REFERENCES tbl_vendor(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- =============================================
-- LAYER 4: COMMUNITY COMMERCE & MARKETPLACE
-- =============================================

CREATE TABLE tbl_classified (
    id INT AUTO_INCREMENT PRIMARY KEY,
    society_id INT NOT NULL,
    user_id INT NOT NULL,
    type ENUM('sell','buy','rent','free','lost','found') NOT NULL,
    category VARCHAR(100),
    title VARCHAR(300) NOT NULL,
    description TEXT,
    price DECIMAL(10,2),
    images_json JSON,
    contact_phone VARCHAR(15),
    status ENUM('active','sold','expired','removed') DEFAULT 'active',
    expires_at TIMESTAMP NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (society_id) REFERENCES tbl_society(id) ON DELETE CASCADE,
    FOREIGN KEY (user_id) REFERENCES tbl_user(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE tbl_service_provider (
    id INT AUTO_INCREMENT PRIMARY KEY,
    society_id INT NOT NULL,
    name VARCHAR(200) NOT NULL,
    service_category ENUM('maid','electrician','plumber','laundry','grocery','tiffin','car_wash','doctor','carpenter','painter','pest_control','ac_repair','other') NOT NULL,
    phone VARCHAR(15) NOT NULL,
    description TEXT,
    photo VARCHAR(500),
    avg_rating DECIMAL(2,1) DEFAULT 0,
    total_reviews INT DEFAULT 0,
    is_verified TINYINT(1) DEFAULT 0,
    added_by INT NOT NULL,
    status ENUM('active','inactive') DEFAULT 'active',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (society_id) REFERENCES tbl_society(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE tbl_service_review (
    id INT AUTO_INCREMENT PRIMARY KEY,
    provider_id INT NOT NULL,
    user_id INT NOT NULL,
    rating INT NOT NULL,
    review TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (provider_id) REFERENCES tbl_service_provider(id) ON DELETE CASCADE,
    FOREIGN KEY (user_id) REFERENCES tbl_user(id) ON DELETE CASCADE,
    UNIQUE KEY unique_review (provider_id, user_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE tbl_carpool (
    id INT AUTO_INCREMENT PRIMARY KEY,
    society_id INT NOT NULL,
    user_id INT NOT NULL,
    type ENUM('offer','request') NOT NULL,
    from_location VARCHAR(300) NOT NULL,
    to_location VARCHAR(300) NOT NULL,
    departure_time TIME,
    days_json JSON,
    seats_available INT DEFAULT 1,
    vehicle_type VARCHAR(50),
    notes TEXT,
    status ENUM('active','inactive','expired') DEFAULT 'active',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (society_id) REFERENCES tbl_society(id) ON DELETE CASCADE,
    FOREIGN KEY (user_id) REFERENCES tbl_user(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- =============================================
-- LAYER 5: PARKING MANAGEMENT
-- =============================================

CREATE TABLE tbl_parking_slot (
    id INT AUTO_INCREMENT PRIMARY KEY,
    society_id INT NOT NULL,
    slot_number VARCHAR(20) NOT NULL,
    slot_type ENUM('covered','open','basement','visitor') DEFAULT 'covered',
    floor VARCHAR(20),
    location VARCHAR(100),
    assigned_flat_id INT,
    status ENUM('available','assigned','reserved','maintenance') DEFAULT 'available',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (society_id) REFERENCES tbl_society(id) ON DELETE CASCADE,
    FOREIGN KEY (assigned_flat_id) REFERENCES tbl_flat(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE tbl_parking_booking (
    id INT AUTO_INCREMENT PRIMARY KEY,
    slot_id INT NOT NULL,
    booked_by INT NOT NULL,
    vehicle_number VARCHAR(20),
    booking_date DATE NOT NULL,
    start_time TIME,
    end_time TIME,
    purpose VARCHAR(200),
    status ENUM('booked','active','completed','cancelled') DEFAULT 'booked',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (slot_id) REFERENCES tbl_parking_slot(id) ON DELETE CASCADE,
    FOREIGN KEY (booked_by) REFERENCES tbl_user(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE tbl_parking_violation (
    id INT AUTO_INCREMENT PRIMARY KEY,
    society_id INT NOT NULL,
    slot_id INT,
    vehicle_number VARCHAR(20),
    violation_type ENUM('wrong_slot','double_parking','blocking','unauthorized','other') NOT NULL,
    description TEXT,
    photo VARCHAR(500),
    reported_by INT NOT NULL,
    status ENUM('reported','warned','resolved') DEFAULT 'reported',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (society_id) REFERENCES tbl_society(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- =============================================
-- LAYER 5: MOVE-IN / MOVE-OUT
-- =============================================

CREATE TABLE tbl_move_request (
    id INT AUTO_INCREMENT PRIMARY KEY,
    society_id INT NOT NULL,
    flat_id INT NOT NULL,
    resident_id INT NOT NULL,
    type ENUM('move_in','move_out') NOT NULL,
    scheduled_date DATE NOT NULL,
    scheduled_time TIME,
    elevator_required TINYINT(1) DEFAULT 0,
    moving_company VARCHAR(200),
    vehicle_number VARCHAR(20),
    damage_deposit DECIMAL(10,2) DEFAULT 0,
    deposit_status ENUM('pending','paid','refunded','deducted') DEFAULT 'pending',
    notes TEXT,
    status ENUM('pending','approved','in_progress','completed','cancelled') DEFAULT 'pending',
    approved_by INT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (society_id) REFERENCES tbl_society(id) ON DELETE CASCADE,
    FOREIGN KEY (flat_id) REFERENCES tbl_flat(id) ON DELETE CASCADE,
    FOREIGN KEY (resident_id) REFERENCES tbl_resident(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- =============================================
-- LAYER 5: TENANT MANAGEMENT
-- =============================================

CREATE TABLE tbl_tenant_document (
    id INT AUTO_INCREMENT PRIMARY KEY,
    resident_id INT NOT NULL,
    document_type ENUM('rent_agreement','police_verification','id_proof','address_proof','other') NOT NULL,
    file_path VARCHAR(500) NOT NULL,
    expiry_date DATE,
    is_verified TINYINT(1) DEFAULT 0,
    verified_by INT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (resident_id) REFERENCES tbl_resident(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE tbl_rent_payment (
    id INT AUTO_INCREMENT PRIMARY KEY,
    tenant_resident_id INT NOT NULL,
    owner_resident_id INT NOT NULL,
    amount DECIMAL(10,2) NOT NULL,
    month INT NOT NULL,
    year INT NOT NULL,
    payment_mode ENUM('cash','upi','bank_transfer','online') DEFAULT 'upi',
    transaction_id VARCHAR(200),
    status ENUM('pending','paid','overdue') DEFAULT 'pending',
    due_date DATE,
    paid_at TIMESTAMP NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (tenant_resident_id) REFERENCES tbl_resident(id) ON DELETE CASCADE,
    FOREIGN KEY (owner_resident_id) REFERENCES tbl_resident(id) ON DELETE CASCADE,
    UNIQUE KEY unique_rent (tenant_resident_id, month, year)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- =============================================
-- LAYER 5: EMERGENCY ALERTS
-- =============================================

CREATE TABLE tbl_emergency_contact (
    id INT AUTO_INCREMENT PRIMARY KEY,
    society_id INT NOT NULL,
    name VARCHAR(200) NOT NULL,
    phone VARCHAR(15) NOT NULL,
    type ENUM('police','fire','ambulance','hospital','society_security','other') NOT NULL,
    is_active TINYINT(1) DEFAULT 1,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (society_id) REFERENCES tbl_society(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE tbl_emergency_alert (
    id INT AUTO_INCREMENT PRIMARY KEY,
    society_id INT NOT NULL,
    user_id INT NOT NULL,
    flat_id INT,
    alert_type ENUM('sos','fire','medical','security','natural_disaster','other') NOT NULL,
    message TEXT,
    location VARCHAR(300),
    latitude DECIMAL(10,8),
    longitude DECIMAL(11,8),
    status ENUM('active','responding','resolved','false_alarm') DEFAULT 'active',
    responded_by INT,
    resolved_at TIMESTAMP NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (society_id) REFERENCES tbl_society(id) ON DELETE CASCADE,
    FOREIGN KEY (user_id) REFERENCES tbl_user(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- =============================================
-- COMMUNICATION: CHAT
-- =============================================

CREATE TABLE tbl_chat_group (
    id INT AUTO_INCREMENT PRIMARY KEY,
    society_id INT NOT NULL,
    name VARCHAR(200) NOT NULL,
    type ENUM('society','tower','custom','committee','owners','tenants') NOT NULL,
    tower_id INT,
    icon VARCHAR(500),
    created_by INT NOT NULL,
    is_active TINYINT(1) DEFAULT 1,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (society_id) REFERENCES tbl_society(id) ON DELETE CASCADE,
    FOREIGN KEY (tower_id) REFERENCES tbl_tower(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE tbl_chat_member (
    id INT AUTO_INCREMENT PRIMARY KEY,
    group_id INT NOT NULL,
    user_id INT NOT NULL,
    role ENUM('admin','member') DEFAULT 'member',
    is_muted TINYINT(1) DEFAULT 0,
    joined_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (group_id) REFERENCES tbl_chat_group(id) ON DELETE CASCADE,
    FOREIGN KEY (user_id) REFERENCES tbl_user(id) ON DELETE CASCADE,
    UNIQUE KEY unique_member (group_id, user_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE tbl_chat_message (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    group_id INT NOT NULL,
    sender_id INT NOT NULL,
    message_type ENUM('text','image','file','audio','system') DEFAULT 'text',
    content TEXT,
    file_path VARCHAR(500),
    reply_to BIGINT,
    is_deleted TINYINT(1) DEFAULT 0,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (group_id) REFERENCES tbl_chat_group(id) ON DELETE CASCADE,
    FOREIGN KEY (sender_id) REFERENCES tbl_user(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE tbl_chat_read_receipt (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    message_id BIGINT NOT NULL,
    user_id INT NOT NULL,
    read_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (message_id) REFERENCES tbl_chat_message(id) ON DELETE CASCADE,
    FOREIGN KEY (user_id) REFERENCES tbl_user(id) ON DELETE CASCADE,
    UNIQUE KEY unique_read (message_id, user_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- =============================================
-- EVENTS & CALENDAR
-- =============================================

CREATE TABLE tbl_event (
    id INT AUTO_INCREMENT PRIMARY KEY,
    society_id INT NOT NULL,
    title VARCHAR(300) NOT NULL,
    description TEXT,
    event_type ENUM('festival','agm','sports','cultural','workshop','other') DEFAULT 'other',
    venue VARCHAR(200),
    start_datetime DATETIME NOT NULL,
    end_datetime DATETIME,
    image VARCHAR(500),
    max_participants INT,
    is_rsvp_required TINYINT(1) DEFAULT 0,
    created_by INT NOT NULL,
    status ENUM('upcoming','ongoing','completed','cancelled') DEFAULT 'upcoming',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (society_id) REFERENCES tbl_society(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE tbl_event_rsvp (
    id INT AUTO_INCREMENT PRIMARY KEY,
    event_id INT NOT NULL,
    user_id INT NOT NULL,
    guests INT DEFAULT 0,
    status ENUM('going','maybe','not_going') DEFAULT 'going',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (event_id) REFERENCES tbl_event(id) ON DELETE CASCADE,
    FOREIGN KEY (user_id) REFERENCES tbl_user(id) ON DELETE CASCADE,
    UNIQUE KEY unique_rsvp (event_id, user_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- =============================================
-- PACKAGE / COURIER TRACKING
-- =============================================

CREATE TABLE tbl_package (
    id INT AUTO_INCREMENT PRIMARY KEY,
    society_id INT NOT NULL,
    flat_id INT NOT NULL,
    courier_name VARCHAR(200),
    tracking_number VARCHAR(200),
    description VARCHAR(300),
    photo VARCHAR(500),
    received_by_guard INT,
    collected_by INT,
    status ENUM('received','notified','collected','returned') DEFAULT 'received',
    received_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    collected_at TIMESTAMP NULL,
    FOREIGN KEY (society_id) REFERENCES tbl_society(id) ON DELETE CASCADE,
    FOREIGN KEY (flat_id) REFERENCES tbl_flat(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- =============================================
-- PET REGISTRATION
-- =============================================

CREATE TABLE tbl_pet (
    id INT AUTO_INCREMENT PRIMARY KEY,
    resident_id INT NOT NULL,
    name VARCHAR(100) NOT NULL,
    species ENUM('dog','cat','bird','fish','rabbit','other') NOT NULL,
    breed VARCHAR(100),
    age_years INT,
    color VARCHAR(50),
    photo VARCHAR(500),
    vaccination_json JSON,
    registration_number VARCHAR(100),
    is_neutered TINYINT(1) DEFAULT 0,
    notes TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (resident_id) REFERENCES tbl_resident(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- =============================================
-- DIGITAL INTERCOM
-- =============================================

CREATE TABLE tbl_intercom_call (
    id INT AUTO_INCREMENT PRIMARY KEY,
    society_id INT NOT NULL,
    caller_type ENUM('guard','visitor','resident') NOT NULL,
    caller_id INT,
    caller_name VARCHAR(200),
    target_flat_id INT NOT NULL,
    call_type ENUM('audio','video') DEFAULT 'audio',
    status ENUM('ringing','answered','missed','rejected','ended') DEFAULT 'ringing',
    duration_seconds INT DEFAULT 0,
    started_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    ended_at TIMESTAMP NULL,
    FOREIGN KEY (society_id) REFERENCES tbl_society(id) ON DELETE CASCADE,
    FOREIGN KEY (target_flat_id) REFERENCES tbl_flat(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- =============================================
-- ACCESS SCHEDULE RULES
-- =============================================

CREATE TABLE tbl_access_schedule (
    id INT AUTO_INCREMENT PRIMARY KEY,
    society_id INT NOT NULL,
    access_point_id INT NOT NULL,
    staff_id INT,
    user_id INT,
    name VARCHAR(200) NOT NULL,
    schedule_type ENUM('daily','weekly','custom') DEFAULT 'weekly',
    days_json JSON,
    start_time TIME NOT NULL,
    end_time TIME NOT NULL,
    auto_grant TINYINT(1) DEFAULT 1,
    is_active TINYINT(1) DEFAULT 1,
    created_by INT NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (society_id) REFERENCES tbl_society(id) ON DELETE CASCADE,
    FOREIGN KEY (access_point_id) REFERENCES tbl_access_point(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- =============================================
-- NOTIFICATION PREFERENCES
-- =============================================

CREATE TABLE tbl_notification_preference (
    id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    channel ENUM('push','sms','email','whatsapp') NOT NULL,
    category VARCHAR(50) NOT NULL,
    is_enabled TINYINT(1) DEFAULT 1,
    FOREIGN KEY (user_id) REFERENCES tbl_user(id) ON DELETE CASCADE,
    UNIQUE KEY unique_pref (user_id, channel, category)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE tbl_sms_log (
    id INT AUTO_INCREMENT PRIMARY KEY,
    society_id INT,
    phone VARCHAR(15) NOT NULL,
    message TEXT NOT NULL,
    provider VARCHAR(50),
    message_id VARCHAR(200),
    status ENUM('sent','delivered','failed') DEFAULT 'sent',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE tbl_whatsapp_log (
    id INT AUTO_INCREMENT PRIMARY KEY,
    society_id INT,
    phone VARCHAR(15) NOT NULL,
    template_name VARCHAR(100),
    message TEXT,
    provider VARCHAR(50) DEFAULT 'twilio',
    message_id VARCHAR(200),
    status ENUM('sent','delivered','read','failed') DEFAULT 'sent',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- =============================================
-- BUILDER PORTAL
-- =============================================

CREATE TABLE tbl_builder (
    id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(200) NOT NULL,
    company_name VARCHAR(300),
    phone VARCHAR(15),
    email VARCHAR(200),
    logo VARCHAR(500),
    status ENUM('active','inactive') DEFAULT 'active',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE tbl_builder_society (
    id INT AUTO_INCREMENT PRIMARY KEY,
    builder_id INT NOT NULL,
    society_id INT NOT NULL,
    handover_date DATE,
    warranty_end_date DATE,
    status ENUM('under_construction','handover_pending','handed_over') DEFAULT 'under_construction',
    FOREIGN KEY (builder_id) REFERENCES tbl_builder(id) ON DELETE CASCADE,
    FOREIGN KEY (society_id) REFERENCES tbl_society(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE tbl_builder_announcement (
    id INT AUTO_INCREMENT PRIMARY KEY,
    builder_id INT NOT NULL,
    society_id INT,
    title VARCHAR(300) NOT NULL,
    content TEXT,
    type ENUM('update','warranty','promotion','other') DEFAULT 'update',
    image VARCHAR(500),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (builder_id) REFERENCES tbl_builder(id) ON DELETE CASCADE,
    FOREIGN KEY (society_id) REFERENCES tbl_society(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- =============================================
-- MULTI-LANGUAGE
-- =============================================

ALTER TABLE tbl_user ADD COLUMN preferred_language VARCHAR(10) DEFAULT 'en' AFTER fcm_token;

-- =============================================
-- V2 INDEXES
-- =============================================

CREATE INDEX idx_expense_society ON tbl_expense(society_id);
CREATE INDEX idx_expense_date ON tbl_expense(expense_date);
CREATE INDEX idx_ledger_society ON tbl_ledger(society_id);
CREATE INDEX idx_ledger_date ON tbl_ledger(transaction_date);
CREATE INDEX idx_classified_society ON tbl_classified(society_id, status);
CREATE INDEX idx_service_provider_society ON tbl_service_provider(society_id, service_category);
CREATE INDEX idx_parking_slot_society ON tbl_parking_slot(society_id);
CREATE INDEX idx_chat_message_group ON tbl_chat_message(group_id, created_at);
CREATE INDEX idx_emergency_alert_society ON tbl_emergency_alert(society_id, status);
CREATE INDEX idx_package_flat ON tbl_package(flat_id, status);
CREATE INDEX idx_staff_attendance_date ON tbl_staff_attendance(attendance_date);
CREATE INDEX idx_domestic_staff_society ON tbl_domestic_staff(society_id);
CREATE INDEX idx_event_society ON tbl_event(society_id, start_datetime);
CREATE INDEX idx_online_payment_gateway ON tbl_online_payment(gateway_payment_id);
CREATE INDEX idx_rent_payment_tenant ON tbl_rent_payment(tenant_resident_id);
CREATE INDEX idx_move_request_society ON tbl_move_request(society_id, status);
CREATE INDEX idx_intercom_flat ON tbl_intercom_call(target_flat_id);
CREATE INDEX idx_access_schedule_point ON tbl_access_schedule(access_point_id);
