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
            $_SESSION['reopen_modal'] = 'addSocietyModal';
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
                $_SESSION['reopen_modal'] = 'addSocietyModal';
            }
            $stmt->close();
        }
        header('Location: societies.php');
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
        header('Location: societies.php');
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
    (SELECT sub.plan_name FROM tbl_subscription sub WHERE sub.society_id = s.id AND sub.status = 'active' ORDER BY sub.end_date ASC LIMIT 1) AS active_plan
    FROM tbl_society s" . $where . " ORDER BY s.created_at ASC LIMIT ? OFFSET ?";

$fetchStmt = $conn->prepare($sql);
$fetchTypes = $types . 'ii';
$fetchParams = array_merge($params, [$perPage, $offset]);
$fetchStmt->bind_param($fetchTypes, ...$fetchParams);
$fetchStmt->execute();
$societies = $fetchStmt->get_result();
$fetchStmt->close();

// Consume reopen modal flag
$reopenModal = $_SESSION['reopen_modal'] ?? '';
unset($_SESSION['reopen_modal']);

include __DIR__ . '/includes/header.php';
include __DIR__ . '/includes/sidebar.php';
?>
<style>
    .btn-search{
    background: transparent;
    border: 1px solid #0d6efd;
    color: #0d6efd;
}

.btn-search:hover,
.btn-search:focus,
.btn-search:active{
    background: transparent;
    border-color: #0d6efd;
    color: #0d6efd;
    box-shadow: none;
}

.btn-search i{
    color: #0d6efd;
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

.plan-badge-none{
    display:inline-block;
    padding:5px 12px;
    background:#f3f4f6;
    color:#6b7280;
    border:1px solid #d1d5db;
    border-radius:20px;
    font-size:11px;
    font-weight:700;
}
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
.action-icons{
    display:flex;
    align-items:center;
    justify-content:center;
    gap:12px;
}

.action-icons form{
    margin:0;
}

.action-icons a,
.action-icons button{
    border:0 ;
    background:transparent ;
    padding:0 ;
    line-height:1;
    box-shadow:none ;
}
.society-link {
    font-weight: 600;
    color: #185FA5;
    text-decoration: none;
}
.society-link:hover {
    text-decoration: underline;
}

</style>
<div class="flex items-center justify-between mb-8 -mt-4">
     <div>
        <h1 class="text-xl font-bold text-slate-800">Societies</h1>
      <p class="text-sm text-slate-500 mt-0.5">
     Total Registered Societies
</p>
    </div>
    <button class="btn btn-primary text-white" data-bs-toggle="modal" data-bs-target="#addSocietyModal">
    <i class="fas fa-plus me-1"></i>Add Society
</button>
</div>

<!-- Flash Messages -->
<?php if (!empty($_SESSION['flash_success'])): ?>
    <div class="alert alert-success alert-dismissible fade show" role="alert">
        <i class="fas fa-check-circle me-2"></i><?php echo htmlspecialchars($_SESSION['flash_success']); unset($_SESSION['flash_success']); ?>
        <button type="button" class="btn-close" data-bs-dismiss="alert"></button>
    </div>
<?php endif; ?>
<?php if (!empty($_SESSION['flash_error'])): ?>
    <div class="alert alert-danger alert-dismissible fade show" role="alert">
        <i class="fas fa-exclamation-circle me-2"></i><?php echo htmlspecialchars($_SESSION['flash_error']); unset($_SESSION['flash_error']); ?>
        <button type="button" class="btn-close" data-bs-dismiss="alert"></button>
    </div>
<?php endif; ?>

<!-- Search -->
<div class="d-flex justify-content-end mb-3">
    <form method="GET" class="d-flex align-items-center gap-2">
       <input
    type="text"
    name="search"
    class="form-control form-control-sm"
    placeholder="Search by Name or City"
    value="<?php echo htmlspecialchars($search); ?>"
    style="width:220px;"
>

<button type="submit" class="btn btn-sm btn-search">
    <i class="fas fa-search"></i>
</button>
    </form>
</div>

<!-- Societies Table -->
<div class="card table-card">
    <div class="card-body p-0">
        <div class="table-responsive">
           <table class="table mb-0 society-info-table">
                <thead>
                    <tr>
                        <th>Sr No.</th>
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
    <a href="society_detail.php?id=<?php echo (int)$row['id']; ?>" class="society-link">
        <?php echo htmlspecialchars($row['name']); ?>
    </a>
</td>
                            <td><?php echo htmlspecialchars($row['city'] ?? '-'); ?></td>
                           <td>
    <span class="status-badge <?php echo $row['status']; ?>">
        <?php echo ucfirst(htmlspecialchars($row['status'])); ?>
    </span>
</td>
                            <td><?php echo (int)$row['flat_count']; ?></td>
                            <td><?php echo (int)$row['resident_count']; ?></td>
                            <td>
<?php
$planClass = 'plan-badge-none';

if ($row['active_plan'] === 'Basic') {
    $planClass = 'plan-basic';
} elseif ($row['active_plan'] === 'Pro') {
    $planClass = 'plan-pro';
} elseif ($row['active_plan'] === 'Premium') {
    $planClass = 'plan-premium';
} elseif ($row['active_plan'] === 'Enterprise') {
    $planClass = 'plan-enterprise';
}
?>

<?php if ($row['active_plan']): ?>
    <span class="<?php echo $planClass; ?>">
        <?php echo htmlspecialchars($row['active_plan']); ?>
    </span>
<?php else: ?>
    <span class="plan-badge-none">None</span>
<?php endif; ?>
                            </td>
                            <td><?php echo date('d M Y', strtotime($row['created_at'])); ?></td>
                            <td>
<div class="action-icons">
        <a href="society_detail.php?id=<?php echo (int)$row['id']; ?>"
           class="text-primary"
           title="View">
            <i class="fas fa-eye"></i>
        </a>

        <?php if ($row['status'] === 'active'): ?>
            <form method="POST" action="societies.php" class="m-0 d-inline" onsubmit="return confirm('Suspend this society?');">
                <input type="hidden" name="action" value="toggle_status">
                <input type="hidden" name="society_id" value="<?php echo (int)$row['id']; ?>">
                <input type="hidden" name="new_status" value="suspended">
                <button type="submit" class="btn btn-sm border-0 text-danger" title="Suspend">
                    <i class="fas fa-ban"></i>
                </button>
            </form>
        <?php else: ?>
            <form method="POST" action="societies.php" class="m-0 d-inline" onsubmit="return confirm('Activate this society?');">
                <input type="hidden" name="action" value="toggle_status">
                <input type="hidden" name="society_id" value="<?php echo (int)$row['id']; ?>">
                <input type="hidden" name="new_status" value="active">
               <button type="submit" class="border-0 bg-transparent text-success p-0" title="Activate">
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
                        <div class="mb-3">
    <label class="form-label">Pincode</label>
    <input type="text" name="pincode" id="pincode" class="form-control" maxlength="6">
    <small id="pincodeMsg" class="text-muted"></small>
</div>
    <div class="col-md-6 mb-3">
        <label class="form-label">City</label>
        <input type="text" name="city" id="city" class="form-control" readonly>
    </div>
    <div class="col-md-6 mb-3">
        <label class="form-label">State</label>
        <input type="text" name="state" id="state" class="form-control" readonly>
    </div>
</div>


                </div>
                <div class="modal-footer">
                   <button type="button" class="btn btn-secondary text-white px-4" data-bs-dismiss="modal">
    Cancel
</button>
<button type="submit" id="createSocietyBtn" class="btn text-white px-4"
        style="background:#185FA5;border-color:#185FA5;">
    Create Society
</button>
                </div>
            </form>
        </div>
    </div>
</div>

<?php if ($reopenModal): ?>
<script>
document.addEventListener('DOMContentLoaded', function () {
    var modal = new bootstrap.Modal(document.getElementById('<?php echo htmlspecialchars($reopenModal); ?>'));
    modal.show();
});
</script>
<?php endif; ?>

<script>
document.addEventListener('DOMContentLoaded', function () {
    const pincode = document.getElementById('pincode');
    const city = document.getElementById('city');
    const state = document.getElementById('state');
    const msg = document.getElementById('pincodeMsg');

    pincode.addEventListener('input', function () {
        let pin = this.value.replace(/\D/g, '').slice(0, 6);
        this.value = pin;

        if (pin.length !== 6) {
            city.value = '';
            state.value = '';
            msg.innerText = '';
            return;
        }

        msg.innerText = 'Fetching city and state...';

        fetch('https://api.postalpincode.in/pincode/' + pin)
            .then(response => response.json())
            .then(data => {
                if (data[0].Status === 'Success') {
                    city.value = data[0].PostOffice[0].District;
                    state.value = data[0].PostOffice[0].State;
                    msg.innerText = '';
                } else {
                    city.value = '';
                    state.value = '';
                    msg.innerText = 'Invalid pincode';
                }
            })
            .catch(() => {
                msg.innerText = 'Unable to fetch pincode details';
            });
    });
});
document.addEventListener('DOMContentLoaded', function () {

    const form = document.querySelector('#addSocietyModal form');
    const btn = document.getElementById('createSocietyBtn');

    form.addEventListener('submit', function () {

        btn.disabled = true;
        btn.innerHTML = `
            <span class="spinner-border spinner-border-sm me-2"></span>
            Adding...
        `;

    });

});
const searchInput = document.querySelector('input[name="search"]');

if (searchInput) {
    searchInput.addEventListener('input', function () {
        if (this.value.trim() === '') {
            window.location.href = 'societies.php';
        }
    });
}
</script>
<?php
$conn->close();
include __DIR__ . '/includes/footer.php';
?>