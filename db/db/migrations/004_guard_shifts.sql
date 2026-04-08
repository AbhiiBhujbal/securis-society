-- Migration 004: Guard Shift Management
-- Tracks guard duty schedules, shift timings, and handover notes
-- Date: 2026-03-24

CREATE TABLE IF NOT EXISTS tbl_guard_shift (
    id INT AUTO_INCREMENT PRIMARY KEY,
    society_id INT NOT NULL,
    guard_id INT NOT NULL,
    shift_type ENUM('morning','afternoon','night','custom') NOT NULL DEFAULT 'morning',
    start_time TIME NOT NULL,
    end_time TIME NOT NULL,
    date DATE NOT NULL,
    handover_notes TEXT,
    status ENUM('scheduled','active','completed','absent') DEFAULT 'scheduled',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    INDEX idx_guard_shift_society_date (society_id, date),
    INDEX idx_guard_shift_guard (guard_id),
    FOREIGN KEY (society_id) REFERENCES tbl_society(id) ON DELETE CASCADE,
    FOREIGN KEY (guard_id) REFERENCES tbl_user(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
