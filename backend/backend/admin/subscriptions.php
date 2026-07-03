<?php
require_once __DIR__ . '/includes/auth_check.php';
require_once __DIR__ . '/../include/dbconfig.php';

$pageTitle = 'Subscriptions';

// Handle POST
if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $action = $_POST['action'] ?? '';

    if ($action === 'create') {
        $socId = intval($_POST['society_id'] ?? 0);
        $planName = trim($_POST['plan_name'] ?? '');
        $maxFlats = intval($_POST['max_flats'] ?? 50);
        $amount = floatval($_POST['amount'] ?? 0);
        $startDate = $_POST['start_date'] ?? '';
        $endDate = $_POST['end_date'] ?? '';

        if ($socId <= 0 || empty($planName) || empty($startDate) || empty($endDate)) {
            $_SESSION['flash_error'] = 'All fields are required.';
        } elseif (strtotime($endDate) <= strtotime($startDate)) {
            $_SESSION['flash_error'] = 'End date must be after start date.';
        } else {
            $status = 'active';
            $stmt = $conn->prepare("INSERT INTO tbl_subscription (society_id, plan_name, max_flats, amount, start_date, end_date, status) VALUES (?, ?, ?, ?, ?, ?, ?)");
            $stmt->bind_param('isidsss', $socId, $planName, $maxFlats, $amount, $startDate, $endDate, $status);

            if ($stmt->execute()) {
                // Update society subscription_plan
                $upStmt = $conn->prepare("UPDATE tbl_society SET subscription_plan = ? WHERE id = ?");
                $upStmt->bind_param('si', $planName, $socId);
                $upStmt->execute();
                $upStmt->close();

                $logStmt = $conn->prepare("INSERT INTO tbl_audit_log (society_id, admin_id, action, entity_type, entity_id, ip_address, details) VALUES (?, ?, 'create_subscription', 'subscription', ?, ?, ?)");
                $ip = $_SERVER['REMOTE_ADDR'] ?? '0.0.0.0';
                $newId = $stmt->insert_id;
                $details = json_encode(['plan_name' => $planName, 'amount' => $amount]);
                $logStmt->bind_param('iiiss', $socId, $_SESSION['admin_id'], $newId, $ip, $details);
                $logStmt->execute();
                $logStmt->close();

                $_SESSION['flash_success'] = 'Subscription created successfully.';
            } else {
                $_SESSION['flash_error'] = 'Failed to create subscription.';
            }
            $stmt->close();
        }
        header('Location: subscriptions');
        exit;
    }

    if ($action === 'update') {
        $subId = intval($_POST['sub_id'] ?? 0);
        $planName = trim($_POST['plan_name'] ?? '');
        $maxFlats = intval($_POST['max_flats'] ?? 50);
        $amount = floatval($_POST['amount'] ?? 0);
        $startDate = $_POST['start_date'] ?? '';
        $endDate = $_POST['end_date'] ?? '';
        $status = $_POST['status'] ?? 'active';

        if ($subId <= 0 || empty($planName) || empty($startDate) || empty($endDate)) {
            $_SESSION['flash_error'] = 'All fields are required.';
        } elseif (!in_array($status, ['active', 'expired', 'cancelled', 'trial'])) {
            $_SESSION['flash_error'] = 'Invalid status.';
        } else {
            $stmt = $conn->prepare("UPDATE tbl_subscription SET plan_name = ?, max_flats = ?, amount = ?, start_date = ?, end_date = ?, status = ? WHERE id = ?");
            $stmt->bind_param('sidssi', $planName, $maxFlats, $amount, $startDate, $endDate, $status, $subId);

            if ($stmt->execute()) {
                // Update society plan name if active
                if ($status === 'active') {
                    $fetchSocStmt = $conn->prepare("SELECT society_id FROM tbl_subscription WHERE id = ?");
                    $fetchSocStmt->bind_param('i', $subId);
                    $fetchSocStmt->execute();
                    $socRow = $fetchSocStmt->get_result()->fetch_assoc();
                    $fetchSocStmt->close();

                    if ($socRow) {
                        $upStmt = $conn->prepare("UPDATE tbl_society SET subscription_plan = ? WHERE id = ?");
                        $upStmt->bind_param('si', $planName, $socRow['society_id']);
                        $upStmt->execute();
                        $upStmt->close();
                    }
                }

                $_SESSION['flash_success'] = 'Subscription updated successfully.';
            } else {
                $_SESSION['flash_error'] = 'Failed to update subscription.';
            }
            $stmt->close();
        }
        header('Location: subscriptions');
        exit;
    }

    if ($action === 'change_status') {
        $subId = intval($_POST['sub_id'] ?? 0);
        $newStatus = $_POST['new_status'] ?? '';

        if ($subId > 0 && in_array($newStatus, ['active', 'expired', 'cancelled', 'trial'])) {
            $stmt = $conn->prepare("UPDATE tbl_subscription SET status = ? WHERE id = ?");
            $stmt->bind_param('si', $newStatus, $subId);
            if ($stmt->execute()) {
                $_SESSION['flash_success'] = 'Subscription status updated.';
            }
            $stmt->close();
        }
        header('Location: subscriptions');
        exit;
    }
}

// Pagination
$page = max(1, intval($_GET['page'] ?? 1));
$perPage = 15;
$offset = ($page - 1) * $perPage;

$countRes = $conn->query("SELECT COUNT(*) AS cnt FROM tbl_subscription");
$totalRows = $countRes->fetch_assoc()['cnt'];
$totalPages = max(1, ceil($totalRows / $perPage));

$stmt = $conn->prepare("SELECT sub.*, s.name AS society_name
    FROM tbl_subscription sub
    JOIN tbl_society s ON sub.society_id = s.id
    ORDER BY sub.created_at DESC LIMIT ? OFFSET ?");
$stmt->bind_param('ii', $perPage, $offset);
$stmt->execute();
$subscriptions = $stmt->get_result();
$stmt->close();

// Societies for dropdown
$societyList = $conn->query("SELECT id, name FROM tbl_society ORDER BY name");

include __DIR__ . '/includes/header.php';
include __DIR__ . '/includes/sidebar.php';
?>

<div class="page-header d-flex justify-content-between align-items-center">
    <div>
        <h1><i class="fas fa-credit-card me-2"></i>Subscriptions</h1>
        <nav aria-label="breadcrumb">
            <ol class="breadcrumb">
                <li class="breadcrumb-item"><a href="dashboard">Dashboard</a></li>
                <li class="breadcrumb-item active">Subscriptions</li>
            </ol>
        </nav>
    </div>
    <button class="btn btn-xrda3" data-bs-toggle="modal" data-bs-target="#addSubModal">
        <i class="fas fa-plus me-1"></i>New Subscription
    </button>
</div>

<div class="card table-card">
    <div class="card-body p-0">
        <div class="table-responsive">
            <table class="table table-hover mb-0">
                <thead>
                    <tr>
                        <th>#</th>
                        <th>Society</th>
                        <th>Plan</th>
                        <th>Max Flats</th>
                        <th>Amount</th>
                        <th>Start</th>
                        <th>End</th>
                        <th>Status</th>
                        <th>Actions</th>
                    </tr>
                </thead>
                <tbody>
                    <?php if ($subscriptions->num_rows > 0): ?>
                        <?php $i = $offset + 1; while ($row = $subscriptions->fetch_assoc()): ?>
                        <tr>
                            <td><?php echo $i++; ?></td>
                            <td>
                                <a href="society_detail?id=<?php echo (int)$row['society_id']; ?>" class="text-decoration-none">
                                    <?php echo htmlspecialchars($row['society_name']); ?>
                                </a>
                            </td>
                            <td><?php echo htmlspecialchars($row['plan_name']); ?></td>
                            <td><?php echo (int)$row['max_flats']; ?></td>
                            <td><?php echo number_format($row['amount'], 2); ?></td>
                            <td><?php echo date('d M Y', strtotime($row['start_date'])); ?></td>
                            <td><?php echo date('d M Y', strtotime($row['end_date'])); ?></td>
                            <td>
                                <span class="badge badge-<?php echo $row['status']; ?>">
                                    <?php echo ucfirst($row['status']); ?>
                                </span>
                            </td>
                            <td>
                                <button class="btn btn-sm btn-outline-primary edit-sub-btn"
                                    data-id="<?php echo (int)$row['id']; ?>"
                                    data-society="<?php echo (int)$row['society_id']; ?>"
                                    data-plan="<?php echo htmlspecialchars($row['plan_name']); ?>"
                                    data-maxflats="<?php echo (int)$row['max_flats']; ?>"
                                    data-amount="<?php echo $row['amount']; ?>"
                                    data-start="<?php echo $row['start_date']; ?>"
                                    data-end="<?php echo $row['end_date']; ?>"
                                    data-status="<?php echo $row['status']; ?>"
                                    title="Edit">
                                    <i class="fas fa-edit"></i>
                                </button>
                            </td>
                        </tr>
                        <?php endwhile; ?>
                    <?php else: ?>
                        <tr><td colspan="9" class="text-center text-muted py-4">No subscriptions found.</td></tr>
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

<!-- Add Subscription Modal -->
<div class="modal fade" id="addSubModal" tabindex="-1">
    <div class="modal-dialog">
        <div class="modal-content">
            <div class="modal-header">
                <h5 class="modal-title"><i class="fas fa-plus me-2"></i>New Subscription</h5>
                <button type="button" class="btn-close" data-bs-dismiss="modal"></button>
            </div>
            <form method="POST">
                <div class="modal-body">
                    <input type="hidden" name="action" value="create">
                    <div class="mb-3">
                        <label class="form-label">Society <span class="text-danger">*</span></label>
                        <select name="society_id" class="form-select" required>
                            <option value="">Select Society</option>
                            <?php $societyList->data_seek(0); while ($s = $societyList->fetch_assoc()): ?>
                                <option value="<?php echo (int)$s['id']; ?>"><?php echo htmlspecialchars($s['name']); ?></option>
                            <?php endwhile; ?>
                        </select>
                    </div>
                    <div class="mb-3">
                        <label class="form-label">Plan Name <span class="text-danger">*</span></label>
                        <input type="text" name="plan_name" class="form-control" placeholder="e.g. Basic, Pro, Enterprise" required>
                    </div>
                    <div class="row g-3">
                        <div class="col-md-6 mb-3">
                            <label class="form-label">Max Flats</label>
                            <input type="number" name="max_flats" class="form-control" value="50" min="1">
                        </div>
                        <div class="col-md-6 mb-3">
                            <label class="form-label">Amount (INR)</label>
                            <input type="number" name="amount" class="form-control" step="0.01" value="0" min="0">
                        </div>
                    </div>
                    <div class="row g-3">
                        <div class="col-md-6 mb-3">
                            <label class="form-label">Start Date <span class="text-danger">*</span></label>
                            <input type="date" name="start_date" class="form-control" required>
                        </div>
                        <div class="col-md-6 mb-3">
                            <label class="form-label">End Date <span class="text-danger">*</span></label>
                            <input type="date" name="end_date" class="form-control" required>
                        </div>
                    </div>
                </div>
                <div class="modal-footer">
                    <button type="button" class="btn btn-secondary" data-bs-dismiss="modal">Cancel</button>
                    <button type="submit" class="btn btn-xrda3">Create</button>
                </div>
            </form>
        </div>
    </div>
</div>

<!-- Edit Subscription Modal -->
<div class="modal fade" id="editSubModal" tabindex="-1">
    <div class="modal-dialog">
        <div class="modal-content">
            <div class="modal-header">
                <h5 class="modal-title"><i class="fas fa-edit me-2"></i>Edit Subscription</h5>
                <button type="button" class="btn-close" data-bs-dismiss="modal"></button>
            </div>
            <form method="POST">
                <div class="modal-body">
                    <input type="hidden" name="action" value="update">
                    <input type="hidden" name="sub_id" id="edit_sub_id">
                    <div class="mb-3">
                        <label class="form-label">Plan Name <span class="text-danger">*</span></label>
                        <input type="text" name="plan_name" id="edit_plan_name" class="form-control" required>
                    </div>
                    <div class="row g-3">
                        <div class="col-md-6 mb-3">
                            <label class="form-label">Max Flats</label>
                            <input type="number" name="max_flats" id="edit_max_flats" class="form-control" min="1">
                        </div>
                        <div class="col-md-6 mb-3">
                            <label class="form-label">Amount (INR)</label>
                            <input type="number" name="amount" id="edit_amount" class="form-control" step="0.01" min="0">
                        </div>
                    </div>
                    <div class="row g-3">
                        <div class="col-md-6 mb-3">
                            <label class="form-label">Start Date <span class="text-danger">*</span></label>
                            <input type="date" name="start_date" id="edit_start_date" class="form-control" required>
                        </div>
                        <div class="col-md-6 mb-3">
                            <label class="form-label">End Date <span class="text-danger">*</span></label>
                            <input type="date" name="end_date" id="edit_end_date" class="form-control" required>
                        </div>
                    </div>
                    <div class="mb-3">
                        <label class="form-label">Status</label>
                        <select name="status" id="edit_status" class="form-select">
                            <option value="active">Active</option>
                            <option value="trial">Trial</option>
                            <option value="expired">Expired</option>
                            <option value="cancelled">Cancelled</option>
                        </select>
                    </div>
                </div>
                <div class="modal-footer">
                    <button type="button" class="btn btn-secondary" data-bs-dismiss="modal">Cancel</button>
                    <button type="submit" class="btn btn-xrda3">Update</button>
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
    $('.edit-sub-btn').on('click', function() {
        $('#edit_sub_id').val($(this).data('id'));
        $('#edit_plan_name').val($(this).data('plan'));
        $('#edit_max_flats').val($(this).data('maxflats'));
        $('#edit_amount').val($(this).data('amount'));
        $('#edit_start_date').val($(this).data('start'));
        $('#edit_end_date').val($(this).data('end'));
        $('#edit_status').val($(this).data('status'));
        var modal = new bootstrap.Modal(document.getElementById('editSubModal'));
        modal.show();
    });
});
</script>
JS;

include __DIR__ . '/includes/footer.php';
?>
