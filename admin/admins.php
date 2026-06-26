<?php
require_once __DIR__ . '/includes/auth_check.php';
require_once __DIR__ . '/../include/dbconfig.php';
require_once __DIR__ . '/../include/security.php';

$pageTitle = 'Admin Users';

// Handle POST
if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $action = $_POST['action'] ?? '';

    if ($action === 'create') {
        $name = trim($_POST['name'] ?? '');
        $email = trim($_POST['email'] ?? '');
        $password = $_POST['password'] ?? '';
        $role = $_POST['role'] ?? 'society_admin';
        $societyId = intval($_POST['society_id'] ?? 0);
        $phone = trim($_POST['phone'] ?? '');

        if (empty($name) || empty($email) || empty($password)) {
            $_SESSION['flash_error'] = 'Name, email, and password are required.';
        } elseif (!validateEmail($email)) {
            $_SESSION['flash_error'] = 'Invalid email address.';
        } elseif (strlen($password) < 5) {
            $_SESSION['flash_error'] = 'Password must be at least 5 characters.';
        } elseif (!in_array($role, ['super_admin', 'society_admin', 'committee_member'])) {
            $_SESSION['flash_error'] = 'Invalid role.';
        } else {
            $checkStmt = $conn->prepare("SELECT id FROM tbl_admin WHERE email = ?");
            $checkStmt->bind_param('s', $email);
            $checkStmt->execute();
            if ($checkStmt->get_result()->num_rows > 0) {
                $_SESSION['flash_error'] = 'An admin with this email already exists.';
            } else {
                $hashedPassword = hashPassword($password);
                $socIdVal = $societyId > 0 ? $societyId : null;

                $stmt = $conn->prepare("INSERT INTO tbl_admin (name, email, password_hash, role, society_id, phone, status) VALUES (?, ?, ?, ?, ?, ?, 'active')");
                $stmt->bind_param('ssssis', $name, $email, $hashedPassword, $role, $socIdVal, $phone);

                if ($stmt->execute()) {
                    $newId = $stmt->insert_id;
                    $logStmt = $conn->prepare("INSERT INTO tbl_audit_log (admin_id, action, entity_type, entity_id, ip_address, details) VALUES (?, 'create_admin', 'admin', ?, ?, ?)");
                    $ip = $_SERVER['REMOTE_ADDR'] ?? '0.0.0.0';
                    $details = json_encode(['email' => $email, 'role' => $role]);
                    $logStmt->bind_param('iiss', $_SESSION['admin_id'], $newId, $ip, $details);
                    $logStmt->execute();
                    $logStmt->close();

                    $_SESSION['flash_success'] = 'Admin user created successfully.';
                } else {
                    $_SESSION['flash_error'] = 'Failed to create admin.';
                }
                $stmt->close();
            }
            $checkStmt->close();
        }
        header('Location: admins.php');
        exit;
    }

    if ($action === 'reset_password') {
        $adminId     = intval($_POST['admin_id'] ?? 0);
        $oldPassword = $_POST['old_password'] ?? '';
        $newPassword = $_POST['new_password'] ?? '';

        if ($adminId <= 0 || empty($oldPassword) || strlen($newPassword) < 5) {
            $_SESSION['flash_error'] = 'Valid admin and password (min 5 chars) required.';
        } else {
            $fetchStmt = $conn->prepare("SELECT password_hash FROM tbl_admin WHERE id = ?");
            $fetchStmt->bind_param('i', $adminId);
            $fetchStmt->execute();
            $fetchResult = $fetchStmt->get_result()->fetch_assoc();
            $fetchStmt->close();

            if (!$fetchResult) {
                $_SESSION['flash_error'] = 'Admin not found.';
            } elseif (!password_verify($oldPassword, $fetchResult['password_hash'])) {
                $_SESSION['flash_error'] = 'Old password is incorrect.';
            } elseif ($oldPassword === $newPassword) {
                $_SESSION['flash_error'] = 'New password must be different from old password.';
            } else {
                $hashed = hashPassword($newPassword);
                $stmt = $conn->prepare("UPDATE tbl_admin SET password_hash = ?, updated_at = NOW() WHERE id = ?");
                $stmt->bind_param('si', $hashed, $adminId);
                if ($stmt->execute()) {
                    $_SESSION['flash_success'] = 'Password reset successfully.';
                } else {
                    $_SESSION['flash_error'] = 'Failed to reset password.';
                }
                $stmt->close();
            }
        }
        header('Location: admins.php');
        exit;
    }

    if ($action === 'toggle_status') {
        $adminId = intval($_POST['admin_id'] ?? 0);
        $newStatus = $_POST['new_status'] ?? '';

        if ($adminId > 0 && in_array($newStatus, ['active', 'inactive'])) {
            if ($adminId === (int)$_SESSION['admin_id'] && $newStatus !== 'active') {
                $_SESSION['flash_error'] = 'You cannot deactivate your own account.';
            } else {
                $stmt = $conn->prepare("UPDATE tbl_admin SET status = ? WHERE id = ?");
                $stmt->bind_param('si', $newStatus, $adminId);
                if ($stmt->execute()) {
                    $_SESSION['flash_success'] = 'Admin status updated.';
                }
                $stmt->close();
            }
        }
        header('Location: admins.php');
        exit;
    }
}

// Pagination
$page = max(1, intval($_GET['page'] ?? 1));
$perPage = 15;
$offset = ($page - 1) * $perPage;

$countRes = $conn->query("SELECT COUNT(*) AS cnt FROM tbl_admin");
$totalRows = $countRes->fetch_assoc()['cnt'];
$totalPages = max(1, ceil($totalRows / $perPage));

$stmt = $conn->prepare("SELECT a.*, s.name AS society_name
    FROM tbl_admin a
    LEFT JOIN tbl_society s ON a.society_id = s.id
    ORDER BY a.created_at ASC LIMIT ? OFFSET ?");
$stmt->bind_param('ii', $perPage, $offset);
$stmt->execute();
$adminList = $stmt->get_result();
$stmt->close();

// Societies dropdown
$societyList = $conn->query("SELECT id, name FROM tbl_society ORDER BY name");

include __DIR__ . '/includes/header.php';
include __DIR__ . '/includes/sidebar.php';
?>
<style>
    .table-card thead th {
    font-size: 11px;
    font-weight: 700;
    color: #202122;
    text-transform: uppercase;
    letter-spacing: 0.5px;
    padding: 9px 18px;
    background: #f9fafb;
    border-bottom: 1px solid #e9ecef;
    white-space: nowrap;
}
.table-card tbody td {
    font-size: 14px;
    color: #141c23;
    padding: 11px 18px;
    border-bottom: 1px solid #f3f4f6;
    vertical-align: middle;
}
.btn-primary{
    background:#0d6efd;
    border-color:#0d6efd;
    color:#fff;
    font-weight:600;
}

.btn-primary:hover{
    background:#0b5ed7;
    border-color:#0a58ca;
    color:#fff;
}
.badge-active{
    background:#e8f7ee;
    color:#1e7e34;
    font-weight:600;
    padding:6px 12px;
    border-radius:20px;
}

.badge-inactive{
    background:#fdeaea;
    color:#dc3545;
    font-weight:600;
    padding:6px 12px;
    border-radius:20px;
}
.role-super-admin,
.role-society-admin,
.role-committee-member{
    font-weight: 600;
    padding: 6px 12px;
    border-radius: 20px;
    display: inline-block;
    font-size: 13px;
}

.role-super-admin{
    background: #fdeaea;
    color: #d00217;
}

.role-society-admin{
    background: #d0c6fc;
    color: #150460;
}

.role-committee-member{
    background: #fabece;
    color: #4b0216;
}
.action-btn{
    border: none !important;
    background: transparent !important;
    box-shadow: none !important;
    padding: 4px 8px;
}

.action-btn:hover{
    background: transparent !important;
}

.btn-group .btn:hover{
    background: transparent;
}
</style>

<div class="d-flex justify-content-between align-items-center mb-4 -mt-4">
    <div>
        <h1 class="text-xl font-bold text-slate-800">Admin</h1>
        <p class="text-sm text-slate-500 mt-0.5">Admin User</p>
    </div>

    <button class="btn btn-primary"
            data-bs-toggle="modal"
            data-bs-target="#addAdminModal">
        <i class="fas fa-plus me-1"></i> Add Admin
    </button>
</div>

<div class="card table-card">
    <div class="card-body p-0">
        <div class="table-responsive">
            <table class="table table-hover mb-0">
                <thead>
                    <tr>
                        <th>Sr No.</th>
                        <th>Name</th>
                        <th>Email</th>
                        <th>Role</th>
                        <th>Society</th>
                        <th>Status</th>
                        <th>Last Login</th>
                        <th>Actions</th>
                    </tr>
                </thead>
                <tbody>
                    <?php if ($adminList->num_rows > 0): ?>
                        <?php $i = $offset + 1; while ($row = $adminList->fetch_assoc()): ?>
                        <tr>
                            <td><?php echo $i++; ?></td>
                            <td><?php echo htmlspecialchars($row['name']); ?></td>
                            <td><?php echo htmlspecialchars($row['email']); ?></td>
                            <td>
                                <?php
$roleBadge = $row['role'] === 'super_admin'
    ? 'role-super-admin'
    : ($row['role'] === 'society_admin'
        ? 'role-society-admin'
        : 'role-committee-member');
?>
<span class="<?php echo $roleBadge; ?>">
    <?php echo ucwords(str_replace('_', ' ', $row['role'])); ?>
</span>
                            </td>
                            <td>
                                <?php if ($row['society_name']): ?>
                                    <a href="society_detail?id=<?php echo (int)$row['society_id']; ?>" class="text-decoration-none">
                                        <?php echo htmlspecialchars($row['society_name']); ?>
                                    </a>
                                <?php else: ?>
                                    <span class="text-muted">-</span>
                                <?php endif; ?>
                            </td>
                            <td>
                                <span class="badge-<?php echo strtolower($row['status']); ?>">
    <?php echo ucfirst($row['status']); ?>
</span>
                            </td>
                            <td><?php echo $row['last_login'] ? date('d M Y H:i', strtotime($row['last_login'])) : 'Never'; ?></td>
                            <td>
                                <div class="btn-group btn-group-sm">
                                    <button type="button"
                                        class="btn action-btn text-warning"
                                        onclick="openResetModal(<?php echo (int)$row['id']; ?>)"
                                        title="Reset Password">
                                        <i class="fas fa-key"></i>
                                    </button>
                                    <?php if ((int)$row['id'] !== (int)$_SESSION['admin_id']): ?>
                                        <?php if ($row['status'] === 'active'): ?>
                                            <form method="POST" class="d-inline" onsubmit="return confirm('Deactivate this admin?');">
                                                <input type="hidden" name="action" value="toggle_status">
                                                <input type="hidden" name="admin_id" value="<?php echo (int)$row['id']; ?>">
                                                <input type="hidden" name="new_status" value="inactive">
                                                <button type="submit" class="btn action-btn text-danger" title="Deactivate"><i class="fas fa-user-slash"></i></button>
                                            </form>
                                        <?php else: ?>
                                            <form method="POST" class="d-inline" onsubmit="return confirm('Activate this admin?');">
                                                <input type="hidden" name="action" value="toggle_status">
                                                <input type="hidden" name="admin_id" value="<?php echo (int)$row['id']; ?>">
                                                <input type="hidden" name="new_status" value="active">
                                                <button type="submit" class="btn action-btn text-success" title="Activate"><i class="fas fa-user-check"></i></button>
                                            </form>
                                        <?php endif; ?>
                                    <?php endif; ?>
                                </div>
                            </td>
                        </tr>
                        <?php endwhile; ?>
                    <?php else: ?>
                        <tr><td colspan="8" class="text-center text-muted py-4">No admin users found.</td></tr>
                    <?php endif; ?>
                </tbody>
            </table>
        </div>
    </div>
    <?php if ($totalPages > 1): ?>
    <div class="card-footer bg-white">
        <nav>
            <ul class="pagination pagination-sm justify-content-center mb-0">
                <li class="page-item <?php echo $page <= 1 ? 'disabled' : ''; ?>">
                    <a class="page-link" href="?page=<?php echo $page - 1; ?>">Prev</a>
                </li>
                <?php for ($p = max(1, $page - 2); $p <= min($totalPages, $page + 2); $p++): ?>
                    <li class="page-item <?php echo $p === $page ? 'active' : ''; ?>">
                        <a class="page-link" href="?page=<?php echo $p; ?>"><?php echo $p; ?></a>
                    </li>
                <?php endfor; ?>
                <li class="page-item <?php echo $page >= $totalPages ? 'disabled' : ''; ?>">
                    <a class="page-link" href="?page=<?php echo $page + 1; ?>">Next</a>
                </li>
            </ul>
        </nav>
    </div>
    <?php endif; ?>
</div>

<!-- Add Admin Modal -->
<div class="modal fade" id="addAdminModal" tabindex="-1">
    <div class="modal-dialog">
        <div class="modal-content">
            <div class="modal-header">
                <h5 class="modal-title"><i class="fas fa-user-plus me-2"></i>Add Admin User</h5>
                <button type="button" class="btn-close" data-bs-dismiss="modal"></button>
            </div>
            <form method="POST">
                <div class="modal-body">
                    <input type="hidden" name="action" value="create">
                    <div class="mb-3">
                        <label class="form-label">Full Name <span class="text-danger">*</span></label>
                        <input type="text" name="name" class="form-control" required>
                    </div>
                    <div class="mb-3">
                        <label class="form-label">Email <span class="text-danger">*</span></label>
                        <input type="email" name="email" class="form-control" required>
                    </div>
                    <div class="mb-3">
                        <label class="form-label">Password <span class="text-danger">*</span></label>
                        <input type="password" name="password" class="form-control" minlength="6" required>
                    </div>
                    <div class="mb-3">
                        <label class="form-label">Role <span class="text-danger">*</span></label>
                        <select name="role" class="form-select" id="adminRoleSelect" required>
                            <option value="society_admin">Society Admin</option>
                            <option value="committee_member">Committee Member</option>
                            <option value="super_admin">Super Admin</option>
                        </select>
                    </div>
                    <div class="mb-3" id="societySelectGroup">
                        <label class="form-label">Society</label>
                        <select name="society_id" class="form-select" id="adminSocietySelect">
                            <option value="0">-- None (Platform Level) --</option>
                            <?php $societyList->data_seek(0); while ($s = $societyList->fetch_assoc()): ?>
                                <option value="<?php echo (int)$s['id']; ?>"><?php echo htmlspecialchars($s['name']); ?></option>
                            <?php endwhile; ?>
                        </select>
                    </div>
                    <div class="mb-3">
                        <label class="form-label">Phone</label>
                        <input type="text" name="phone" class="form-control">
                    </div>
                </div>
                <div class="modal-footer">
                    <button type="button" class="btn btn-secondary" data-bs-dismiss="modal">Cancel</button>
                    <button type="submit" class="btn btn-xrda3">Create Admin</button>
                </div>
            </form>
        </div>
    </div>
</div>

<!-- Reset Password Modal -->
<div class="modal fade" id="resetPwdModal" tabindex="-1">
    <div class="modal-dialog">
        <div class="modal-content">

            <div class="modal-header">
                <h5 class="modal-title">
                    <i class="fas fa-key me-2"></i>Reset Password
                </h5>
                <button type="button" class="btn-close" data-bs-dismiss="modal"></button>
            </div>

            <form method="POST">
                <div class="modal-body">

                    <input type="hidden" name="action" value="reset_password">
                    <input type="hidden" name="admin_id" id="reset_admin_id">

                    <div class="mb-3">
                        <label class="form-label">Old Password <span class="text-danger">*</span></label>
                        <input type="password"
                               name="old_password"
                               id="old_password"
                               class="form-control"
                               required>
                        <small class="text-primary">Forgot Password?</small>
                    </div>

                    <div class="mb-3">
                        <label class="form-label">New Password <span class="text-danger">*</span></label>
                        <input type="password"
                               name="new_password"
                               id="new_password"
                               class="form-control"
                               minlength="5"
                               required>
                    </div>

                    <div class="mb-3">
                        <label class="form-label">Confirm Password <span class="text-danger">*</span></label>
                        <input type="password"
                               name="confirm_password"
                               id="confirm_password"
                               class="form-control"
                               minlength="5"
                               required>
                        <small id="matchMsg" class="text-danger"></small>
                    </div>

                </div>

                <div class="modal-footer">
                    <button type="button" class="btn btn-secondary" data-bs-dismiss="modal">Cancel</button>
                    <button type="submit" class="btn btn-warning" id="resetBtn">Reset Password</button>
                </div>
            </form>

        </div>
    </div>
</div>

<!-- Scripts placed directly here, NOT in $extraScripts -->
<script>
function openResetModal(adminId) {
    document.getElementById('reset_admin_id').value  = adminId;
    document.getElementById('old_password').value    = '';
    document.getElementById('new_password').value    = '';
    document.getElementById('confirm_password').value = '';
    document.getElementById('matchMsg').innerHTML     = '';
    var modal = new bootstrap.Modal(document.getElementById('resetPwdModal'));
    modal.show();
}

document.addEventListener('DOMContentLoaded', function () {

    // Role change
    const roleSelect   = document.getElementById('adminRoleSelect');
    const societyGroup = document.getElementById('societySelectGroup');
    const societySelect = document.getElementById('adminSocietySelect');

    function toggleSociety() {
        if (!roleSelect) return;
        if (roleSelect.value === 'super_admin') {
            societyGroup.style.display = 'none';
            societySelect.value = '0';
        } else {
            societyGroup.style.display = 'block';
        }
    }

    if (roleSelect) {
        toggleSociety();
        roleSelect.addEventListener('change', toggleSociety);
    }

    // Reset Password validation
    const resetBtn = document.getElementById('resetBtn');
    if (resetBtn) {
        resetBtn.addEventListener('click', function(e) {

            const oldPass     = document.getElementById('old_password').value;
            const newPass     = document.getElementById('new_password').value;
            const confirmPass = document.getElementById('confirm_password').value;
            const matchMsg    = document.getElementById('matchMsg');

            if (oldPass === newPass) {
                e.preventDefault();
                matchMsg.innerHTML = "New password must be different from the old password.";
                return;
            }

            if (newPass !== confirmPass) {
                e.preventDefault();
                matchMsg.innerHTML = "New Password and Confirm Password do not match.";
                return;
            }

            matchMsg.innerHTML = "";
        });
    }

});
</script>

<?php
include __DIR__ . '/includes/footer.php';
$conn->close();
?>