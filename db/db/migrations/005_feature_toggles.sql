-- Migration 005: Feature Toggles
-- Allows XRDA3 staff to enable/disable features per society from admin panel
-- Date: 2026-03-24

CREATE TABLE IF NOT EXISTS tbl_feature_toggle (
    id INT AUTO_INCREMENT PRIMARY KEY,
    society_id INT NULL,  -- NULL = global default for all societies
    feature_key VARCHAR(50) NOT NULL,
    is_enabled TINYINT(1) DEFAULT 0,
    updated_by INT NULL,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    UNIQUE KEY uq_society_feature (society_id, feature_key),
    INDEX idx_feature_society (society_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Seed global defaults (all disabled)
INSERT INTO tbl_feature_toggle (society_id, feature_key, is_enabled) VALUES
(NULL, 'fcm', 0),
(NULL, 'razorpay', 0),
(NULL, 'agora', 0),
(NULL, 'whatsapp', 0),
(NULL, 'dark_mode', 1),
(NULL, 'multi_language', 1),
(NULL, 'visitor_analytics', 1),
(NULL, 'intercom', 0),
(NULL, 'auto_billing', 0),
(NULL, 'guard_shifts', 1);
