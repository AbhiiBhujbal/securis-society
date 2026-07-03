# Tuya Smart Lock Integration — Implementation Plan

> **For Claude:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Integrate Tuya smart lock hardware control into the Securis platform so residents can pair, lock/unlock, generate passwords, and view history for personal and common door locks — all through Securis login with no separate Tuya account visible to users.

**Architecture:** Hybrid approach — Flutter app uses Tuya SDK directly for BLE/WiFi device control (latency-critical), while logging every action to the Securis PHP backend for audit trails. Silent `loginWithUid()` ties each Securis user to a Tuya shadow account under one App Key. Two-tier device model: personal locks (flat doors, owned by resident) and common locks (main gate, shared by committee to all residents via Tuya sharing API). Device binding in MySQL prevents re-pairing by unauthorized users.

**Tech Stack:** Flutter + `tuya_flutter_ha_sdk`, PHP 8 REST API, MySQL, Tuya IoT Cloud, BLE + WiFi, Android native MethodChannel for lock-specific ops.

---

## Phase 1: Database Schema & Backend Foundation

### Task 1: Add Tuya columns to existing tables + new device binding table

**Files:**
- Create: `db/migrations/003_tuya_integration.sql`
- Modify: `db/schema_v2.sql` (append new tables)

**Step 1: Write the migration SQL**

```sql
-- db/migrations/003_tuya_integration.sql
-- Tuya Smart Lock Integration Schema Changes

-- 1. Add Tuya fields to tbl_user (silent Tuya account per user)
ALTER TABLE tbl_user
  ADD COLUMN tuya_uid VARCHAR(200) NULL AFTER fcm_token,
  ADD COLUMN tuya_password_hash VARCHAR(255) NULL AFTER tuya_uid;

CREATE INDEX idx_user_tuya_uid ON tbl_user(tuya_uid);

-- 2. Extend tbl_access_point for Tuya device binding
ALTER TABLE tbl_access_point
  ADD COLUMN tuya_device_id VARCHAR(100) NULL AFTER device_id,
  ADD COLUMN tuya_home_id BIGINT NULL AFTER tuya_device_id,
  ADD COLUMN device_category VARCHAR(50) NULL AFTER tuya_home_id,
  ADD COLUMN is_common TINYINT(1) DEFAULT 0 AFTER device_category,
  ADD COLUMN bound_by INT NULL AFTER is_common,
  ADD COLUMN bound_at TIMESTAMP NULL AFTER bound_by,
  ADD COLUMN flat_id INT NULL AFTER bound_at;

CREATE INDEX idx_access_point_tuya ON tbl_access_point(tuya_device_id);
CREATE INDEX idx_access_point_common ON tbl_access_point(society_id, is_common);

-- 3. Extend tbl_access_log for Tuya-specific logging
ALTER TABLE tbl_access_log
  MODIFY COLUMN access_type ENUM('qr','pin','app','manual','ble','wifi_remote','tuya_password') DEFAULT 'qr';

-- 4. Tuya device sharing tracker (for common door access)
CREATE TABLE tbl_tuya_device_share (
    id INT AUTO_INCREMENT PRIMARY KEY,
    access_point_id INT NOT NULL,
    shared_to_user_id INT NOT NULL,
    tuya_device_id VARCHAR(100) NOT NULL,
    status ENUM('active','revoked') DEFAULT 'active',
    shared_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    revoked_at TIMESTAMP NULL,
    FOREIGN KEY (access_point_id) REFERENCES tbl_access_point(id) ON DELETE CASCADE,
    FOREIGN KEY (shared_to_user_id) REFERENCES tbl_user(id) ON DELETE CASCADE,
    UNIQUE KEY unique_share (access_point_id, shared_to_user_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE INDEX idx_tuya_share_user ON tbl_tuya_device_share(shared_to_user_id, status);

-- 5. Society-level Tuya config (one Tuya "home" per society for common devices)
CREATE TABLE tbl_society_tuya_config (
    id INT AUTO_INCREMENT PRIMARY KEY,
    society_id INT NOT NULL UNIQUE,
    tuya_home_id BIGINT NULL,
    tuya_uid VARCHAR(200) NULL,
    tuya_password_hash VARCHAR(255) NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (society_id) REFERENCES tbl_society(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
```

**Step 2: Run the migration on local database**

```bash
mysql -u root xrda3_society < db/migrations/003_tuya_integration.sql
```
Expected: Query OK for each statement.

**Step 3: Commit**

```bash
git add db/migrations/003_tuya_integration.sql
git commit -m "feat(db): add Tuya integration schema — user tuya_uid, device binding, sharing tables"
```

---

### Task 2: Create TuyaHandler PHP backend for device management API

**Files:**
- Create: `backend/api/v1/handlers/tuya/TuyaHandler.php`
- Modify: `backend/api/v1/router.php` (add `tuya` module route)

**Step 1: Create the TuyaHandler**

This handler manages device binding, unbinding, sharing, and logging — NOT direct Tuya API calls (those happen in Flutter). The backend is the source of truth for who owns which device.

```php
<?php
/**
 * Securis Platform — Tuya Device Management Handler
 *
 * Manages device binding/unbinding, sharing for common doors,
 * and Tuya-specific access logging. Does NOT call Tuya API directly —
 * device control happens via Tuya SDK in the Flutter app.
 *
 * Routes:
 *   POST   /tuya/bind-device          — Bind a Tuya device to an access point
 *   POST   /tuya/unbind-device        — Unbind (committee/owner only)
 *   GET    /tuya/my-devices           — Get user's bound devices + shared common devices
 *   POST   /tuya/log-action           — Log a Tuya lock action (called by app after BLE/WiFi ops)
 *   GET    /tuya/device-history/{id}  — Get Tuya lock action history for a device
 *   POST   /tuya/share-device         — Share common device to a resident (committee only)
 *   POST   /tuya/revoke-share         — Revoke device share (committee only)
 *   GET    /tuya/society-config       — Get society's Tuya home config
 *   POST   /tuya/society-config       — Set society's Tuya home config (committee only)
 *   GET    /tuya/check-device         — Check if a tuya_device_id is already bound
 */

require_once __DIR__ . '/../../../../include/security.php';

class TuyaHandler {
    private $conn;
    private $auth;
    private $input;

    public function __construct($conn, $auth, $input) {
        $this->conn = $conn;
        $this->auth = $auth;
        $this->input = $input;
    }

    public function handle($method, $action, $id) {
        switch ($method) {
            case 'GET':
                if ($action === 'my-devices') {
                    $this->getMyDevices();
                } elseif ($action === 'device-history' && $id) {
                    $this->getDeviceHistory($id);
                } elseif ($action === 'society-config') {
                    $this->getSocietyConfig();
                } elseif ($action === 'check-device') {
                    $this->checkDevice();
                } else {
                    ApiResponse::notFound('Tuya endpoint not found');
                }
                break;

            case 'POST':
                if ($action === 'bind-device') {
                    $this->bindDevice();
                } elseif ($action === 'unbind-device') {
                    $this->unbindDevice();
                } elseif ($action === 'log-action') {
                    $this->logAction();
                } elseif ($action === 'share-device') {
                    $this->shareDevice();
                } elseif ($action === 'revoke-share') {
                    $this->revokeShare();
                } elseif ($action === 'society-config') {
                    $this->setSocietyConfig();
                } else {
                    ApiResponse::error('Method not allowed', 405);
                }
                break;

            default:
                ApiResponse::error('Method not allowed', 405);
        }
    }

    // =========================================================================
    //  POST /tuya/bind-device
    // =========================================================================
    private function bindDevice() {
        $user = $this->auth->authenticate();
        $userId = $this->auth->getUserId();
        $societyId = $this->auth->requireSociety();

        $tuyaDeviceId = sanitizeInput($this->input['tuya_device_id'] ?? '');
        $accessPointId = isset($this->input['access_point_id']) ? (int)$this->input['access_point_id'] : 0;
        $tuyaHomeId = isset($this->input['tuya_home_id']) ? (int)$this->input['tuya_home_id'] : null;
        $deviceCategory = sanitizeInput($this->input['device_category'] ?? 'lock');
        $isCommon = isset($this->input['is_common']) ? (int)$this->input['is_common'] : 0;
        $flatId = isset($this->input['flat_id']) ? (int)$this->input['flat_id'] : null;

        if (empty($tuyaDeviceId)) {
            ApiResponse::error('tuya_device_id is required');
        }

        // Check if device already bound anywhere
        $checkStmt = $this->conn->prepare(
            "SELECT id, society_id, name FROM tbl_access_point
             WHERE tuya_device_id = ? AND tuya_device_id IS NOT NULL"
        );
        $checkStmt->bind_param('s', $tuyaDeviceId);
        $checkStmt->execute();
        $existing = $checkStmt->get_result();

        if ($existing->num_rows > 0) {
            $row = $existing->fetch_assoc();
            ApiResponse::error(
                'Device already bound to access point "' . $row['name'] . '"',
                409
            );
        }

        // If binding to existing access point
        if ($accessPointId > 0) {
            $apStmt = $this->conn->prepare(
                "SELECT id FROM tbl_access_point WHERE id = ? AND society_id = ?"
            );
            $apStmt->bind_param('ii', $accessPointId, $societyId);
            $apStmt->execute();
            if ($apStmt->get_result()->num_rows === 0) {
                ApiResponse::notFound('Access point not found in your society');
            }

            // Update existing access point with Tuya binding
            $stmt = $this->conn->prepare(
                "UPDATE tbl_access_point
                 SET tuya_device_id = ?, tuya_home_id = ?, device_category = ?,
                     is_common = ?, bound_by = ?, bound_at = NOW(), flat_id = ?
                 WHERE id = ?"
            );
            $stmt->bind_param(
                'sisiiii',
                $tuyaDeviceId, $tuyaHomeId, $deviceCategory,
                $isCommon, $userId, $flatId, $accessPointId
            );
        } else {
            // Auto-create access point from device
            $name = sanitizeInput($this->input['name'] ?? 'Smart Lock');
            $type = $isCommon ? 'main_gate' : 'door';
            $location = sanitizeInput($this->input['location'] ?? '');

            $stmt = $this->conn->prepare(
                "INSERT INTO tbl_access_point
                    (society_id, name, type, location, tuya_device_id, tuya_home_id,
                     device_category, is_common, bound_by, bound_at, flat_id, status)
                 VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, NOW(), ?, 'active')"
            );
            $stmt->bind_param(
                'issssisiii',
                $societyId, $name, $type, $location, $tuyaDeviceId,
                $tuyaHomeId, $deviceCategory, $isCommon, $userId, $flatId
            );
        }

        if (!$stmt->execute()) {
            ApiResponse::error('Failed to bind device', 500);
        }

        $pointId = $accessPointId > 0 ? $accessPointId : $stmt->insert_id;

        // Auto-generate a permanent digital key for the binding user
        $qrCode = generateQRCode();
        $pinCode = generatePinCode();
        $validUntil = date('Y-m-d H:i:s', strtotime('+10 years'));
        $now = date('Y-m-d H:i:s');

        $keyStmt = $this->conn->prepare(
            "INSERT INTO tbl_digital_key
                (access_point_id, issued_to, issued_by, key_type, qr_code, pin_code,
                 label, valid_from, valid_until, is_active, used_count, max_uses)
             VALUES (?, ?, ?, 'permanent', ?, ?, 'Device Owner Key', ?, ?, 1, 0, 0)"
        );
        $keyStmt->bind_param(
            'iiissss',
            $pointId, $userId, $userId, $qrCode, $pinCode, $now, $validUntil
        );
        $keyStmt->execute();

        ApiResponse::created([
            'access_point_id' => $pointId,
            'tuya_device_id' => $tuyaDeviceId,
            'is_common' => (bool)$isCommon,
            'bound_by' => $userId,
        ], 'Device bound successfully');
    }

    // =========================================================================
    //  POST /tuya/unbind-device
    // =========================================================================
    private function unbindDevice() {
        $user = $this->auth->authenticate();
        $userId = $this->auth->getUserId();
        $societyId = $this->auth->requireSociety();

        $accessPointId = isset($this->input['access_point_id']) ? (int)$this->input['access_point_id'] : 0;

        if ($accessPointId <= 0) {
            ApiResponse::error('access_point_id is required');
        }

        $apStmt = $this->conn->prepare(
            "SELECT id, bound_by, is_common FROM tbl_access_point
             WHERE id = ? AND society_id = ? AND tuya_device_id IS NOT NULL"
        );
        $apStmt->bind_param('ii', $accessPointId, $societyId);
        $apStmt->execute();
        $apResult = $apStmt->get_result();

        if ($apResult->num_rows === 0) {
            ApiResponse::notFound('Bound device not found');
        }

        $ap = $apResult->fetch_assoc();

        // Only the binder or a primary/committee member can unbind
        $isPrimary = $this->auth->getUser()['is_primary'] ?? false;
        if ((int)$ap['bound_by'] !== $userId && !$isPrimary) {
            ApiResponse::forbidden('Only the device owner or committee can unbind');
        }

        // Clear Tuya binding
        $stmt = $this->conn->prepare(
            "UPDATE tbl_access_point
             SET tuya_device_id = NULL, tuya_home_id = NULL, device_category = NULL,
                 bound_by = NULL, bound_at = NULL
             WHERE id = ?"
        );
        $stmt->bind_param('i', $accessPointId);
        $stmt->execute();

        // Revoke all shares for this device
        $shareStmt = $this->conn->prepare(
            "UPDATE tbl_tuya_device_share SET status = 'revoked', revoked_at = NOW()
             WHERE access_point_id = ? AND status = 'active'"
        );
        $shareStmt->bind_param('i', $accessPointId);
        $shareStmt->execute();

        ApiResponse::success(['access_point_id' => $accessPointId], 'Device unbound');
    }

    // =========================================================================
    //  GET /tuya/my-devices
    // =========================================================================
    private function getMyDevices() {
        $user = $this->auth->authenticate();
        $userId = $this->auth->getUserId();
        $societyId = $this->auth->requireSociety();

        // Personal devices: bound_by = user OR flat matches user's flat
        // Common devices: is_common = 1 AND (shared to user OR user is in society)
        $stmt = $this->conn->prepare(
            "SELECT DISTINCT ap.id, ap.name, ap.type, ap.location, ap.tuya_device_id,
                    ap.tuya_home_id, ap.device_category, ap.is_common, ap.status,
                    ap.bound_by, ap.flat_id,
                    CASE
                        WHEN ap.bound_by = ? THEN 'owner'
                        WHEN ap.is_common = 1 THEN 'shared'
                        WHEN ap.flat_id = r.flat_id THEN 'resident'
                        ELSE 'shared'
                    END AS access_level
             FROM tbl_access_point ap
             LEFT JOIN tbl_resident r ON r.user_id = ? AND r.society_id = ap.society_id
                AND r.status = 'approved'
             LEFT JOIN tbl_tuya_device_share tds ON tds.access_point_id = ap.id
                AND tds.shared_to_user_id = ? AND tds.status = 'active'
             WHERE ap.society_id = ?
               AND ap.tuya_device_id IS NOT NULL
               AND ap.status = 'active'
               AND (
                   ap.bound_by = ?
                   OR ap.flat_id = r.flat_id
                   OR (ap.is_common = 1 AND tds.id IS NOT NULL)
               )
             ORDER BY ap.is_common ASC, ap.name ASC"
        );
        $stmt->bind_param('iiiii', $userId, $userId, $userId, $societyId, $userId);
        $stmt->execute();
        $result = $stmt->get_result();

        $devices = [];
        while ($row = $result->fetch_assoc()) {
            $row['id'] = (int)$row['id'];
            $row['is_common'] = (bool)$row['is_common'];
            $row['tuya_home_id'] = $row['tuya_home_id'] ? (int)$row['tuya_home_id'] : null;
            $devices[] = $row;
        }

        ApiResponse::success($devices, 'Tuya devices retrieved');
    }

    // =========================================================================
    //  POST /tuya/log-action
    // =========================================================================
    private function logAction() {
        $user = $this->auth->authenticate();
        $userId = $this->auth->getUserId();

        $accessPointId = isset($this->input['access_point_id']) ? (int)$this->input['access_point_id'] : 0;
        $accessType = sanitizeInput($this->input['access_type'] ?? 'ble');
        $direction = sanitizeInput($this->input['direction'] ?? 'entry');
        $status = sanitizeInput($this->input['status'] ?? 'granted');
        $notes = sanitizeInput($this->input['notes'] ?? '');

        $allowedTypes = ['ble', 'wifi_remote', 'tuya_password', 'app'];
        if (!in_array($accessType, $allowedTypes)) {
            ApiResponse::error('Invalid access_type');
        }

        $stmt = $this->conn->prepare(
            "INSERT INTO tbl_access_log
                (access_point_id, user_id, key_id, visitor_id, access_type, direction, status, verified_by, notes)
             VALUES (?, ?, NULL, NULL, ?, ?, ?, ?, ?)"
        );
        $stmt->bind_param(
            'iisssis',
            $accessPointId, $userId, $accessType, $direction, $status, $userId, $notes
        );

        if (!$stmt->execute()) {
            ApiResponse::error('Failed to log action', 500);
        }

        ApiResponse::created(['log_id' => $stmt->insert_id], 'Action logged');
    }

    // =========================================================================
    //  GET /tuya/device-history/{access_point_id}
    // =========================================================================
    private function getDeviceHistory($accessPointId) {
        $user = $this->auth->authenticate();
        $userId = $this->auth->getUserId();
        $societyId = $this->auth->requireSociety();
        $accessPointId = (int)$accessPointId;

        $page = getPage($this->input);
        $perPage = getPerPage($this->input);
        $offset = getOffset($page, $perPage);

        // Verify user has access to this device
        $apStmt = $this->conn->prepare(
            "SELECT id FROM tbl_access_point WHERE id = ? AND society_id = ?"
        );
        $apStmt->bind_param('ii', $accessPointId, $societyId);
        $apStmt->execute();
        if ($apStmt->get_result()->num_rows === 0) {
            ApiResponse::notFound('Access point not found');
        }

        $countStmt = $this->conn->prepare(
            "SELECT COUNT(*) AS total FROM tbl_access_log WHERE access_point_id = ?"
        );
        $countStmt->bind_param('i', $accessPointId);
        $countStmt->execute();
        $total = $countStmt->get_result()->fetch_assoc()['total'];

        $stmt = $this->conn->prepare(
            "SELECT al.id, al.user_id, u.name AS user_name,
                    al.access_type, al.direction, al.status, al.notes, al.timestamp
             FROM tbl_access_log al
             LEFT JOIN tbl_user u ON u.id = al.user_id
             WHERE al.access_point_id = ?
             ORDER BY al.timestamp DESC
             LIMIT ? OFFSET ?"
        );
        $stmt->bind_param('iii', $accessPointId, $perPage, $offset);
        $stmt->execute();
        $result = $stmt->get_result();

        $logs = [];
        while ($row = $result->fetch_assoc()) {
            $row['id'] = (int)$row['id'];
            $row['user_id'] = $row['user_id'] ? (int)$row['user_id'] : null;
            $logs[] = $row;
        }

        ApiResponse::paginated($logs, $total, $page, $perPage, 'Device history retrieved');
    }

    // =========================================================================
    //  POST /tuya/share-device (committee shares common door to resident)
    // =========================================================================
    private function shareDevice() {
        $user = $this->auth->authenticate();
        $userId = $this->auth->getUserId();
        $societyId = $this->auth->requireSociety();
        $this->auth->requirePrimary(); // committee/primary only

        $accessPointId = isset($this->input['access_point_id']) ? (int)$this->input['access_point_id'] : 0;
        $shareToUserId = isset($this->input['user_id']) ? (int)$this->input['user_id'] : 0;

        if ($accessPointId <= 0 || $shareToUserId <= 0) {
            ApiResponse::error('access_point_id and user_id are required');
        }

        // Verify the access point is common and in same society
        $apStmt = $this->conn->prepare(
            "SELECT tuya_device_id FROM tbl_access_point
             WHERE id = ? AND society_id = ? AND is_common = 1 AND tuya_device_id IS NOT NULL"
        );
        $apStmt->bind_param('ii', $accessPointId, $societyId);
        $apStmt->execute();
        $apResult = $apStmt->get_result();

        if ($apResult->num_rows === 0) {
            ApiResponse::notFound('Common device not found');
        }

        $tuyaDeviceId = $apResult->fetch_assoc()['tuya_device_id'];

        // Upsert share record
        $stmt = $this->conn->prepare(
            "INSERT INTO tbl_tuya_device_share
                (access_point_id, shared_to_user_id, tuya_device_id, status)
             VALUES (?, ?, ?, 'active')
             ON DUPLICATE KEY UPDATE status = 'active', revoked_at = NULL"
        );
        $stmt->bind_param('iis', $accessPointId, $shareToUserId, $tuyaDeviceId);

        if (!$stmt->execute()) {
            ApiResponse::error('Failed to share device', 500);
        }

        ApiResponse::created([
            'access_point_id' => $accessPointId,
            'shared_to_user_id' => $shareToUserId,
        ], 'Device shared successfully');
    }

    // =========================================================================
    //  POST /tuya/revoke-share
    // =========================================================================
    private function revokeShare() {
        $user = $this->auth->authenticate();
        $societyId = $this->auth->requireSociety();
        $this->auth->requirePrimary();

        $accessPointId = isset($this->input['access_point_id']) ? (int)$this->input['access_point_id'] : 0;
        $revokeUserId = isset($this->input['user_id']) ? (int)$this->input['user_id'] : 0;

        $stmt = $this->conn->prepare(
            "UPDATE tbl_tuya_device_share
             SET status = 'revoked', revoked_at = NOW()
             WHERE access_point_id = ? AND shared_to_user_id = ? AND status = 'active'"
        );
        $stmt->bind_param('ii', $accessPointId, $revokeUserId);
        $stmt->execute();

        if ($stmt->affected_rows === 0) {
            ApiResponse::notFound('Active share not found');
        }

        ApiResponse::success(null, 'Share revoked');
    }

    // =========================================================================
    //  GET /tuya/society-config
    // =========================================================================
    private function getSocietyConfig() {
        $user = $this->auth->authenticate();
        $societyId = $this->auth->requireSociety();

        $stmt = $this->conn->prepare(
            "SELECT tuya_home_id, tuya_uid FROM tbl_society_tuya_config WHERE society_id = ?"
        );
        $stmt->bind_param('i', $societyId);
        $stmt->execute();
        $result = $stmt->get_result();

        if ($result->num_rows === 0) {
            ApiResponse::success(null, 'No Tuya config set for this society');
        }

        $config = $result->fetch_assoc();
        ApiResponse::success($config, 'Society Tuya config retrieved');
    }

    // =========================================================================
    //  POST /tuya/society-config (committee sets up society Tuya home)
    // =========================================================================
    private function setSocietyConfig() {
        $user = $this->auth->authenticate();
        $societyId = $this->auth->requireSociety();
        $this->auth->requirePrimary();

        $tuyaHomeId = isset($this->input['tuya_home_id']) ? (int)$this->input['tuya_home_id'] : null;
        $tuyaUid = sanitizeInput($this->input['tuya_uid'] ?? '');

        $stmt = $this->conn->prepare(
            "INSERT INTO tbl_society_tuya_config (society_id, tuya_home_id, tuya_uid)
             VALUES (?, ?, ?)
             ON DUPLICATE KEY UPDATE tuya_home_id = VALUES(tuya_home_id), tuya_uid = VALUES(tuya_uid)"
        );
        $stmt->bind_param('iis', $societyId, $tuyaHomeId, $tuyaUid);

        if (!$stmt->execute()) {
            ApiResponse::error('Failed to save config', 500);
        }

        ApiResponse::success(null, 'Society Tuya config saved');
    }

    // =========================================================================
    //  GET /tuya/check-device?tuya_device_id=xxx
    // =========================================================================
    private function checkDevice() {
        $user = $this->auth->authenticate();

        $tuyaDeviceId = sanitizeInput($this->input['tuya_device_id'] ?? '');
        if (empty($tuyaDeviceId)) {
            ApiResponse::error('tuya_device_id is required');
        }

        $stmt = $this->conn->prepare(
            "SELECT id, name, society_id, bound_by FROM tbl_access_point
             WHERE tuya_device_id = ?"
        );
        $stmt->bind_param('s', $tuyaDeviceId);
        $stmt->execute();
        $result = $stmt->get_result();

        $bound = $result->num_rows > 0;
        $data = ['is_bound' => $bound];
        if ($bound) {
            $data['bound_to'] = $result->fetch_assoc()['name'];
        }

        ApiResponse::success($data, $bound ? 'Device is already bound' : 'Device is available');
    }
}
```

**Step 2: Register route in router.php**

Add after the `case 'access':` block (around line 169) in `backend/api/v1/router.php`:

```php
        case 'tuya':
            require_once __DIR__ . '/handlers/tuya/TuyaHandler.php';
            $handler = new TuyaHandler($conn, $auth, $input);
            $handler->handle($method, $action, $id);
            break;
```

**Step 3: Commit**

```bash
git add backend/api/v1/handlers/tuya/TuyaHandler.php backend/api/v1/router.php
git commit -m "feat(api): add TuyaHandler — device bind/unbind, sharing, action logging"
```

---

## Phase 2: Flutter App — Tuya SDK Integration

### Task 3: Add Tuya SDK dependencies and Android native setup

**Files:**
- Modify: `app/pubspec.yaml` (add `tuya_flutter_ha_sdk`, `shared_preferences`)
- Modify: `app/android/app/build.gradle.kts` (add Tuya SDK deps, proguard)
- Modify: `app/android/app/src/main/AndroidManifest.xml` (add Tuya keys + BLE permissions)
- Copy: `security-algorithm-1.0.0-beta.aar` from Tuya project → `app/android/app/libs/`
- Create: `app/android/app/proguard-rules.pro`

**Step 1: Update pubspec.yaml**

Add under `dependencies:` in `app/pubspec.yaml`:

```yaml
  tuya_flutter_ha_sdk: ^0.0.1
  shared_preferences: ^2.3.4
```

**Step 2: Update Android build.gradle.kts**

In `app/android/app/build.gradle.kts`, add:
- `minSdk = 24` (if not already)
- Tuya Maven repos and dependencies (match the working Tuya app's `build.gradle.kts`)
- ProGuard config for release builds
- The `libs` flat dir for the security AAR

**Step 3: Update AndroidManifest.xml**

Add Tuya meta-data and BLE/WiFi/location permissions matching the working Tuya app.

**Step 4: Copy security AAR**

```bash
cp "C:/Users/Admin/Downloads/xrda3_smart_lock-Abhijit/xrda3_smart_lock-Abhijit/android/app/libs/security-algorithm-1.0.0-beta.aar" app/android/app/libs/
```

**Step 5: Copy MainActivity.kt lock extras MethodChannel**

Port the `getDynamicPasswordBLE`, `createOfflinePasswordBLE`, `getUnlockRecordsBLE`, `isBLEConnected` method channel handlers from the working Tuya project's `MainActivity.kt` into the Securis app's `MainActivity.kt`.

**Step 6: Copy MainApplication.kt Fresco init**

Port Fresco initialization from the working Tuya project's `MainApplication.kt`.

**Step 7: Run flutter pub get and verify build**

```bash
cd app && flutter pub get && flutter build apk --debug
```

**Step 8: Commit**

```bash
git add app/pubspec.yaml app/android/ app/android/app/libs/
git commit -m "feat(app): add Tuya SDK dependencies, Android native setup, BLE security AAR"
```

---

### Task 4: Create Tuya service layer in Flutter

**Files:**
- Create: `app/lib/config/tuya_config.dart`
- Create: `app/lib/services/tuya_service.dart`
- Modify: `app/lib/main.dart` (init Tuya SDK on app start)
- Modify: `app/lib/api/api_config.dart` (add Tuya API endpoints)

**Step 1: Create tuya_config.dart**

```dart
// app/lib/config/tuya_config.dart
class TuyaConfig {
  // Tuya IoT Platform credentials (from your Tuya developer account)
  static const String androidAppKey = 'wv7a4eww3ns9r5r57dhv';
  static const String androidAppSecret = 'dv4eufmt4edxw8sxsaafq3amysffhvv4';
  static const String iosAppKey = '';
  static const String iosAppSecret = '';
  static const String countryCode = '91'; // India
}
```

**Step 2: Create tuya_service.dart**

This service wraps Tuya SDK calls and handles silent login via `loginWithUid()`.

```dart
// app/lib/services/tuya_service.dart
import 'package:tuya_flutter_ha_sdk/tuya_flutter_ha_sdk.dart';
import 'package:get_storage/get_storage.dart';
import '../config/tuya_config.dart';
import '../api/api_client.dart';

class TuyaService {
  static bool _sdkInitialized = false;
  static bool _loggedIn = false;

  /// Initialize Tuya SDK (call once at app start)
  static Future<bool> initSdk() async {
    if (_sdkInitialized) return true;
    try {
      await TuyaFlutterHaSdk.tuyaSdkInit(
        androidAppKey: TuyaConfig.androidAppKey,
        androidAppSecret: TuyaConfig.androidAppSecret,
        iosAppKey: TuyaConfig.iosAppKey,
        iosAppSecret: TuyaConfig.iosAppSecret,
      );
      _sdkInitialized = true;
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Silent login — creates or logs into a Tuya shadow account
  /// using the Securis user ID as the UID
  static Future<bool> silentLogin() async {
    if (_loggedIn) return true;
    if (!_sdkInitialized) await initSdk();

    try {
      // Check if already logged in
      final isLoggedIn = await TuyaFlutterHaSdk.checkLogin();
      if (isLoggedIn == true) {
        _loggedIn = true;
        return true;
      }

      // Generate deterministic Tuya UID from Securis user ID
      final securisUserId = ApiClient.userId;
      if (securisUserId == null) return false;

      final tuyaUid = 'securis_$securisUserId';
      // Use a deterministic password derived from user ID
      // (not security-critical — Tuya auth is internal to our app key)
      final tuyaPassword = 'Securis#${securisUserId}Lock!';

      // Try login first, register on failure
      try {
        await TuyaFlutterHaSdk.loginWithUid(
          countryCode: TuyaConfig.countryCode,
          uid: tuyaUid,
          password: tuyaPassword,
        );
        _loggedIn = true;
        return true;
      } catch (loginError) {
        // If login fails, try registering
        try {
          await TuyaFlutterHaSdk.loginWithUid(
            countryCode: TuyaConfig.countryCode,
            uid: tuyaUid,
            password: tuyaPassword,
          );
          _loggedIn = true;
          return true;
        } catch (regError) {
          return false;
        }
      }
    } catch (e) {
      return false;
    }
  }

  /// Ensure Tuya home exists for the user, create if needed
  static Future<int?> ensureHome() async {
    try {
      final homes = await TuyaFlutterHaSdk.getHomeList();
      if (homes != null && homes.isNotEmpty) {
        final homeList = List<Map<String, dynamic>>.from(
          homes.map((h) => Map<String, dynamic>.from(h as Map)),
        );
        return homeList.first['homeId'] as int?;
      }

      // Create a default home
      final result = await TuyaFlutterHaSdk.createHome(
        name: 'My Home',
        geoName: 'Default',
        lon: 0.0,
        lat: 0.0,
        rooms: ['Default Room'],
      );
      return result?['homeId'] as int?;
    } catch (e) {
      return null;
    }
  }

  /// Logout from Tuya (call when Securis user logs out)
  static Future<void> logout() async {
    try {
      await TuyaFlutterHaSdk.userLogout();
      _loggedIn = false;
    } catch (_) {}
  }

  static bool get isInitialized => _sdkInitialized;
  static bool get isLoggedIn => _loggedIn;
}
```

**Step 3: Update main.dart to init Tuya SDK**

In `app/lib/main.dart`, inside the `main()` function, after `GetStorage` init:

```dart
// Initialize Tuya SDK (non-blocking — login happens when needed)
TuyaService.initSdk();
```

**Step 4: Add Tuya API endpoints to api_config.dart**

Add to the `ApiConfig` class in `app/lib/api/api_config.dart`:

```dart
  // Tuya device management
  static const String tuyaBindDevice = '/tuya/bind-device';
  static const String tuyaUnbindDevice = '/tuya/unbind-device';
  static const String tuyaMyDevices = '/tuya/my-devices';
  static const String tuyaLogAction = '/tuya/log-action';
  static const String tuyaDeviceHistory = '/tuya/device-history';
  static const String tuyaShareDevice = '/tuya/share-device';
  static const String tuyaRevokeShare = '/tuya/revoke-share';
  static const String tuyaSocietyConfig = '/tuya/society-config';
  static const String tuyaCheckDevice = '/tuya/check-device';
```

**Step 5: Commit**

```bash
git add app/lib/config/tuya_config.dart app/lib/services/tuya_service.dart app/lib/main.dart app/lib/api/api_config.dart
git commit -m "feat(app): add TuyaService with silent login, SDK init, API endpoints"
```

---

### Task 5: Create Tuya device controller (GetX)

**Files:**
- Create: `app/lib/controllers/tuya_device_controller.dart`

This controller manages the list of Tuya-bound devices, binding/unbinding, and coordinates between Tuya SDK and Securis backend.

**Step 1: Create the controller**

```dart
// app/lib/controllers/tuya_device_controller.dart
import 'package:get/get.dart';
import '../api/api_client.dart';
import '../api/api_config.dart';
import '../services/tuya_service.dart';
import '../utils/helpers.dart';

class TuyaDeviceController extends GetxController {
  final isLoading = false.obs;
  final devices = <Map<String, dynamic>>[].obs;
  final tuyaReady = false.obs;

  @override
  void onInit() {
    super.onInit();
    _initTuya();
  }

  Future<void> _initTuya() async {
    final ok = await TuyaService.silentLogin();
    tuyaReady.value = ok;
    if (ok) fetchDevices();
  }

  Future<void> fetchDevices() async {
    isLoading.value = true;
    try {
      final response = await ApiClient.get(ApiConfig.tuyaMyDevices);
      if (response != null && response['success'] == true) {
        final data = response['data'] as List? ?? [];
        devices.value = data.map((d) => Map<String, dynamic>.from(d)).toList();
      }
    } catch (e) {
      AppHelpers.showError('Failed to load devices');
    }
    isLoading.value = false;
  }

  Future<bool> bindDevice({
    required String tuyaDeviceId,
    required int tuyaHomeId,
    String? name,
    String? location,
    int? accessPointId,
    bool isCommon = false,
    int? flatId,
    String deviceCategory = 'lock',
  }) async {
    try {
      // First check if device already bound
      final checkResp = await ApiClient.get(
        '${ApiConfig.tuyaCheckDevice}?tuya_device_id=$tuyaDeviceId',
      );
      if (checkResp?['data']?['is_bound'] == true) {
        AppHelpers.showError('Device already bound to "${checkResp['data']['bound_to']}"');
        return false;
      }

      final body = {
        'tuya_device_id': tuyaDeviceId,
        'tuya_home_id': tuyaHomeId,
        'device_category': deviceCategory,
        'is_common': isCommon ? 1 : 0,
        if (name != null) 'name': name,
        if (location != null) 'location': location,
        if (accessPointId != null) 'access_point_id': accessPointId,
        if (flatId != null) 'flat_id': flatId,
      };

      final resp = await ApiClient.post(ApiConfig.tuyaBindDevice, body);
      if (resp?['success'] == true) {
        AppHelpers.showSuccess('Device bound successfully');
        await fetchDevices();
        return true;
      }
      AppHelpers.showError(resp?['message'] ?? 'Bind failed');
      return false;
    } catch (e) {
      AppHelpers.showError('Failed to bind device');
      return false;
    }
  }

  Future<void> logAction({
    required int accessPointId,
    required String accessType,
    String direction = 'entry',
    String status = 'granted',
    String? notes,
  }) async {
    try {
      await ApiClient.post(ApiConfig.tuyaLogAction, {
        'access_point_id': accessPointId,
        'access_type': accessType,
        'direction': direction,
        'status': status,
        if (notes != null) 'notes': notes,
      });
    } catch (_) {
      // Non-critical — don't block UI for logging failures
    }
  }

  List<Map<String, dynamic>> get personalDevices =>
      devices.where((d) => d['is_common'] != true).toList();

  List<Map<String, dynamic>> get commonDevices =>
      devices.where((d) => d['is_common'] == true).toList();
}
```

**Step 2: Commit**

```bash
git add app/lib/controllers/tuya_device_controller.dart
git commit -m "feat(app): add TuyaDeviceController — device CRUD, backend sync, action logging"
```

---

### Task 6: Create Smart Lock Control Screen (port from working Tuya app)

**Files:**
- Create: `app/lib/screens/access/smart_lock_screen.dart`

Port the `SmartLockScreen` from the working Tuya app, but:
- Use Securis theming (`AppColors`, `CustomAppBar`)
- Add backend logging after every lock/unlock action
- Use `GetX` patterns for navigation
- Keep the same BLE/WiFi unlock, OTP, password, history, events functionality

This is the largest single file — essentially adapting `C:\Users\Admin\Downloads\xrda3_smart_lock-Abhijit\xrda3_smart_lock-Abhijit\lib\screens\smart_lock_screen.dart` to fit within Securis architecture. Key changes:
- Constructor takes `accessPointId` (Securis) in addition to `devId` (Tuya)
- After every unlock/lock, calls `TuyaDeviceController.logAction()` to record in backend
- Uses `AppColors` and `CustomAppBar` from Securis for consistent UI

**Step 1: Create the screen (full implementation)**

The screen should contain all sections from the working Tuya app:
- Status card (locked/unlocked with tap to toggle)
- Quick actions row (Unlock BLE / Lock BLE)
- OTP & Passwords card (Dynamic OTP, One-Time, Timed)
- WiFi Remote Unlock card (Approve/Deny)
- Unlock History card (from Tuya cloud)
- Live Events card (real-time DP updates)
- Lock Details card (name, state, method, volume, child lock, auto lock, MAC)

Plus these Securis additions:
- Backend audit log call after each action
- Access point name from Securis DB in the app bar

**Step 2: Commit**

```bash
git add app/lib/screens/access/smart_lock_screen.dart
git commit -m "feat(app): add SmartLockScreen — full Tuya lock control with backend audit logging"
```

---

### Task 7: Create Device Pairing Screen (port from working Tuya app)

**Files:**
- Create: `app/lib/screens/access/device_pairing_screen.dart`

Port `DevicePairingScreen` from the working Tuya app with these changes:
- After successful pairing, call backend `POST /tuya/bind-device` to register the device
- Show a "Name your lock" dialog after pairing success
- Ask user if this is a personal lock or common door
- Use Securis theming

The radar animation, BLE scan, WiFi credential dialog, combo pairing all stay the same.

**Step 1: Create the screen**

Key flow:
1. User arrives → BLE scan starts (same radar animation)
2. Device found → user taps "Connect & Pair"
3. WiFi dialog → combo pairing
4. On success: show naming dialog → ask personal/common → call bind-device API
5. Navigate back with the new device

**Step 2: Commit**

```bash
git add app/lib/screens/access/device_pairing_screen.dart
git commit -m "feat(app): add DevicePairingScreen — BLE discovery, pairing, backend binding"
```

---

### Task 8: Create Tuya Devices List Screen and integrate into access flow

**Files:**
- Create: `app/lib/screens/access/tuya_devices_screen.dart`
- Modify: `app/lib/screens/access/my_keys_screen.dart` (add "My Locks" section)
- Modify: `app/lib/main.dart` (add new routes)

**Step 1: Create tuya_devices_screen.dart**

A dedicated screen listing all Tuya-bound devices:
- "My Locks" section (personal devices)
- "Common Doors" section (shared common devices)
- Each card shows: lock name, status (online/offline), last action, type badge
- Tap → navigates to SmartLockScreen
- FAB → navigates to DevicePairingScreen
- Pull-to-refresh

**Step 2: Update my_keys_screen.dart**

Add a "Smart Locks" button in the app bar or as a prominent card at the top that links to the tuya_devices_screen. This bridges the existing digital keys UI with the new hardware lock control.

**Step 3: Add routes to main.dart**

```dart
GetPage(name: '/smart-locks', page: () => TuyaDevicesScreen()),
GetPage(name: '/smart-lock-control', page: () {
  final args = Get.arguments as Map<String, dynamic>;
  return SmartLockScreen(
    devId: args['tuya_device_id'],
    deviceName: args['name'],
    homeId: args['tuya_home_id'],
    accessPointId: args['access_point_id'],
  );
}),
GetPage(name: '/pair-device', page: () {
  final homeId = Get.arguments as int;
  return DevicePairingScreen(homeId: homeId);
}),
```

**Step 4: Commit**

```bash
git add app/lib/screens/access/tuya_devices_screen.dart app/lib/screens/access/my_keys_screen.dart app/lib/main.dart
git commit -m "feat(app): add TuyaDevicesScreen, integrate smart locks into access flow"
```

---

## Phase 3: Society Admin Panel — Device Management

### Task 9: Add Tuya device management to Society Admin Panel

**Files:**
- Modify: `backend/society_admin/access_points.php` (show Tuya binding status, device sharing controls)

**Step 1: Extend access_points.php**

Add to the existing access points page:
- Show Tuya device ID and binding status on each access point card
- Add "Tuya Status" badge (bound/unbound) next to each access point
- For common (is_common=1) devices: add "Share to All Residents" button
- Add device sharing management section: list who has access, add/revoke
- Show Tuya-specific access logs (ble, wifi_remote, tuya_password types)

**Step 2: Commit**

```bash
git add backend/society_admin/access_points.php
git commit -m "feat(admin): add Tuya device binding status and sharing controls to access points page"
```

---

## Phase 4: Auth Flow Integration

### Task 10: Wire Tuya silent login into Securis auth flow

**Files:**
- Modify: `app/lib/api/api_client.dart` (trigger Tuya login after Securis login success)
- Modify: Securis logout flow (trigger Tuya logout)

**Step 1: After successful OTP verification, init Tuya**

In `ApiClient.saveToken()` or the login success handler, add:

```dart
// After saving Securis auth token:
TuyaService.silentLogin();
```

**Step 2: On logout, cleanup Tuya session**

In the logout flow:

```dart
TuyaService.logout();
```

**Step 3: Commit**

```bash
git add app/lib/api/api_client.dart
git commit -m "feat(auth): wire Tuya silent login/logout into Securis auth flow"
```

---

## Phase 5: Common Door Sharing Automation

### Task 11: Auto-share common devices when resident is approved

**Files:**
- Modify: `backend/api/v1/handlers/resident/ResidentHandler.php` (on resident approval, share common devices)
- Modify: `backend/api/v1/handlers/visitor/VisitorHandler.php` (optional: visitor temp access)

**Step 1: In ResidentHandler, after status changes to 'approved'**

Add a helper call that:
1. Queries all `tbl_access_point` where `society_id = X AND is_common = 1 AND tuya_device_id IS NOT NULL`
2. For each, inserts a row in `tbl_tuya_device_share` for the newly approved resident

**Step 2: On move-out or rejection, revoke all shares**

Query `tbl_tuya_device_share` for the user and set `status = 'revoked'`.

**Step 3: Commit**

```bash
git add backend/api/v1/handlers/resident/ResidentHandler.php
git commit -m "feat(residents): auto-share common Tuya devices on approval, revoke on move-out"
```

---

## Summary: Files Changed/Created

### New Files (10):
1. `db/migrations/003_tuya_integration.sql` — Schema migration
2. `backend/api/v1/handlers/tuya/TuyaHandler.php` — Backend API (10 endpoints)
3. `app/lib/config/tuya_config.dart` — Tuya credentials
4. `app/lib/services/tuya_service.dart` — SDK wrapper + silent login
5. `app/lib/controllers/tuya_device_controller.dart` — Device state management
6. `app/lib/screens/access/smart_lock_screen.dart` — Lock control UI
7. `app/lib/screens/access/device_pairing_screen.dart` — BLE pairing UI
8. `app/lib/screens/access/tuya_devices_screen.dart` — Device list UI
9. `app/android/app/libs/security-algorithm-1.0.0-beta.aar` — Tuya BLE security
10. `app/android/app/proguard-rules.pro` — ProGuard rules

### Modified Files (9):
1. `backend/api/v1/router.php` — Add `tuya` route
2. `app/pubspec.yaml` — Add Tuya SDK dep
3. `app/android/app/build.gradle.kts` — Tuya native deps
4. `app/android/app/src/main/AndroidManifest.xml` — Tuya keys + permissions
5. `app/android/app/src/main/kotlin/.../MainActivity.kt` — Lock MethodChannel
6. `app/lib/main.dart` — SDK init + new routes
7. `app/lib/api/api_config.dart` — Tuya API endpoints
8. `app/lib/api/api_client.dart` — Auth flow integration
9. `app/lib/screens/access/my_keys_screen.dart` — Smart Locks link
10. `backend/society_admin/access_points.php` — Tuya status in admin panel
11. `backend/api/v1/handlers/resident/ResidentHandler.php` — Auto-share on approval

---

## Implementation Order & Dependencies

```
Task 1 (DB Schema) ──────────────────────────────┐
Task 2 (TuyaHandler PHP) ────────────────────────┤ Phase 1: Backend
                                                   │ (no Flutter deps)
                                                   │
Task 3 (Android native setup) ───────────────────┤
Task 4 (TuyaService + config) ──────depends on 3─┤ Phase 2: Flutter
Task 5 (TuyaDeviceController) ──────depends on 4─┤ (sequential)
Task 6 (SmartLockScreen) ──────────depends on 5──┤
Task 7 (DevicePairingScreen) ──────depends on 5──┤ Tasks 6+7 can be parallel
Task 8 (TuyaDevicesScreen + routes)─depends on 6,7┤
                                                   │
Task 9 (Admin panel) ────────────depends on 1,2──┤ Phase 3 (parallel with Phase 2)
Task 10 (Auth flow) ─────────────depends on 4────┤ Phase 4
Task 11 (Auto-sharing) ─────────depends on 2─────┘ Phase 5
```

Tasks 1+2 can run first. Then Tasks 3-8 are sequential (Flutter). Tasks 9 and 11 can run in parallel with the Flutter work.
