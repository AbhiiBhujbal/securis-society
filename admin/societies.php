<?php
require_once __DIR__ . '/includes/auth_check.php';
require_once __DIR__ . '/../include/dbconfig.php';
require_once __DIR__ . '/../include/security.php';

$pageTitle = 'Societies';

// Handle POST actions
if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $action = $_POST['action'] ?? '';

    if ($action === 'create') {
        $name = trim($_POST['name'] ?? '');
        $address = trim($_POST['address'] ?? '');
        $city = trim($_POST['city'] ?? '');
        $state = trim($_POST['state'] ?? '');
        $pincode = trim($_POST['pincode'] ?? '');

        if (empty($name)) {
            $_SESSION['flash_error'] = 'Society name is required.';
        } else {
            $inviteCode = generateInviteCode();

            // Ensure unique invite code
            $checkStmt = $conn->prepare("SELECT id FROM tbl_society WHERE invite_code = ?");
            $checkStmt->bind_param('s', $inviteCode);
            $checkStmt->execute();
            while ($checkStmt->get_result()->num_rows > 0) {
                $inviteCode = generateInviteCode();
                $checkStmt->bind_param('s', $inviteCode);
                $checkStmt->execute();
            }
            $checkStmt->close();

            $stmt = $conn->prepare("INSERT INTO tbl_society (name, address, city, state, pincode, invite_code, status) VALUES (?, ?, ?, ?, ?, ?, 'active')");
            $stmt->bind_param('ssssss', $name, $address, $city, $state, $pincode, $inviteCode);

            if ($stmt->execute()) {
                $newId = $stmt->insert_id;

                // Audit log
                $logStmt = $conn->prepare("INSERT INTO tbl_audit_log (society_id, admin_id, action, entity_type, entity_id, ip_address, details) VALUES (?, ?, 'create_society', 'society', ?, ?, ?)");
                $ip = $_SERVER['REMOTE_ADDR'] ?? '0.0.0.0';
                $details = json_encode(['name' => $name, 'invite_code' => $inviteCode]);
                $logStmt->bind_param('iiiss', $newId, $_SESSION['admin_id'], $newId, $ip, $details);
                $logStmt->execute();
                $logStmt->close();

                $_SESSION['flash_success'] = 'Society created successfully. Invite Code: ' . $inviteCode;
            } else {
                $_SESSION['flash_error'] = 'Failed to create society: ' . $conn->error;
            }
            $stmt->close();
        }
        header('Location: societies');
        exit;
    }

    if ($action === 'toggle_status') {
        $societyId = intval($_POST['society_id'] ?? 0);
        $newStatus = $_POST['new_status'] ?? '';

        if ($societyId > 0 && in_array($newStatus, ['active', 'suspended'])) {
            $stmt = $conn->prepare("UPDATE tbl_society SET status = ? WHERE id = ?");
            $stmt->bind_param('si', $newStatus, $societyId);

            if ($stmt->execute()) {
                $logStmt = $conn->prepare("INSERT INTO tbl_audit_log (society_id, admin_id, action, entity_type, entity_id, ip_address, details) VALUES (?, ?, 'toggle_society_status', 'society', ?, ?, ?)");
                $ip = $_SERVER['REMOTE_ADDR'] ?? '0.0.0.0';
                $details = json_encode(['new_status' => $newStatus]);
                $logStmt->bind_param('iiiss', $societyId, $_SESSION['admin_id'], $societyId, $ip, $details);
                $logStmt->execute();
                $logStmt->close();

                $_SESSION['flash_success'] = 'Society status updated to ' . $newStatus . '.';
            } else {
                $_SESSION['flash_error'] = 'Failed to update status.';
            }
            $stmt->close();
        }
        header('Location: societies');
        exit;
    }
}

// Search and pagination
$search = trim($_GET['search'] ?? '');
$page = max(1, intval($_GET['page'] ?? 1));
$perPage = 15;
$offset = ($page - 1) * $perPage;

// Build query
$where = '';
$params = [];
$types = '';

if ($search !== '') {
    $where = " WHERE (s.name LIKE ? OR s.city LIKE ?)";
    $searchParam = '%' . $search . '%';
    $params = [$searchParam, $searchParam];
    $types = 'ss';
}

// Count
$countSql = "SELECT COUNT(*) AS cnt FROM tbl_society s" . $where;
$countStmt = $conn->prepare($countSql);
if ($types) {
    $countStmt->bind_param($types, ...$params);
}
$countStmt->execute();
$totalRows = $countStmt->get_result()->fetch_assoc()['cnt'];
$countStmt->close();
$totalPages = max(1, ceil($totalRows / $perPage));

// Fetch
$sql = "SELECT s.*,
    (SELECT COUNT(*) FROM tbl_flat f JOIN tbl_tower t ON f.tower_id = t.id WHERE t.society_id = s.id) AS flat_count,
    (SELECT COUNT(*) FROM tbl_resident r WHERE r.society_id = s.id AND r.status = 'approved') AS resident_count,
    (SELECT sub.plan_name FROM tbl_subscription sub WHERE sub.society_id = s.id AND sub.status = 'active' ORDER BY sub.end_date DESC LIMIT 1) AS active_plan
    FROM tbl_society s" . $where . " ORDER BY s.created_at DESC LIMIT ? OFFSET ?";

$fetchStmt = $conn->prepare($sql);
$fetchTypes = $types . 'ii';
$fetchParams = array_merge($params, [$perPage, $offset]);
$fetchStmt->bind_param($fetchTypes, ...$fetchParams);
$fetchStmt->execute();
$societies = $fetchStmt->get_result();
$fetchStmt->close();

include __DIR__ . '/includes/header.php';
include __DIR__ . '/includes/sidebar.php';
?>

<div class="page-header d-flex justify-content-between align-items-center">
    <div>
        <h1><i class="fas fa-building me-2"></i>Societies</h1>
        <nav aria-label="breadcrumb">
            <ol class="breadcrumb">
                <li class="breadcrumb-item"><a href="dashboard">Dashboard</a></li>
                <li class="breadcrumb-item active">Societies</li>
            </ol>
        </nav>
    </div>
    <button class="btn btn-xrda3" data-bs-toggle="modal" data-bs-target="#addSocietyModal">
        <i class="fas fa-plus me-1"></i>Add Society
    </button>
</div>

<!-- Search -->
<div class="filter-bar">
    <form method="GET" class="row g-2 align-items-end">
        <div class="col-md-6">
            <label class="form-label small text-muted">Search by Name or City</label>
            <input type="text" name="search" class="form-control" placeholder="Search..."
                   value="<?php echo htmlspecialchars($search); ?>">
        </div>
        <div class="col-md-3">
            <button type="submit" class="btn btn-xrda3-primary"><i class="fas fa-search me-1"></i>Search</button>
            <?php if ($search): ?>
                <a href="societies" class="btn btn-outline-secondary ms-1">Clear</a>
            <?php endif; ?>
        </div>
    </form>
</div>

<!-- Societies Table -->
<div class="card table-card">
    <div class="card-body p-0">
        <div class="table-responsive">
            <table class="table table-hover mb-0">
                <thead>
                    <tr>
                        <th>#</th>
                        <th>Name</th>
                        <th>City</th>
                        <th>Status</th>
                        <th>Flats</th>
                        <th>Residents</th>
                        <th>Plan</th>
                        <th>Created</th>
                        <th>Actions</th>
                    </tr>
                </thead>
                <tbody>
                    <?php if ($societies->num_rows > 0): ?>
                        <?php $i = $offset + 1; while ($row = $societies->fetch_assoc()): ?>
                        <tr>
                            <td><?php echo $i++; ?></td>
                            <td>
                                <a href="society_detail?id=<?php echo (int)$row['id']; ?>" class="text-decoration-none fw-semibold">
                                    <?php echo htmlspecialchars($row['name']); ?>
                                </a>
                            </td>
                            <td><?php echo htmlspecialchars($row['city'] ?? '-'); ?></td>
                            <td>
                                <span class="status-dot <?php echo $row['status']; ?>"></span>
                                <?php echo ucfirst(htmlspecialchars($row['status'])); ?>
                            </td>
                            <td><?php echo (int)$row['flat_count']; ?></td>
                            <td><?php echo (int)$row['resident_count']; ?></td>
                            <td>
                                <?php if ($row['active_plan']): ?>
                                    <span class="badge bg-success"><?php echo htmlspecialchars($row['active_plan']); ?></span>
                                <?php else: ?>
                                    <span class="badge bg-secondary">None</span>
                                <?php endif; ?>
                            </td>
                            <td><?php echo date('d M Y', strtotime($row['created_at'])); ?></td>
                            <td>
                                <div class="btn-group btn-group-sm">
                                    <a href="society_detail?id=<?php echo (int)$row['id']; ?>" class="btn btn-outline-primary" title="View">
                                        <i class="fas fa-eye"></i>
                                    </a>
                                    <?php if ($row['status'] === 'active'): ?>
                                        <form method="POST" class="d-inline" onsubmit="return confirm('Suspend this society?');">
                                            <input type="hidden" name="action" value="toggle_status">
                                            <input type="hidden" name="society_id" value="<?php echo (int)$row['id']; ?>">
                                            <input type="hidden" name="new_status" value="suspended">
                                            <button type="submit" class="btn btn-outline-danger" title="Suspend">
                                                <i class="fas fa-ban"></i>
                                            </button>
                                        </form>
                                    <?php else: ?>
                                        <form method="POST" class="d-inline" onsubmit="return confirm('Activate this society?');">
                                            <input type="hidden" name="action" value="toggle_status">
                                            <input type="hidden" name="society_id" value="<?php echo (int)$row['id']; ?>">
                                            <input type="hidden" name="new_status" value="active">
                                            <button type="submit" class="btn btn-outline-success" title="Activate">
                                                <i class="fas fa-check"></i>
                                            </button>
                                        </form>
                                    <?php endif; ?>
                                </div>
                            </td>
                        </tr>
                        <?php endwhile; ?>
                    <?php else: ?>
                        <tr><td colspan="9" class="text-center text-muted py-4">No societies found.</td></tr>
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
                    <a class="page-link" href="?page=<?php echo $page - 1; ?>&search=<?php echo urlencode($search); ?>">Prev</a>
                </li>
                <?php for ($p = max(1, $page - 2); $p <= min($totalPages, $page + 2); $p++): ?>
                    <li class="page-item <?php echo $p === $page ? 'active' : ''; ?>">
                        <a class="page-link" href="?page=<?php echo $p; ?>&search=<?php echo urlencode($search); ?>"><?php echo $p; ?></a>
                    </li>
                <?php endfor; ?>
                <li class="page-item <?php echo $page >= $totalPages ? 'disabled' : ''; ?>">
                    <a class="page-link" href="?page=<?php echo $page + 1; ?>&search=<?php echo urlencode($search); ?>">Next</a>
                </li>
            </ul>
        </nav>
    </div>
    <?php endif; ?>
</div>

<!-- Add Society Modal -->
<div class="modal fade" id="addSocietyModal" tabindex="-1">
    <div class="modal-dialog">
        <div class="modal-content">
            <div class="modal-header">
                <h5 class="modal-title"><i class="fas fa-plus me-2"></i>Add New Society</h5>
                <button type="button" class="btn-close" data-bs-dismiss="modal"></button>
            </div>
            <form method="POST">
                <div class="modal-body">
                    <input type="hidden" name="action" value="create">
                    <div class="mb-3">
                        <label class="form-label">Society Name <span class="text-danger">*</span></label>
                        <input type="text" name="name" class="form-control" required>
                    </div>
                    <div class="mb-3">
                        <label class="form-label">Address</label>
                        <textarea name="address" class="form-control" rows="2"></textarea>
                    </div>
                    <div class="row g-3">
                        <div class="col-md-6 mb-3">
                            <label class="form-label">City</label>
                            <input type="text" name="city" class="form-control">
                        </div>
                        <div class="col-md-6 mb-3">
                            <label class="form-label">State</label>
                            <input type="text" name="state" class="form-control">
                        </div>
                    </div>
                    <div class="mb-3">
                        <label class="form-label">Pincode</label>
                        <input type="text" name="pincode" class="form-control" maxlength="10">
                    </div>
                </div>
                <div class="modal-footer">
                    <button type="button" class="btn btn-secondary" data-bs-dismiss="modal">Cancel</button>
                    <button type="submit" class="btn btn-xrda3">Create Society</button>
                </div>
            </form>
        </div>
    </div>
</div>

<?php
$conn->close();
include __DIR__ . '/includes/footer.php';
?>

