<?php
/**
 * Migration: Smart Lock V2 — Facility Access Grants, Expanded Types, Manual Logging
 *
 * Run once: php migrate_smart_lock_v2.php
 *
 * Changes:
 *  1. ALTER tbl_access_point — add facility_id, requires_individual_access; expand type column
 *  2. ALTER tbl_access_log — add manual_logged_by; expand access_type
 *  3. ALTER tbl_facility — add access_point_id, has_smart_lock
 *  4. CREATE tbl_facility_access_grant — per-user access grants for facility locks
 */

require_once __DIR__ . '/../include/dbconfig.php';

$queries = [

    // 1a. Expand access_point type to include facility types
    "ALTER TABLE tbl_access_point MODIFY COLUMN type ENUM(
        'main_gate','tower_gate','door','parking_gate',
        'community_hall','gym','swimming_pool','temple',
        'garden','clubhouse','custom_facility'
    ) NOT NULL DEFAULT 'door'",

    // 1b. Add facility_id linking access point to a facility
    "ALTER TABLE tbl_access_point ADD COLUMN facility_id INT NULL DEFAULT NULL AFTER flat_id",

    // 1c. Add requires_individual_access flag
    "ALTER TABLE tbl_access_point ADD COLUMN requires_individual_access TINYINT(1) NOT NULL DEFAULT 0 AFTER facility_id",

    // 2a. Expand access_type to include 'manual'
    "ALTER TABLE tbl_access_log MODIFY COLUMN access_type VARCHAR(30) NOT NULL DEFAULT 'qr_pin'",

    // 2b. Add manual_logged_by for manual access entries
    "ALTER TABLE tbl_access_log ADD COLUMN manual_logged_by INT NULL DEFAULT NULL AFTER verified_by",

    // 3a. Add access_point_id to tbl_facility
    "ALTER TABLE tbl_facility ADD COLUMN access_point_id INT NULL DEFAULT NULL AFTER is_active",

    // 3b. Add has_smart_lock flag to tbl_facility
    "ALTER TABLE tbl_facility ADD COLUMN has_smart_lock TINYINT(1) NOT NULL DEFAULT 0 AFTER access_point_id",

    // 4. Create facility access grants table
    "CREATE TABLE IF NOT EXISTS tbl_facility_access_grant (
        id INT AUTO_INCREMENT PRIMARY KEY,
        access_point_id INT NOT NULL,
        user_id INT NOT NULL,
        granted_by INT NOT NULL,
        status ENUM('active','revoked') NOT NULL DEFAULT 'active',
        valid_from DATETIME NULL DEFAULT NULL,
        valid_until DATETIME NULL DEFAULT NULL,
        granted_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
        revoked_at DATETIME NULL DEFAULT NULL,
        notes TEXT NULL,
        INDEX idx_ap_user (access_point_id, user_id),
        INDEX idx_user_status (user_id, status),
        INDEX idx_ap_status (access_point_id, status)
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4",
];

echo "Running Smart Lock V2 migration...\n";

$success = 0;
$errors = 0;

foreach ($queries as $i => $sql) {
    $num = $i + 1;
    if ($conn->query($sql)) {
        echo "  [{$num}/" . count($queries) . "] OK\n";
        $success++;
    } else {
        $err = $conn->error;
        // Skip "duplicate column" errors (migration already ran partially)
        if (strpos($err, 'Duplicate column') !== false || strpos($err, 'already exists') !== false) {
            echo "  [{$num}/" . count($queries) . "] SKIPPED (already exists)\n";
            $success++;
        } else {
            echo "  [{$num}/" . count($queries) . "] ERROR: {$err}\n";
            $errors++;
        }
    }
}

echo "\nDone. Success: {$success}, Errors: {$errors}\n";

$conn->close();
