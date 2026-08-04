<?php

class ApiAuth {
    private $conn;
    private $user = null;

    public function __construct($conn) {
        $this->conn = $conn;
    }

    public function authenticate() {
        $token = $this->getBearerToken();
        if (!$token) {
            ApiResponse::unauthorized('Authorization token required');
        }

        // ---------- DUMMY TOKEN CHECK ----------
        $decoded = base64_decode($token, true);
        if ($decoded) {
            $data = json_decode($decoded, true);
            if (isset($data['is_dummy']) && $data['is_dummy'] === true) {
                // Return dummy user – all fields needed
                $this->user = [
                    'id'          => $data['user_id'] ?? 1,
                    'phone'       => $data['phone'] ?? '9876543210',
                    'name'        => 'Dummy User',
                    'email'       => 'dummy@securisglobal.com',
                    'avatar'      => null,
                    'firebase_uid'=> null,
                    'fcm_token'   => null,
                    'status'      => 'active',
                    'role'        => 'admin',
                    'society_id'  => 1,
                    'resident_id' => 1,
                    'flat_id'     => 1,
                    'resident_type'=> 'owner',
                    'is_primary'  => true,
                    'is_guard'    => false
                ];
                return $this->user;
            }
        }


        // ----------------------------------------------------
// Check Admin Token
// ----------------------------------------------------

$adminStmt = $this->conn->prepare("
SELECT
    a.id,
    a.name,
    a.email,
    a.role,
    a.society_id,
    a.status
FROM tbl_admin a
WHERE a.api_token = ?
AND a.status='active'
LIMIT 1
");

$adminStmt->bind_param("s",$token);
$adminStmt->execute();

$adminResult = $adminStmt->get_result();

if($adminResult->num_rows>0){

    $admin=$adminResult->fetch_assoc();

    $admin['resident_id']=null;
    $admin['flat_id']=null;
    $admin['resident_type']='committee';
    $admin['is_primary']=1;
    $admin['is_guard']=0;

    $this->user=$admin;

    return $this->user;
}

// ----------------------------------------------------
// Check Guard Token
// ----------------------------------------------------

$guardStmt = $this->conn->prepare("
SELECT
    g.id,
    g.name,
    g.email,
    g.phone,
    g.society_id,
    g.status
FROM tbl_guard g
WHERE g.auth_token = ?
AND g.status = 'active'
AND (g.token_expires_at IS NULL OR g.token_expires_at > NOW())
LIMIT 1
");

$guardStmt->bind_param("s", $token);
$guardStmt->execute();

$guardResult = $guardStmt->get_result();
$guardStmt = $this->conn->prepare("
SELECT
    g.id,
    g.name,
    g.auth_token,
    g.status,
    g.token_expires_at
FROM tbl_guard g
LIMIT 5
");

$guardStmt->execute();

$result = $guardStmt->get_result();

$data = [];

while($row = $result->fetch_assoc()){
    $data[] = $row;
}


if ($guardResult->num_rows > 0) {

error_log("GUARD TOKEN AUTHENTICATED");

    $guard = $guardResult->fetch_assoc();

    $guard['role'] = 'guard';
    $guard['resident_id'] = null;
    $guard['flat_id'] = null;
    $guard['resident_type'] = null;
    $guard['is_primary'] = 0;
    $guard['is_guard'] = 1;

    $this->user = $guard;

    return $this->user;
}


        // ---------- REAL TOKEN (NO `u.role`, NO `u.society_id`) ----------
        $sql = "SELECT
                    u.id,
                    u.phone,
                    u.name,
                    u.email,
                    u.avatar,
                    u.firebase_uid,
                    u.fcm_token,
                    u.status,
                    COALESCE(r.society_id, 1) as society_id,   
                    r.id as resident_id,
                    r.flat_id,
                    r.resident_type,
                    r.is_primary,
                    r.is_guard
                FROM tbl_user u
                LEFT JOIN tbl_resident r ON r.user_id = u.id AND r.status = 'approved'
                WHERE u.auth_token = ?
                  AND u.status = 'active'
                  AND (u.token_expires_at IS NULL OR u.token_expires_at > NOW())";

        // Debug logs (optional – remove in production)
        error_log("TOKEN = " . $token);

        $test = $this->conn->prepare("
            SELECT id, phone, status, token_expires_at
            FROM tbl_user
            WHERE auth_token = ?
        ");
        if ($test) {
            $test->bind_param("s", $token);
            $test->execute();
            $r = $test->get_result();
            error_log("FOUND = " . $r->num_rows);
            while ($row = $r->fetch_assoc()) {
                error_log(print_r($row, true));
            }
        }

        $stmt = $this->conn->prepare($sql);
        if (!$stmt) {
            ApiResponse::internalError('Database query failed');
        }
        $stmt->bind_param('s', $token);
        $stmt->execute();
        $result = $stmt->get_result();

        if ($result->num_rows === 0) {
            ApiResponse::unauthorized('Invalid or expired token');
        }

        $this->user = $result->fetch_assoc();
        $selectedResidentId = $this->getSelectedResidentId();

if ($selectedResidentId > 0) {

    $stmt = $this->conn->prepare("
        SELECT
            id,
            society_id,
            flat_id,
            resident_type,
            is_primary,
            is_guard
        FROM tbl_resident
        WHERE
            id = ?
            AND user_id = ?
            AND status='approved'
        LIMIT 1
    ");

    $stmt->bind_param(
        "ii",
        $selectedResidentId,
        $this->user['id']
    );

    $stmt->execute();

    $resident = $stmt->get_result()->fetch_assoc();

    if ($resident) {

        $this->user['resident_id'] = $resident['id'];
        $this->user['society_id'] = $resident['society_id'];
        $this->user['flat_id'] = $resident['flat_id'];
        $this->user['resident_type'] = $resident['resident_type'];
        $this->user['is_primary'] = $resident['is_primary'];
        $this->user['is_guard'] = $resident['is_guard'];

    }

}

        // If `role` is missing (it will be), set a default
        if (!isset($this->user['role']) || $this->user['role'] === null) {
            $this->user['role'] = 'resident';
        }

        // Ensure `is_guard` is set (if not in DB)
        if (!isset($this->user['is_guard'])) {
            $this->user['is_guard'] = 0;
        }

        return $this->user;
    }

    // ---------- OPTIONAL AUTH (same changes) ----------
    public function authenticateOptional() {
        $token = $this->getBearerToken();
        if (!$token) return null;

        // Dummy token
        $decoded = base64_decode($token, true);
        if ($decoded) {
            $data = json_decode($decoded, true);
            if (isset($data['is_dummy']) && $data['is_dummy'] === true) {
                $this->user = [
                    'id'          => $data['user_id'] ?? 1,
                    'phone'       => $data['phone'] ?? '9876543210',
                    'name'        => 'Dummy User',
                    'email'       => 'dummy@securisglobal.com',
                    'avatar'      => null,
                    'fcm_token'   => null,
                    'role'        => 'admin',
                    'resident_id' => 1,
                    'society_id'  => 1,
                    'flat_id'     => 1,
                    'resident_type'=> 'owner',
                    'is_primary'  => true,
                    'is_guard'    => false
                ];
                return $this->user;
            }
        }

        $adminStmt = $this->conn->prepare("
SELECT
    a.id,
    a.name,
    a.email,
    a.role,
    a.society_id,
    a.status
FROM tbl_admin a
WHERE a.api_token=?
AND a.status='active'
LIMIT 1
");

$adminStmt->bind_param("s",$token);
$adminStmt->execute();

$adminResult=$adminStmt->get_result();

if($adminResult->num_rows){

    $admin=$adminResult->fetch_assoc();

    $admin['resident_id']=null;
    $admin['flat_id']=null;
    $admin['resident_type']='committee';
    $admin['is_primary']=1;
    $admin['is_guard']=0;

    $this->user=$admin;

    return $this->user;
}

        // Real token (no `u.role`, no `u.society_id`)
        $sql = "
            SELECT
                u.id,
                u.phone,
                u.name,
                u.email,
                u.avatar,
                u.fcm_token,
                r.id as resident_id,
                COALESCE(r.society_id, 1) as society_id,   // ✅ FIXED
                r.flat_id,
                r.resident_type,
                r.is_primary,
                r.is_guard
            FROM tbl_user u
            LEFT JOIN tbl_resident r ON r.user_id = u.id AND r.status = 'approved'
            WHERE u.auth_token = ?
              AND u.status = 'active'
              AND (u.token_expires_at IS NULL OR u.token_expires_at > NOW())
        ";
        $stmt = $this->conn->prepare($sql);
        if (!$stmt) return null;
        $stmt->bind_param('s', $token);
        $stmt->execute();
        $result = $stmt->get_result();

        if ($result->num_rows > 0) {
            $this->user = $result->fetch_assoc();
            $selectedResidentId = $this->getSelectedResidentId();

if ($selectedResidentId > 0) {

    $stmt = $this->conn->prepare("
        SELECT
            id,
            society_id,
            flat_id,
            resident_type,
            is_primary,
            is_guard
        FROM tbl_resident
        WHERE
            id = ?
            AND user_id = ?
            AND status='approved'
        LIMIT 1
    ");

    $stmt->bind_param(
        "ii",
        $selectedResidentId,
        $this->user['id']
    );

    $stmt->execute();

    $resident = $stmt->get_result()->fetch_assoc();

    if ($resident) {

        $this->user['resident_id'] = $resident['id'];
        $this->user['society_id'] = $resident['society_id'];
        $this->user['flat_id'] = $resident['flat_id'];
        $this->user['resident_type'] = $resident['resident_type'];
        $this->user['is_primary'] = $resident['is_primary'];
        $this->user['is_guard'] = $resident['is_guard'];

    }

}
            if (!isset($this->user['role'])) $this->user['role'] = 'resident';
            if (!isset($this->user['is_guard'])) $this->user['is_guard'] = 0;
        }
        return $this->user;
    }

    // ---------- GETTERS ----------
    public function getUser() { return $this->user; }
    public function getUserId() { return $this->user ? (int)$this->user['id'] : null; }
    public function getSocietyId() { return $this->user && $this->user['society_id'] ? (int)$this->user['society_id'] : null; }
    public function getFlatId() { return $this->user && $this->user['flat_id'] ? (int)$this->user['flat_id'] : null; }
    public function getResidentId() { return $this->user && $this->user['resident_id'] ? (int)$this->user['resident_id'] : null; }
    public function isGuard() { return $this->user && ($this->user['role'] === 'guard' || $this->user['is_guard'] == 1); }

    public function requireSociety() {
        if ($this->isGuard()) return 1;
        if (!$this->user || !$this->user['society_id']) {
            ApiResponse::forbidden('You must be part of a society to access this resource');
        }
        return (int)$this->user['society_id'];
    }

    public function requirePrimary() {
        if (!$this->user || !$this->user['is_primary']) {
            ApiResponse::forbidden('Only primary owners can perform this action');
        }
        return true;
    }

    public function setUser($user) { $this->user = $user; }

    private function getBearerToken() {
        $headers = [];
        if (function_exists('getallheaders')) {
            $headers = getallheaders();
        } else {
            foreach ($_SERVER as $key => $value) {
                if (substr($key, 0, 5) === 'HTTP_') {
                    $header = str_replace(' ', '-', ucwords(str_replace('_', ' ', strtolower(substr($key, 5)))));
                    $headers[$header] = $value;
                }
            }
        }
        $authHeader = $headers['Authorization'] ?? $headers['authorization'] ?? '';
        if (preg_match('/Bearer\s+(.+)/i', $authHeader, $matches)) {
            return trim($matches[1]);
        }
        return null;
    }
    private function getSelectedResidentId()
{
    $headers = function_exists('getallheaders')
        ? getallheaders()
        : [];

    return isset($headers['X-Resident-ID'])
        ? (int)$headers['X-Resident-ID']
        : 0;
}
}