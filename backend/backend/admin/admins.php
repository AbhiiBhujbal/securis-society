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
        } elseif (strlen($password) < 6) {
            $_SESSION['flash_error'] = 'Password must be at least 6 characters.';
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
        header('Location: admins');
        exit;
    }

    if ($action === 'reset_password') {
        $adminId = intval($_POST['admin_id'] ?? 0);
        $newPassword = $_POST['new_password'] ?? '';

        if ($adminId <= 0 || strlen($newPassword) < 6) {
            $_SESSION['flash_error'] = 'Valid admin and password (min 6 chars) required.';
        } else {
            $hashed = hashPassword($newPassword);
            $stmt = $conn->prepare("UPDATE tbl_admin SET password_hash = ? WHERE id = ?");
            $stmt->bind_param('si', $hashed, $adminId);
            if ($stmt->execute()) {
                $_SESSION['flash_success'] = 'Password reset successfully.';
            } else {
                $_SESSION['flash_error'] = 'Failed to reset password.';
            }
            $stmt->close();
        }
        header('Location: admins');
        exit;
    }

    if ($action === 'toggle_status') {
        $adminId = intval($_POST['admin_id'] ?? 0);
        $newStatus = $_POST['new_status'] ?? '';

        if ($adminId > 0 && in_array($newStatus, ['active', 'inactive'])) {
            // Prevent deactivating self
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
        header('Location: admins');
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
    ORDER BY a.created_at DESC LIMIT ? OFFSET ?");
$stmt->bind_param('ii', $perPage, $offset);
$stmt->execute();
$adminList = $stmt->get_result();
$stmt->close();

// Societies dropdown
$societyList = $conn->query("SELECT id, name FROM tbl_society ORDER BY name");

include __DIR__ . '/includes/header.php';
include __DIR__ . '/includes/sidebar.php';
?>

<div class="page-header d-flex justify-content-between align-items-center">
    <div>
        <h1><i class="fas fa-users-cog me-2"></i>Admin Users</h1>
        <nav aria-label="breadcrumb">
            <ol class="breadcrumb">
                <li class="breadcrumb-item"><a href="dashboard">Dashboard</a></li>
                <li class="breadcrumb-item active">Admin Users</li>
            </ol>
        </nav>
    </div>
    <button class="btn btn-xrda3" data-bs-toggle="modal" data-bs-target="#addAdminModal">
        <i class="fas fa-plus me-1"></i>Add Admin
    </button>
</div>

<div class="card table-card">
    <div class="card-body p-0">
        <div class="table-responsive">
            <table class="table table-hover mb-0">
                <thead>
                    <tr>
                        <th>#</th>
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
                                $roleBadge = $row['role'] === 'super_admin' ? 'bg-danger' : ($row['role'] === 'society_admin' ? 'bg-primary' : 'bg-info');
                                ?>
                                <span class="badge <?php echo $roleBadge; ?>"><?php echo htmlspecialchars($row['role']); ?></span>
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
                                <span class="badge badge-<?php echo $row['status']; ?>"><?php echo ucfirst($row['status']); ?></span>
                            </td>
                            <td><?php echo $row['last_login'] ? date('d M Y H:i', strtotime($row['last_login'])) : 'Never'; ?></td>
                            <td>
                                <div class="btn-group btn-group-sm">
                                    <button class="btn btn-outline-warning reset-pwd-btn"
                                        data-id="<?php echo (int)$row['id']; ?>"
                                        data-name="<?php echo htmlspecialchars($row['name']); ?>"
                                        title="Reset Password">
                                        <i class="fas fa-key"></i>
                                    </button>
                                    <?php if ((int)$row['id'] !== (int)$_SESSION['admin_id']): ?>
                                        <?php if ($row['status'] === 'active'): ?>
                                            <form method="POST" class="d-inline" onsubmit="return confirm('Deactivate this admin?');">
                                                <input type="hidden" name="action" value="toggle_status">
                                                <input type="hidden" name="admin_id" value="<?php echo (int)$row['id']; ?>">
                                                <input type="hidden" name="new_status" value="inactive">
                                                <button type="submit" class="btn btn-outline-danger" title="Deactivate"><i class="fas fa-user-slash"></i></button>
                                            </form>
                                        <?php else: ?>
                                            <form method="POST" class="d-inline" onsubmit="return confirm('Activate this admin?');">
                                                <input type="hidden" name="action" value="toggle_status">
                                                <input type="hidden" name="admin_id" value="<?php echo (int)$row['id']; ?>">
                                                <input type="hidden" name="new_status" value="active">
                                                <button type="submit" class="btn btn-outline-success" title="Activate"><i class="fas fa-user-check"></i></button>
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
    <div class="modal-dialog modal-sm">
        <div class="modal-content">
            <div class="modal-header">
                <h5 class="modal-title"><i class="fas fa-key me-2"></i>Reset Password</h5>
                <button type="button" class="btn-close" data-bs-dismiss="modal"></button>
            </div>
            <form method="POST">
                <div class="modal-body">
                    <input type="hidden" name="action" value="reset_password">
                    <input type="hidden" name="admin_id" id="reset_admin_id">
                    <p class="text-muted small">Resetting password for: <strong id="reset_admin_name"></strong></p>
                    <div class="mb-3">
                        <label class="form-label">New Password <span class="text-danger">*</span></label>
                        <input type="password" name="new_password" class="form-control" minlength="6" required>
                    </div>
                </div>
                <div class="modal-footer">
                    <button type="button" class="btn btn-secondary" data-bs-dismiss="modal">Cancel</button>
                    <button type="submit" class="btn btn-warning">Reset</button>
                </div>
            </form>
        </div>
    </div>
</div>

<?php
$conn->close();

$extraScripts = <<<'JS'
<script>
$(document).ready(function() {
    // Show/hide society dropdown based on role
    $('#adminRoleSelect').on('change', function() {
        if ($(this).val() === 'super_admin') {
            $('#societySelectGroup').hide();
            $('#adminSocietySelect').val('0');
        } else {
            $('#societySelectGroup').show();
        }
    });

    // Reset password modal
    $('.reset-pwd-btn').on('click', function() {
        $('#reset_admin_id').val($(this).data('id'));
        $('#reset_admin_name').text($(this).data('name'));
        var modal = new bootstrap.Modal(document.getElementById('resetPwdModal'));
        modal.show();
    });
});
</script>
JS;

include __DIR__ . '/includes/footer.php';
?>
