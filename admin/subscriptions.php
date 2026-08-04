<?php
require_once __DIR__ . '/includes/auth_check.php';
require_once __DIR__ . '/../include/dbconfig.php';

$pageTitle = 'Subscriptions';

function calculateSubscription($maxFlats, $startDate, $endDate) {
    if ($maxFlats <= 50) {
        $planName = 'Basic';
        $monthlyAmount = 999;
    } elseif ($maxFlats <= 100) {
        $planName = 'Pro';
        $monthlyAmount = 1999;
    } elseif ($maxFlats <= 250) {
        $planName = 'Premium';
        $monthlyAmount = 3999;
    } else {
        $planName = 'Enterprise';
        $monthlyAmount = 6999;
    }

    $start = new DateTime($startDate);
    $end = new DateTime($endDate);

    $days = max(1, $start->diff($end)->days);
    $months = ceil($days / 30);

    $amount = $monthlyAmount * $months;

    return [$planName, $amount];
}

// Handle POST
if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $action = $_POST['action'] ?? '';

    if ($action === 'create') {
        $socId = intval($_POST['society_id'] ?? 0);
        $maxFlats = intval($_POST['max_flats'] ?? 50);
        $startDate = $_POST['start_date'] ?? '';
        $endDate = $_POST['end_date'] ?? '';

        if ($socId <= 0 || empty($startDate) || empty($endDate)) {
            $_SESSION['flash_error'] = 'All fields are required.';
        } elseif (strtotime($endDate) <= strtotime($startDate)) {
            $_SESSION['flash_error'] = 'End date must be after start date.';
        } else {
            [$planName, $amount] = calculateSubscription($maxFlats, $startDate, $endDate);

            $status = 'active';
            $stmt = $conn->prepare("INSERT INTO tbl_subscription (society_id, plan_name, max_flats, amount, start_date, end_date, status) VALUES (?, ?, ?, ?, ?, ?, ?)");
            $stmt->bind_param('isidsss', $socId, $planName, $maxFlats, $amount, $startDate, $endDate, $status);

            if ($stmt->execute()) {
                $upStmt = $conn->prepare("UPDATE tbl_society SET subscription_plan = ? WHERE id = ?");
                $upStmt->bind_param('si', $planName, $socId);
                $upStmt->execute();
                $upStmt->close();

                $_SESSION['flash_success'] = 'Subscription created successfully.';
            } else {
                $_SESSION['flash_error'] = 'Failed to create subscription.';
            }
            $stmt->close();
        }
        header('Location: subscriptions.php');
        exit;
    }

    if ($action === 'update') {
        $subId = intval($_POST['sub_id'] ?? 0);
        $maxFlats = intval($_POST['max_flats'] ?? 50);
        $startDate = $_POST['start_date'] ?? '';
        $endDate = $_POST['end_date'] ?? '';
        $status = $_POST['status'] ?? 'active';

        if ($subId <= 0 || empty($startDate) || empty($endDate)) {
            $_SESSION['flash_error'] = 'All fields are required.';
        } elseif (strtotime($endDate) <= strtotime($startDate)) {
            $_SESSION['flash_error'] = 'End date must be after start date.';
        } elseif (!in_array($status, ['active', 'expired', 'cancelled', 'trial'])) {
            $_SESSION['flash_error'] = 'Invalid status.';
        } else {
            [$planName, $amount] = calculateSubscription($maxFlats, $startDate, $endDate);

            $stmt = $conn->prepare("UPDATE tbl_subscription SET plan_name = ?, max_flats = ?, amount = ?, start_date = ?, end_date = ?, status = ? WHERE id = ?");
            $stmt->bind_param('sidsssi', $planName, $maxFlats, $amount, $startDate, $endDate, $status, $subId);

            if ($stmt->execute()) {
                $_SESSION['flash_success'] = 'Subscription updated successfully.';
            } else {
                $_SESSION['flash_error'] = 'Failed to update subscription.';
            }
            $stmt->close();
        }
        header('Location: subscriptions.php');
        exit;
    }

    if ($action === 'delete') {
        $subId = intval($_POST['sub_id'] ?? 0);

        if ($subId > 0) {
            $stmt = $conn->prepare("DELETE FROM tbl_subscription WHERE id = ?");
            $stmt->bind_param('i', $subId);

            if ($stmt->execute()) {
                $_SESSION['flash_success'] = 'Subscription deleted successfully.';
            } else {
                $_SESSION['flash_error'] = 'Failed to delete subscription.';
            }

            $stmt->close();
        }

        header('Location: subscriptions.php');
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
.plan-basic{
    display:inline-block;
    padding:5px 12px;
    background:#eff6ff;
    color:#2563eb;
    border:1px solid #bfdbfe;
    border-radius:20px;
    font-size:11px;
    font-weight:700;
}

.plan-pro{
    display:inline-block;
    padding:5px 12px;
    background:#ecfdf5;
    color:#059669;
    border:1px solid #a7f3d0;
    border-radius:20px;
    font-size:11px;
    font-weight:700;
}

.plan-premium{
    display:inline-block;
    padding:5px 12px;
    background:#fef3c7;
    color:#d97706;
    border:1px solid #fde68a;
    border-radius:20px;
    font-size:11px;
    font-weight:700;
}

.plan-enterprise{
    display:inline-block;
    padding:5px 12px;
    background:#f3e8ff;
    color:#7c3aed;
    border:1px solid #d8b4fe;
    border-radius:20px;
    font-size:11px;
    font-weight:700;
}
.table-card tbody td {
    font-size: 14px;
    color: #141c23;
    padding: 11px 18px;
    border-bottom: 1px solid #f3f4f6;
    vertical-align: middle;
}
.society-link {
    color: #185FA5;
    font-weight: 600;
    text-decoration: none;
}
.society-link:hover {
    text-decoration: underline;
}
.btn-xrda3{
    background: #185FA5;
    border-color: #185FA5;
    color: #fff;
    font-weight: 600;
}
.btn-xrda3:hover{
    background: #144d87;
    border-color: #144d87;
    color: #fff;
}
.badge{
    padding: 6px 12px;
    border-radius: 999px;
    font-size: 12px;
    font-weight: 600;
    display: inline-block;
}
.badge-active{
    background: #dcfce7;
    color: #15803d;
}
.badge-expired,
.badge-inactive{
    background: #fee2e2;
    color: #dc2626;
}
.badge-trial{
    background: #fef3c7;
    color: #d97706;
}
.badge-cancelled{
    background: #e5e7eb;
    color: #232e3d;
}
.btn-outline-danger{
    color:#dc2626;
    border-color:#dc2626;
}
.edit-sub-btn,
.text-danger{
    border:none;
    background:none;
    box-shadow:none;
    outline:none;
    padding:0;
    margin:0;
}

.edit-sub-btn{
    color:#185FA5;
    font-size:15px;
}

.text-danger{
    color:#dc2626;
    font-size:15px;
}

.edit-sub-btn:hover{
    color:#0f4f8c;
}

.text-danger:hover{
    color:#b91c1c;
}
.btn-outline-danger:hover{
    background:#dc2626;
    color:#fff;
}
.action-buttons{
    display:flex;
    gap:8px;
    align-items:center;
}
.action-buttons form{
    margin:0;
}
</style>

<div class="flex items-center justify-between mb-8 -mt-4">
    <div>
        <h1 class="text-xl font-bold text-slate-800">Subscription</h1>
        <p class="text-sm text-slate-500 mt-0.5">Subscription of Societies</p>
    </div>

    <button type="button" class="btn btn-primary" data-bs-toggle="modal" data-bs-target="#addSubModal">
        <i class="fas fa-plus me-1"></i>New Subscription
    </button>
</div>

<div class="card table-card">
    <div class="card-body p-0">
        <div class="table-responsive">
            <table class="table table-hover mb-0">
                <thead>
                    <tr>
                        <th>Sr No.</th>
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
                                    <a href="society_detail.php?id=<?php echo (int)$row['society_id']; ?>" class="society-link">
                                        <?php echo htmlspecialchars($row['society_name']); ?>
                                    </a>
                                </td>
<td>
<?php
$planClass = '';

if ($row['plan_name'] === 'Basic') {
    $planClass = 'plan-basic';
} elseif ($row['plan_name'] === 'Pro') {
    $planClass = 'plan-pro';
} elseif ($row['plan_name'] === 'Premium') {
    $planClass = 'plan-premium';
} elseif ($row['plan_name'] === 'Enterprise') {
    $planClass = 'plan-enterprise';
}
?>

<span class="<?php echo $planClass; ?>">
    <?php echo htmlspecialchars($row['plan_name']); ?>
</span>
</td>
                                <td><?php echo (int)$row['max_flats']; ?></td>
                                <td>₹<?php echo number_format($row['amount'], 2); ?></td>
                                <td><?php echo date('d M Y', strtotime($row['start_date'])); ?></td>
                                <td><?php echo date('d M Y', strtotime($row['end_date'])); ?></td>
                                <td>
                                    <span class="badge badge-<?php echo strtolower($row['status']); ?>">
                                        <?php echo ucfirst($row['status']); ?>
                                    </span>
                                </td>
                                <td>
                                    <div class="action-buttons">
                                        <button type="button"
                                            class="btn btn-sm edit-sub-btn"
                                            data-id="<?php echo (int)$row['id']; ?>"
                                            data-maxflats="<?php echo (int)$row['max_flats']; ?>"
                                            data-start="<?php echo $row['start_date']; ?>"
                                            data-end="<?php echo $row['end_date']; ?>"
                                            data-status="<?php echo $row['status']; ?>"
                                            title="Edit">
                                            <i class="fas fa-edit"></i>
                                        </button>

                                        <form method="POST" onsubmit="return confirm('Are you sure you want to delete this subscription?');">
                                            <input type="hidden" name="action" value="delete">
                                            <input type="hidden" name="sub_id" value="<?php echo (int)$row['id']; ?>">
                                            <button type="submit" class="btn btn-sm text-danger" title="Delete">
                                                <i class="fas fa-trash"></i>
                                            </button>
                                        </form>
                                    </div>
                                </td>
                            </tr>
                        <?php endwhile; ?>
                    <?php else: ?>
                        <tr>
                            <td colspan="9" class="text-center text-muted py-4">No subscriptions found.</td>
                        </tr>
                    <?php endif; ?>
                </tbody>
            </table>
        </div>
    </div>
</div>

<!-- Add Subscription Modal -->
<div class="modal fade" id="addSubModal" tabindex="-1">
    <div class="modal-dialog">
        <div class="modal-content">
            <div class="modal-header">
                <h5 class="modal-title">New Subscription</h5>
                <button type="button" class="btn-close" data-bs-dismiss="modal"></button>
            </div>

            <form method="POST" class="submit-loading-form">
                <div class="modal-body">
                    <input type="hidden" name="action" value="create">

                    <div class="mb-3">
                        <label class="form-label">Society <span class="text-danger">*</span></label>
                        <select name="society_id" class="form-select" required>
                            <option value="">Select Society</option>
                            <?php $societyList->data_seek(0); while ($s = $societyList->fetch_assoc()): ?>
                                <option value="<?php echo (int)$s['id']; ?>">
                                    <?php echo htmlspecialchars($s['name']); ?>
                                </option>
                            <?php endwhile; ?>
                        </select>
                    </div>

                    <div class="mb-3 text-center">
    <label class="form-label d-block">Max Flats</label>
    <input type="number" name="max_flats" class="form-control mx-auto text-center" style="max-width:180px;" min="1">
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

                    <small class="text-muted">
                        Plan and amount will be calculated automatically.
                    </small>
                </div>

                <div class="modal-footer">
                    <button type="button" class="btn btn-secondary" data-bs-dismiss="modal">Cancel</button>
                    <button type="submit" class="btn btn-xrda3" data-loading-text="Creating...">Create</button>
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
                <h5 class="modal-title">Edit Subscription</h5>
                <button type="button" class="btn-close" data-bs-dismiss="modal"></button>
            </div>

           <form method="POST" class="submit-loading-form">
                <div class="modal-body">
                    <input type="hidden" name="action" value="update">
                    <input type="hidden" name="sub_id" id="edit_sub_id">

                    <div class="mb-3 text-center">
    <label class="form-label d-block">Max Flats</label>
    <input type="number" name="max_flats" id="edit_max_flats" class="form-control mx-auto text-center" style="max-width:180px;" min="1">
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

                    <small class="text-muted">
                        Plan and amount will be calculated automatically.
                    </small>
                </div>

                <div class="modal-footer">
                    <button type="button" class="btn btn-secondary" data-bs-dismiss="modal">Cancel</button>
                   <button type="submit" class="btn btn-xrda3" data-loading-text="Updating...">Update</button>
                </div>
            </form>
        </div>
    </div>
</div>

<script>
document.addEventListener('DOMContentLoaded', function () {

    document.querySelectorAll('.edit-sub-btn').forEach(function(btn){

        btn.addEventListener('click', function(){

            document.getElementById('edit_sub_id').value = this.dataset.id;
            document.getElementById('edit_max_flats').value = this.dataset.maxflats;
            document.getElementById('edit_start_date').value = this.dataset.start;
            document.getElementById('edit_end_date').value = this.dataset.end;
            document.getElementById('edit_status').value = this.dataset.status;

            var modal = new bootstrap.Modal(document.getElementById('editSubModal'));
            modal.show();

        });

    });

});
document.querySelectorAll('.submit-loading-form').forEach(function(form){
    form.addEventListener('submit', function(){
        var btn = form.querySelector('button[type="submit"]');
        if (btn) {
            btn.innerText = btn.getAttribute('data-loading-text');
            btn.disabled = true;
        }
    });
});
</script>

<?php
$conn->close();
include __DIR__ . '/includes/footer.php';
?>