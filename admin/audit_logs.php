<?php
require_once __DIR__ . '/includes/auth_check.php';
require_once __DIR__ . '/../include/dbconfig.php';

$pageTitle = 'Audit Logs';

// Filters
$filterSociety = intval($_GET['society_id'] ?? 0);
$filterDateFrom = $_GET['date_from'] ?? '';
$filterDateTo = $_GET['date_to'] ?? '';
$filterAction = trim($_GET['action_filter'] ?? '');

// Pagination
$page = max(1, intval($_GET['page'] ?? 1));
$perPage = 20;
$offset = ($page - 1) * $perPage;

// Build WHERE
$where = ' WHERE 1=1';
$params = [];
$types = '';

if ($filterSociety > 0) {
    $where .= ' AND al.society_id = ?';
    $params[] = $filterSociety;
    $types .= 'i';
}
if ($filterDateFrom !== '') {
    $where .= ' AND al.created_at >= ?';
    $params[] = $filterDateFrom . ' 00:00:00';
    $types .= 's';
}
if ($filterDateTo !== '') {
    $where .= ' AND al.created_at <= ?';
    $params[] = $filterDateTo . ' 23:59:59';
    $types .= 's';
}
if ($filterAction !== '') {
    $where .= ' AND al.action LIKE ?';
    $likeAction = '%' . $filterAction . '%';
    $params[] = $likeAction;
    $types .= 's';
}

// Count
$countSql = "SELECT COUNT(*) AS cnt FROM tbl_audit_log al" . $where;
$countStmt = $conn->prepare($countSql);
if ($types) {
    $countStmt->bind_param($types, ...$params);
}
$countStmt->execute();
$totalRows = $countStmt->get_result()->fetch_assoc()['cnt'];
$countStmt->close();
$totalPages = max(1, ceil($totalRows / $perPage));

// Fetch
$sql = "SELECT al.*,
    s.name AS society_name,
    adm.name AS admin_name,
    u.name AS user_name, u.phone AS user_phone
    FROM tbl_audit_log al
    LEFT JOIN tbl_society s ON al.society_id = s.id
    LEFT JOIN tbl_admin adm ON al.admin_id = adm.id
    LEFT JOIN tbl_user u ON al.user_id = u.id"
    . $where . " ORDER BY al.created_at DESC LIMIT ? OFFSET ?";

$fetchTypes = $types . 'ii';
$fetchParams = array_merge($params, [$perPage, $offset]);
$fetchStmt = $conn->prepare($sql);
$fetchStmt->bind_param($fetchTypes, ...$fetchParams);
$fetchStmt->execute();
$logs = $fetchStmt->get_result();
$fetchStmt->close();

// Societies for filter dropdown
$societyList = $conn->query("SELECT id, name FROM tbl_society ORDER BY name");

// Build query string for pagination
$qsParams = [];
if ($filterSociety > 0) $qsParams['society_id'] = $filterSociety;
if ($filterDateFrom) $qsParams['date_from'] = $filterDateFrom;
if ($filterDateTo) $qsParams['date_to'] = $filterDateTo;
if ($filterAction) $qsParams['action_filter'] = $filterAction;
$qsBase = http_build_query($qsParams);

include __DIR__ . '/includes/header.php';
include __DIR__ . '/includes/sidebar.php';
?>
<style>
    .table-card table {
    width: 100%;
    border-collapse: collapse;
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
.btn-filter {
    background: #2563eb;
    border-color: #2563eb;
    color: #fff;
    font-weight: 600;
    padding: 6px 18px;
    border-radius: 8px;
    transition: all .2s ease;
}

.btn-filter:hover {
    background: #1d4ed8;
    border-color: #1d4ed8;
    color: #fff;
}
</style>
<div class="flex items-center justify-between mb-8 -mt-4">
    <div>
        <h1 class="text-xl font-bold text-slate-800">Audit Logs</h1>
        <p class="text-sm text-slate-500 mt-0.5"> System Logs</p>
    </div>
</div>

<!-- Filters -->
<div class="filter-bar">
   <form method="GET" class="row gx-4 gy-3 align-items-end">
        <div class="col-md-3">
            <label class="form-label small text-muted">Society</label>
            <select name="society_id" class="form-select form-select-sm">
                <option value="0">All Societies</option>
                <?php while ($s = $societyList->fetch_assoc()): ?>
                    <option value="<?php echo (int)$s['id']; ?>" <?php echo $filterSociety === (int)$s['id'] ? 'selected' : ''; ?>>
                        <?php echo htmlspecialchars($s['name']); ?>
                    </option>
                <?php endwhile; ?>
            </select>
        </div>
        <div class="col-md-2">
            <label class="form-label small text-muted">From Date</label>
            <input type="date" name="date_from" class="form-control form-control-sm" value="<?php echo htmlspecialchars($filterDateFrom); ?>">
        </div>
        <div class="col-md-2">
            <label class="form-label small text-muted">To Date</label>
            <input type="date" name="date_to" class="form-control form-control-sm" value="<?php echo htmlspecialchars($filterDateTo); ?>">
        </div>
        <div class="col-md-2">
            <label class="form-label small text-muted">Action</label>
            <input type="text" name="action_filter" class="form-control form-control-sm" placeholder="e.g. login, create"
                   value="<?php echo htmlspecialchars($filterAction); ?>">
        </div>
        <div class="col-md-3">
            <button type="submit" class="btn btn-sm btn-filter">
    <i class="fas fa-filter me-1"></i> Filter
</button>
            <a href="audit_logs.php" class="btn btn-sm btn-outline-secondary ms-1">Clear</a>
        </div>
    </form>
</div>

<div class="card table-card">
    <div class="card-body p-0">
        <div class="table-responsive">
            <table class="table table-hover table-sm mb-0">
                <thead>
                    <tr>
                        <th>Timestamp</th>
                        <th>Society</th>
                        <th>User / Admin</th>
                        <th>Action</th>
                        <th>Entity</th>
                        <th>Details</th>
                        <th>IP</th>
                    </tr>
                </thead>
                <tbody>
                    <?php if ($logs->num_rows > 0): ?>
                        <?php while ($row = $logs->fetch_assoc()): ?>
                        <tr>
                            <td class="text-nowrap small"><?php echo date('d M Y H:i:s', strtotime($row['created_at'])); ?></td>
                            <td>
                                <?php if ($row['society_name']): ?>
                                    <a href="society_detail?id=<?php echo (int)$row['society_id']; ?>" class="text-decoration-none small">
                                        <?php echo htmlspecialchars($row['society_name']); ?>
                                    </a>
                                <?php else: ?>
                                    <span class="text-muted small">Platform</span>
                                <?php endif; ?>
                            </td>
                            <td class="small">
                                <?php if ($row['admin_name']): ?>
                                    <i class="fas fa-user-shield text-primary me-1"></i><?php echo htmlspecialchars($row['admin_name']); ?>
                                <?php elseif ($row['user_name']): ?>
                                    <i class="fas fa-user text-success me-1"></i><?php echo htmlspecialchars($row['user_name']); ?>
                                    <?php if ($row['user_phone']): ?>
                                        <span class="text-muted">(<?php echo htmlspecialchars($row['user_phone']); ?>)</span>
                                    <?php endif; ?>
                                <?php else: ?>
                                    <span class="text-muted">System</span>
                                <?php endif; ?>
                            </td>
                            <td>
                                <span class="badge bg-secondary"><?php echo htmlspecialchars($row['action']); ?></span>
                            </td>
                            <td class="small">
                                <?php if ($row['entity_type']): ?>
                                    <?php echo htmlspecialchars($row['entity_type']); ?>
                                    <?php if ($row['entity_id']): ?>
                                        <span class="text-muted">#<?php echo (int)$row['entity_id']; ?></span>
                                    <?php endif; ?>
                                <?php else: ?>
                                    <span class="text-muted">-</span>
                                <?php endif; ?>
                            </td>
                            <td class="small">
                                <?php
                                if ($row['details']) {
                                    $detailsArr = json_decode($row['details'], true);
                                    if (is_array($detailsArr)) {
                                        $parts = [];
                                        foreach ($detailsArr as $key => $val) {
                                            $parts[] = htmlspecialchars($key) . ': ' . htmlspecialchars(is_string($val) ? $val : json_encode($val));
                                        }
                                        echo '<span class="text-muted" title="' . htmlspecialchars(implode(', ', $parts)) . '">';
                                        echo mb_strimwidth(implode(', ', $parts), 0, 60, '...');
                                        echo '</span>';
                                    }
                                } else {
                                    echo '<span class="text-muted">-</span>';
                                }
                                ?>
                            </td>
                            <td class="small text-muted"><?php echo htmlspecialchars($row['ip_address'] ?? '-'); ?></td>
                        </tr>
                        <?php endwhile; ?>
                    <?php else: ?>
                        <tr><td colspan="7" class="text-center text-muted py-4">No audit logs found.</td></tr>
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
                    <a class="page-link" href="?page=<?php echo $page - 1; ?>&<?php echo $qsBase; ?>">Prev</a>
                </li>
                <?php for ($p = max(1, $page - 2); $p <= min($totalPages, $page + 2); $p++): ?>
                    <li class="page-item <?php echo $p === $page ? 'active' : ''; ?>">
                        <a class="page-link" href="?page=<?php echo $p; ?>&<?php echo $qsBase; ?>"><?php echo $p; ?></a>
                    </li>
                <?php endfor; ?>
                <li class="page-item <?php echo $page >= $totalPages ? 'disabled' : ''; ?>">
                    <a class="page-link" href="?page=<?php echo $page + 1; ?>&<?php echo $qsBase; ?>">Next</a>
                </li>
            </ul>
        </nav>
    </div>
    <?php endif; ?>
</div>

<?php
$conn->close();
include __DIR__ . '/includes/footer.php';
?>
