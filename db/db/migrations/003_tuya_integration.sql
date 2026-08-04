-- Migration 003: Tuya Smart Lock Integration
-- Adds Tuya device binding, user Tuya accounts, device sharing, and society Tuya config
-- Date: 2026-03-18

-- =============================================
-- 1. Add Tuya fields to tbl_user
-- =============================================

ALTER TABLE tbl_user
    ADD COLUMN tuya_uid VARCHAR(200) NULL AFTER fcm_token,
    ADD COLUMN tuya_password_hash VARCHAR(255) NULL AFTER tuya_uid;

CREATE INDEX idx_user_tuya_uid ON tbl_user(tuya_uid);

-- =============================================
-- 2. Extend tbl_access_point for Tuya device binding
-- =============================================

ALTER TABLE tbl_access_point
    ADD COLUMN tuya_device_id VARCHAR(100) NULL AFTER device_id,
    ADD COLUMN tuya_home_id BIGINT NULL AFTER tuya_device_id,
    ADD COLUMN device_category VARCHAR(50) NULL AFTER tuya_home_id,
    ADD COLUMN is_common TINYINT(1) DEFAULT 0 AFTER device_category,
    ADD COLUMN bound_by INT NULL AFTER is_common,
    ADD COLUMN bound_at TIMESTAMP NULL AFTER bound_by,
    ADD COLUMN flat_id INT NULL AFTER bound_at;

CREATE INDEX idx_access_point_tuya_device ON tbl_access_point(tuya_device_id);
CREATE INDEX idx_access_point_society_common ON tbl_access_point(society_id, is_common);

-- =============================================
-- 3. Extend tbl_access_log access_type ENUM
-- =============================================

ALTER TABLE tbl_access_log
    MODIFY COLUMN access_type ENUM('qr','pin','app','manual','ble','wifi_remote','tuya_password') DEFAULT 'qr';

-- =============================================
-- 4. Create tbl_tuya_device_share
-- =============================================

CREATE TABLE tbl_tuya_device_share (
    id INT AUTO_INCREMENT PRIMARY KEY,
    access_point_id INT NOT NULL,
    shared_to_user_id INT NOT NULL,
    tuya_device_id VARCHAR(100) NOT NULL,
    status ENUM('active','revoked') DEFAULT 'active',
    shared_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    revoked_at TIMESTAMP NULL,
    UNIQUE KEY uq_share_point_user (access_point_id, shared_to_user_id),
    INDEX idx_share_user_status (shared_to_user_id, status),
    FOREIGN KEY (access_point_id) REFERENCES tbl_access_point(id) ON DELETE CASCADE,
    FOREIGN KEY (shared_to_user_id) REFERENCES tbl_user(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- =============================================
-- 5. Create tbl_society_tuya_config
-- =============================================

CREATE TABLE tbl_society_tuya_config (
    id INT AUTO_INCREMENT PRIMARY KEY,
    society_id INT NOT NULL,
    tuya_home_id BIGINT NULL,
    tuya_uid VARCHAR(200) NULL,
    tuya_password_hash VARCHAR(255) NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    UNIQUE KEY uq_society_tuya (society_id),
    FOREIGN KEY (society_id) REFERENCES tbl_society(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
