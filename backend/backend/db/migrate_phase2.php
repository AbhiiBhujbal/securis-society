<?php
/**
 * Migration: Phase 2 — Feature Enhancements
 * Staff approval, Pet approval, Tenant system, Facility charges, Event approval,
 * Committee meeting RSVP, Package expectations, Move service notification
 *
 * Run once: php migrate_phase2.php
 */

require_once __DIR__ . '/../include/dbconfig.php';

$queries = [

    // ═══ 1. STAFF ENHANCEMENTS ═══

    // Staff approval status
    "ALTER TABLE tbl_domestic_staff ADD COLUMN approval_status ENUM('pending','approved','rejected') NOT NULL DEFAULT 'pending' AFTER status",

    // Police verification
    "ALTER TABLE tbl_domestic_staff ADD COLUMN police_verification_status ENUM('pending','verified','rejected','not_submitted') NOT NULL DEFAULT 'not_submitted' AFTER approval_status",
    "ALTER TABLE tbl_domestic_staff ADD COLUMN police_verification_doc VARCHAR(255) NULL AFTER police_verification_status",

    // Character certificate
    "ALTER TABLE tbl_domestic_staff ADD COLUMN character_certificate VARCHAR(255) NULL AFTER police_verification_doc",

    // Experience & cost
    "ALTER TABLE tbl_domestic_staff ADD COLUMN years_experience INT NULL DEFAULT 0 AFTER character_certificate",
    "ALTER TABLE tbl_domestic_staff ADD COLUMN monthly_cost DECIMAL(10,2) NULL DEFAULT 0 AFTER years_experience",

    // Schedule & categories
    "ALTER TABLE tbl_domestic_staff ADD COLUMN available_schedule TEXT NULL AFTER monthly_cost",
    "ALTER TABLE tbl_domestic_staff ADD COLUMN service_categories VARCHAR(500) NULL AFTER available_schedule",

    // Approved by (committee member)
    "ALTER TABLE tbl_domestic_staff ADD COLUMN approved_by INT NULL AFTER service_categories",

    // Staff assignment approval
    "ALTER TABLE tbl_staff_assignment ADD COLUMN status ENUM('pending','approved','rejected') NOT NULL DEFAULT 'pending' AFTER is_active",
    "ALTER TABLE tbl_staff_assignment ADD COLUMN timing_type ENUM('permanent','scheduled') NOT NULL DEFAULT 'scheduled' AFTER status",
    "ALTER TABLE tbl_staff_assignment ADD COLUMN family_member_name VARCHAR(100) NULL AFTER timing_type",

    // ═══ 2. PET ENHANCEMENTS ═══

    // Approval status
    "ALTER TABLE tbl_pet ADD COLUMN approval_status ENUM('pending','approved','rejected') NOT NULL DEFAULT 'pending' AFTER notes",
    "ALTER TABLE tbl_pet ADD COLUMN approved_by INT NULL AFTER approval_status",

    // Health fields
    "ALTER TABLE tbl_pet ADD COLUMN weight_kg DECIMAL(5,2) NULL AFTER age_years",
    "ALTER TABLE tbl_pet ADD COLUMN last_vaccination_date DATE NULL AFTER vaccination_json",
    "ALTER TABLE tbl_pet ADD COLUMN last_vet_visit DATE NULL AFTER last_vaccination_date",
    "ALTER TABLE tbl_pet ADD COLUMN vet_name VARCHAR(100) NULL AFTER last_vet_visit",
    "ALTER TABLE tbl_pet ADD COLUMN vet_phone VARCHAR(15) NULL AFTER vet_name",

    // ═══ 3. TENANT/RENTER SYSTEM ═══

    // Resident type
    "ALTER TABLE tbl_resident ADD COLUMN resident_type ENUM('owner','tenant') NOT NULL DEFAULT 'owner' AFTER flat_id",
    "ALTER TABLE tbl_resident ADD COLUMN lease_start DATE NULL AFTER resident_type",
    "ALTER TABLE tbl_resident ADD COLUMN lease_end DATE NULL AFTER lease_start",
    "ALTER TABLE tbl_resident ADD COLUMN sponsored_by INT NULL AFTER lease_end",

    // ═══ 4. FACILITY ENHANCEMENTS ═══

    // Charges
    "ALTER TABLE tbl_facility ADD COLUMN daily_charge DECIMAL(10,2) NULL DEFAULT 0 AFTER capacity",
    "ALTER TABLE tbl_facility ADD COLUMN hourly_charge DECIMAL(10,2) NULL DEFAULT 0 AFTER daily_charge",

    // Multi-day booking
    "ALTER TABLE tbl_facility_booking ADD COLUMN booking_date_end DATE NULL AFTER booking_date",
    "ALTER TABLE tbl_facility_booking ADD COLUMN total_charge DECIMAL(10,2) NULL DEFAULT 0 AFTER purpose",

    // ═══ 5. EVENT ENHANCEMENTS ═══

    // Approval flow
    "ALTER TABLE tbl_event ADD COLUMN requires_approval TINYINT(1) NOT NULL DEFAULT 0 AFTER status",
    "ALTER TABLE tbl_event ADD COLUMN approved_by INT NULL AFTER requires_approval",
    "ALTER TABLE tbl_event ADD COLUMN location_type ENUM('society_facility','personal_space') NOT NULL DEFAULT 'personal_space' AFTER approved_by",

    // ═══ 6. COMMITTEE MEETING RSVP ═══

    // Meeting RSVP table
    "CREATE TABLE IF NOT EXISTS tbl_meeting_rsvp (
        id INT AUTO_INCREMENT PRIMARY KEY,
        meeting_id INT NOT NULL,
        user_id INT NOT NULL,
        status ENUM('attending','not_attending','maybe') NOT NULL DEFAULT 'maybe',
        responded_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
        INDEX idx_meeting (meeting_id),
        INDEX idx_user (user_id),
        UNIQUE KEY uk_meeting_user (meeting_id, user_id)
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4",

    // ═══ 7. PACKAGE EXPECTATIONS ═══

    // Expected packages by residents
    "ALTER TABLE tbl_package ADD COLUMN expected_by INT NULL AFTER flat_id",
    "ALTER TABLE tbl_package ADD COLUMN expected_date DATE NULL AFTER expected_by",

    // ═══ 8. MOVE SERVICE PROVIDER ═══

    "ALTER TABLE tbl_move_request ADD COLUMN service_provider_id INT NULL AFTER notes",
    "ALTER TABLE tbl_move_request ADD COLUMN service_provider_notified TINYINT(1) NOT NULL DEFAULT 0 AFTER service_provider_id",
];

echo "Running Phase 2 migration...\n";

// Suppress exceptions for ALTER TABLE errors (duplicate columns)
mysqli_report(MYSQLI_REPORT_OFF);

$success = 0;
$errors = 0;

foreach ($queries as $i => $sql) {
    $num = $i + 1;
    try {
        if (@$conn->query($sql)) {
            echo "  [{$num}/" . count($queries) . "] OK\n";
            $success++;
        } else {
            $err = $conn->error;
            if (strpos($err, 'Duplicate column') !== false || strpos($err, 'already exists') !== false) {
                echo "  [{$num}/" . count($queries) . "] SKIPPED (already exists)\n";
                $success++;
            } else {
                echo "  [{$num}/" . count($queries) . "] ERROR: {$err}\n";
                $errors++;
            }
        }
    } catch (Exception $e) {
        $msg = $e->getMessage();
        if (strpos($msg, 'Duplicate column') !== false || strpos($msg, 'already exists') !== false) {
            echo "  [{$num}/" . count($queries) . "] SKIPPED (already exists)\n";
            $success++;
        } else {
            echo "  [{$num}/" . count($queries) . "] ERROR: {$msg}\n";
            $errors++;
        }
    }
}

echo "\nDone. Success: {$success}, Errors: {$errors}\n";
$conn->close();
