<?php
require_once __DIR__ . '/includes/auth_check.php';
require_once __DIR__ . '/../include/dbconfig.php';
require_once __DIR__ . '/../include/security.php';

$pageTitle = 'Society Detail';
$activePage = 'societies';

$societyId = intval($_GET['id'] ?? 0);
if ($societyId <= 0) {
    $_SESSION['flash_error'] = 'Invalid society ID.';
    header('Location: societies');
    exit;
}

// Handle POST: create society admin
if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $action = $_POST['action'] ?? '';

    if ($action === 'create_admin') {
        $adminName = trim($_POST['admin_name'] ?? '');
        $adminEmail = trim($_POST['admin_email'] ?? '');
        $adminPassword = $_POST['admin_password'] ?? '';
        $adminPhone = trim($_POST['admin_phone'] ?? '');

        if (empty($adminName) || empty($adminEmail) || empty($adminPassword)) {
            $_SESSION['flash_error'] = 'Name, email, and password are required.';
        } elseif (!validateEmail($adminEmail)) {
            $_SESSION['flash_error'] = 'Invalid email address.';
        } elseif (strlen($adminPassword) < 6) {
            $_SESSION['flash_error'] = 'Password must be at least 6 characters.';
        } else {
            // Check if email already exists
            $checkStmt = $conn->prepare("SELECT id FROM tbl_admin WHERE email = ?");
            $checkStmt->bind_param('s', $adminEmail);
            $checkStmt->execute();
            if ($checkStmt->get_result()->num_rows > 0) {
                $_SESSION['flash_error'] = 'An admin with this email already exists.';
            } else {
                $hashedPassword = hashPassword($adminPassword);
                $role = 'society_admin';

                $stmt = $conn->prepare("INSERT INTO tbl_admin (name, email, password_hash, role, society_id, phone, status) VALUES (?, ?, ?, ?, ?, ?, 'active')");
                $stmt->bind_param('ssssis', $adminName, $adminEmail, $hashedPassword, $role, $societyId, $adminPhone);

                if ($stmt->execute()) {
                    $newAdminId = $stmt->insert_id;

                    $logStmt = $conn->prepare("INSERT INTO tbl_audit_log (society_id, admin_id, action, entity_type, entity_id, ip_address, details) VALUES (?, ?, 'create_society_admin', 'admin', ?, ?, ?)");
                    $ip = $_SERVER['REMOTE_ADDR'] ?? '0.0.0.0';
                    $details = json_encode(['admin_email' => $adminEmail, 'society_id' => $societyId]);
                    $logStmt->bind_param('iiiss', $societyId, $_SESSION['admin_id'], $newAdminId, $ip, $details);
                    $logStmt->execute();
                    $logStmt->close();

                    $_SESSION['flash_success'] = 'Society admin created successfully.';
                } else {
                    $_SESSION['flash_error'] = 'Failed to create admin: ' . $conn->error;
                }
                $stmt->close();
            }
            $checkStmt->close();
        }
        header('Location: society_detail?id=' . $societyId);
        exit;
    }
}

// Fetch society
$stmt = $conn->prepare("SELECT * FROM tbl_society WHERE id = ?");
$stmt->bind_param('i', $societyId);
$stmt->execute();
$society = $stmt->get_result()->fetch_assoc();
$stmt->close();

if (!$society) {
    $_SESSION['flash_error'] = 'Society not found.';
    header('Location: societies');
    exit;
}

// Towers
$towerStmt = $conn->prepare("SELECT * FROM tbl_tower WHERE society_id = ? ORDER BY name");
$towerStmt->bind_param('i', $societyId);
$towerStmt->execute();
$towers = $towerStmt->get_result();
$towerStmt->close();

// Flat count
$flatStmt = $conn->prepare("SELECT COUNT(*) AS cnt FROM tbl_flat f JOIN tbl_tower t ON f.tower_id = t.id WHERE t.society_id = ?");
$flatStmt->bind_param('i', $societyId);
$flatStmt->execute();
$flatCount = $flatStmt->get_result()->fetch_assoc()['cnt'];
$flatStmt->close();

// Resident count
$resStmt = $conn->prepare("SELECT COUNT(*) AS cnt FROM tbl_resident WHERE society_id = ? AND status = 'approved'");
$resStmt->bind_param('i', $societyId);
$resStmt->execute();
$residentCount = $resStmt->get_result()->fetch_assoc()['cnt'];
$resStmt->close();

// Subscription
$subStmt = $conn->prepare("SELECT * FROM tbl_subscription WHERE society_id = ? ORDER BY end_date DESC LIMIT 1");
$subStmt->bind_param('i', $societyId);
$subStmt->execute();
$subscription = $subStmt->get_result()->fetch_assoc();
$subStmt->close();

// Society admins
$adminStmt = $conn->prepare("SELECT * FROM tbl_admin WHERE society_id = ? ORDER BY created_at DESC");
$adminStmt->bind_param('i', $societyId);
$adminStmt->execute();
$admins = $adminStmt->get_result();
$adminStmt->close();

$pageTitle = htmlspecialchars($society['name']);

include __DIR__ . '/includes/header.php';
include __DIR__ . '/includes/sidebar.php';
?>

<div class="page-header">
    <h1><i class="fas fa-building me-2"></i><?php echo htmlspecialchars($society['name']); ?></h1>
    <nav aria-label="breadcrumb">
        <ol class="breadcrumb">
            <li class="breadcrumb-item"><a href="dashboard">Dashboard</a></li>
            <li class="breadcrumb-item"><a href="societies">Societies</a></li>
            <li class="breadcrumb-item active"><?php echo htmlspecialchars($society['name']); ?></li>
        </ol>
    </nav>
</div>

<div class="row g-3 mb-4">
    <!-- Society Info -->
    <div class="col-lg-6">
        <div class="card table-card h-100">
            <div class="card-header"><i class="fas fa-info-circle me-2"></i>Society Information</div>
            <div class="card-body">
                <table class="table table-borderless mb-0">
                    <tr><th width="35%">Name</th><td><?php echo htmlspecialchars($society['name']); ?></td></tr>
                    <tr><th>Address</th><td><?php echo htmlspecialchars($society['address'] ?? '-'); ?></td></tr>
                    <tr><th>City</th><td><?php echo htmlspecialchars($society['city'] ?? '-'); ?></td></tr>
                    <tr><th>State</th><td><?php echo htmlspecialchars($society['state'] ?? '-'); ?></td></tr>
                    <tr><th>Pincode</th><td><?php echo htmlspecialchars($society['pincode'] ?? '-'); ?></td></tr>
                    <tr>
                        <th>Status</th>
                        <td>
                            <span class="badge badge-<?php echo $society['status']; ?>">
                                <?php echo ucfirst(htmlspecialchars($society['status'])); ?>
                            </span>
                        </td>
                    </tr>
                    <tr>
                        <th>Invite Code</th>
                        <td><span class="invite-code"><?php echo htmlspecialchars($society['invite_code'] ?? 'N/A'); ?></span></td>
                    </tr>
                    <tr><th>Created</th><td><?php echo date('d M Y H:i', strtotime($society['created_at'])); ?></td></tr>
                </table>
            </div>
        </div>
    </div>

    <!-- Stats -->
    <div class="col-lg-6">
        <div class="row g-3">
            <div class="col-6">
                <div class="card stat-card">
                    <div class="card-body text-center">
                        <div class="stat-value"><?php echo $towers->num_rows; ?></div>
                        <div class="stat-label">Towers</div>
                    </div>
                </div>
            </div>
            <div class="col-6">
                <div class="card stat-card">
                    <div class="card-body text-center">
                        <div class="stat-value"><?php echo (int)$flatCount; ?></div>
                        <div class="stat-label">Flats</div>
                    </div>
                </div>
            </div>
            <div class="col-6">
                <div class="card stat-card">
                    <div class="card-body text-center">
                        <div class="stat-value"><?php echo (int)$residentCount; ?></div>
                        <div class="stat-label">Residents</div>
                    </div>
                </div>
            </div>
            <div class="col-6">
                <div class="card stat-card">
                    <div class="card-body text-center">
                        <?php if ($subscription): ?>
                            <div class="stat-value" style="font-size: 1.2rem;"><?php echo htmlspecialchars($subscription['plan_name']); ?></div>
                            <div class="stat-label">
                                <span class="badge badge-<?php echo $subscription['status']; ?>"><?php echo ucfirst($subscription['status']); ?></span>
                            </div>
                        <?php else: ?>
                            <div class="stat-value" style="font-size: 1.2rem;">None</div>
                            <div class="stat-label">Subscription</div>
                        <?php endif; ?>
                    </div>
                </div>
            </div>
        </div>

        <?php if ($subscription): ?>
        <div class="card table-card mt-3">
            <div class="card-header"><i class="fas fa-credit-card me-2"></i>Subscription Details</div>
            <div class="card-body">
                <table class="table table-borderless table-sm mb-0">
                    <tr><th width="35%">Plan</th><td><?php echo htmlspecialchars($subscription['plan_name']); ?></td></tr>
                    <tr><th>Max Flats</th><td><?php echo (int)$subscription['max_flats']; ?></td></tr>
                    <tr><th>Amount</th><td><?php echo number_format($subscription['amount'], 2); ?> INR</td></tr>
                    <tr><th>Period</th><td><?php echo date('d M Y', strtotime($subscription['start_date'])); ?> - <?php echo date('d M Y', strtotime($subscription['end_date'])); ?></td></tr>
                    <tr>
                        <th>Status</th>
                        <td><span class="badge badge-<?php echo $subscription['status']; ?>"><?php echo ucfirst($subscription['status']); ?></span></td>
                    </tr>
                </table>
            </div>
        </div>
        <?php endif; ?>
    </div>
</div>

<!-- Towers -->
<div class="card table-card mb-4">
    <div class="card-header"><i class="fas fa-layer-group me-2"></i>Towers</div>
    <div class="card-body p-0">
        <div class="table-responsive">
            <table class="table table-hover mb-0">
                <thead>
                    <tr><th>#</th><th>Name</th><th>Floors</th><th>Flats</th><th>Created</th></tr>
                </thead>
                <tbody>
                    <?php if ($towers->num_rows > 0): ?>
                        <?php $towers->data_seek(0); $i = 1; while ($t = $towers->fetch_assoc()): ?>
                        <tr>
                            <td><?php echo $i++; ?></td>
                            <td><?php echo htmlspecialchars($t['name']); ?></td>
                            <td><?php echo (int)$t['total_floors']; ?></td>
                            <td><?php echo (int)$t['total_flats']; ?></td>
                            <td><?php echo date('d M Y', strtotime($t['created_at'])); ?></td>
                        </tr>
                        <?php endwhile; ?>
                    <?php else: ?>
                        <tr><td colspan="5" class="text-center text-muted py-3">No towers added yet.</td></tr>
                    <?php endif; ?>
                </tbody>
            </table>
        </div>
    </div>
</div>

<!-- Society Admins -->
<div class="card table-card mb-4">
    <div class="card-header d-flex justify-content-between align-items-center">
        <span><i class="fas fa-users-cog me-2"></i>Society Admins</span>
        <button class="btn btn-sm btn-xrda3" data-bs-toggle="modal" data-bs-target="#createAdminModal">
            <i class="fas fa-plus me-1"></i>Create Admin
        </button>
    </div>
    <div class="card-body p-0">
        <div class="table-responsive">
            <table class="table table-hover mb-0">
                <thead>
                    <tr><th>#</th><th>Name</th><th>Email</th><th>Role</th><th>Status</th><th>Last Login</th></tr>
                </thead>
                <tbody>
                    <?php if ($admins->num_rows > 0): ?>
                        <?php $i = 1; while ($a = $admins->fetch_assoc()): ?>
                        <tr>
                            <td><?php echo $i++; ?></td>
                            <td><?php echo htmlspecialchars($a['name']); ?></td>
                            <td><?php echo htmlspecialchars($a['email']); ?></td>
                            <td><span class="badge bg-info"><?php echo htmlspecialchars($a['role']); ?></span></td>
                            <td><span class="badge badge-<?php echo $a['status']; ?>"><?php echo ucfirst($a['status']); ?></span></td>
                            <td><?php echo $a['last_login'] ? date('d M Y H:i', strtotime($a['last_login'])) : 'Never'; ?></td>
                        </tr>
                        <?php endwhile; ?>
                    <?php else: ?>
                        <tr><td colspan="6" class="text-center text-muted py-3">No admins assigned to this society.</td></tr>
                    <?php endif; ?>
                </tbody>
            </table>
        </div>
    </div>
</div>

<!-- Create Admin Modal -->
<div class="modal fade" id="createAdminModal" tabindex="-1">
    <div class="modal-dialog">
        <div class="modal-content">
            <div class="modal-header">
                <h5 class="modal-title"><i class="fas fa-user-plus me-2"></i>Create Society Admin</h5>
                <button type="button" class="btn-close" data-bs-dismiss="modal"></button>
            </div>
            <form method="POST">
                <div class="modal-body">
                    <input type="hidden" name="action" value="create_admin">
                    <div class="mb-3">
                        <label class="form-label">Full Name <span class="text-danger">*</span></label>
                        <input type="text" name="admin_name" class="form-control" required>
                    </div>
                    <div class="mb-3">
                        <label class="form-label">Email <span class="text-danger">*</span></label>
                        <input type="email" name="admin_email" class="form-control" required>
                    </div>
                    <div class="mb-3">
                        <label class="form-label">Password <span class="text-danger">*</span></label>
                        <input type="password" name="admin_password" class="form-control" minlength="6" required>
                    </div>
                    <div class="mb-3">
                        <label class="form-label">Phone</label>
                        <input type="text" name="admin_phone" class="form-control">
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

<?php
$conn->close();
include __DIR__ . '/includes/footer.php';
?>
