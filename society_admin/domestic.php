<?php
require_once 'includes/auth_check.php';
require_once __DIR__ . '/../include/dbconfig.php';
require_once __DIR__ . '/../include/helpers.php';

// Define session variables
$society_id = $_SESSION['society_id'] ?? 0;
$admin_id   = $_SESSION['user_id'] ?? 0;

// Filtering and Pagination
$filter   = $_GET['filter'] ?? 'all';
$search   = trim($_GET['search'] ?? '');
$page     = max(1, intval($_GET['page'] ?? 1));
$per_page = 15;
$offset   = ($page - 1) * $per_page;

// Build Dynamic Where
$where  = "society_id = ?";
$params = [$society_id];
$types  = 'i';

if ($filter === 'verified') {
    $where .= " AND is_verified = 1";
} elseif ($filter === 'unverified') {
    $where .= " AND is_verified = 0";
} elseif ($filter === 'maid') {
    $where .= " AND staff_type = 'maid'";
} elseif ($filter === 'driver') {
    $where .= " AND staff_type = 'driver'";
} elseif ($filter === 'cook') {
    $where .= " AND staff_type = 'cook'";
} elseif ($filter === 'inactive') {
    $where .= " AND status = 'inactive'";
}

if ($search !== '') {
    $where .= " AND (name LIKE ? OR phone LIKE ?)";
    $search_param = '%' . $search . '%';
    $params[] = $search_param;
    $params[] = $search_param;
    $types .= 'ss';
}

// Count filtered
$stmt = $conn->prepare("SELECT COUNT(*) as cnt FROM tbl_domestic_staff WHERE $where");
$stmt->bind_param($types, ...$params);
$stmt->execute();
$filtered_total = $stmt->get_result()->fetch_assoc()['cnt'] ?? 0;
$stmt->close();

$total_pages = max(1, ceil($filtered_total / $per_page));

// Fetch Data
$query = "SELECT id, name, phone, photo, staff_type, id_proof_type, id_proof_number,
                 address, is_verified, status, created_at
          FROM tbl_domestic_staff
          WHERE $where
          ORDER BY created_at ASC
          LIMIT ? OFFSET ?";

$stmt = $conn->prepare($query);
$final_params = array_merge($params, [$per_page, $offset]);
$final_types  = $types . 'ii';
$stmt->bind_param($final_types, ...$final_params);
$stmt->execute();
$staffList = $stmt->get_result()->fetch_all(MYSQLI_ASSOC);
$stmt->close();

require_once 'includes/header.php';
require_once 'includes/sidebar.php';

$staffTypeColors = [
    'maid'   => 'badge-type-maid',
    'driver' => 'badge-type-driver',
    'cook'   => 'badge-type-cook',
];
$statusColors = [
    'active'   => 'badge-status-active',
    'inactive' => 'badge-status-inactive',
];
?>

<style>
    :root {
        --brand-300: #93c5fd;
        --brand-400: #60a5fa;
        --brand-500: #3b82f6;
        --brand-600: #2563eb;
        --brand-50: #eff6ff;
        --brand-700: #1d4ed8;
        --cyan-50: #ecfeff;
        --cyan-700: #0e7490;
        --purple-50: #faf5ff;
        --purple-700: #7e22ce;
        --emerald-50: #ecfdf5;
        --emerald-700: #047857;
        --red-50: #fef2f2;
        --red-700: #b91c1c;
        --amber-50: #fffbeb;
        --amber-700: #b45309;
        --slate-50: #f8fafc;
        --slate-100: #f1f5f9;
        --slate-200: #e2e8f0;
        --slate-300: #cbd5e1;
        --slate-400: #94a3b8;
        --slate-500: #64748b;
        --slate-600: #475569;
        --slate-700: #334155;
        --slate-800: #1e293b;
    }

    .page-header {
        display: flex;
        align-items: center;
        justify-content: space-between;
        margin-bottom: 1.5rem;
    }

    .page-title {
        font-size: 1.25rem;
        line-height: 1.75rem;
        font-weight: 700;
        color: var(--slate-800);
    }

    .page-subtitle {
        font-size: 0.875rem;
        line-height: 1.25rem;
        color: var(--slate-500);
        margin-top: 0.125rem;
    }

    .card {
        background-color: #fff;
        border-radius: 1rem;
        box-shadow: 0 10px 15px -3px rgba(0,0,0,0.1), 0 4px 6px -4px rgba(0,0,0,0.1);
        border: 1px solid var(--slate-100);
        overflow: hidden;
    }

    .card-header {
        display: flex;
        align-items: center;
        justify-content: space-between;
        padding: 0.875rem 1.25rem;
        border-bottom: 1px solid var(--slate-100);
    }

    .card-title {
        font-size: 0.875rem;
        line-height: 1.25rem;
        font-weight: 600;
        color: var(--slate-800);
        text-transform: uppercase;
        letter-spacing: -0.015em;
    }

    .back-link {
        text-decoration: none;
        margin-right: 0.5rem;
        color: var(--slate-400);
        transition: color 0.15s ease;
    }

    .back-link:hover {
        color: var(--slate-600);
    }

    .search-form {
        display: flex;
        gap: 0.5rem;
    }

    .search-input {
        width: 14rem;
        border: 1px solid var(--slate-200);
        border-radius: 0.75rem;
        padding: 0.375rem 0.75rem;
        font-size: 0.875rem;
        outline: none;
    }

    .search-input:focus {
        border-color: var(--brand-400);
    }

    .search-btn {
        padding: 0.375rem 0.875rem;
        border-radius: 0.75rem;
        background-color: var(--brand-500);
        color: #fff;
        font-size: 0.875rem;
        border: none;
        cursor: pointer;
        transition: background-color 0.15s ease;
    }

    .search-btn:hover {
        background-color: var(--brand-600);
    }

    .table-wrap {
        overflow-x: auto;
    }

    .data-table {
        width: 100%;
        border-collapse: collapse;
    }

    .table-head-row {
        background-color: rgba(248, 250, 252, 0.5);
    }

    .th-cell {
        text-align: left;
        font-size: 11px;
        font-weight: 600;
        color: var(--slate-400);
        text-transform: uppercase;
        letter-spacing: 0.02em;
        padding: 1rem 0.75rem;
    }

    .th-cell.th-first {
        padding-left: 1.25rem;
    }

    .empty-row td {
        text-align: center;
        color: var(--slate-400);
        padding: 2.5rem 0;
        font-size: 0.875rem;
    }

    .table-row {
        border-bottom: 1px solid var(--slate-50);
        transition: background-color 0.15s ease;
    }

    .table-row:hover {
        background-color: rgba(248, 250, 252, 0.5);
    }

    .td-serial {
        padding: 0.75rem 1.25rem;
        font-size: 0.75rem;
        color: var(--slate-400);
    }

    .td-cell {
        padding: 0.75rem;
    }

    .photo-img {
        width: 2.25rem;
        height: 2.25rem;
        border-radius: 9999px;
        object-fit: cover;
        border: 1px solid var(--slate-200);
        cursor: pointer;
        transition: box-shadow 0.15s ease;
    }

    .photo-img:hover {
        box-shadow: 0 0 0 2px var(--brand-300);
    }

    .photo-placeholder {
        width: 2.25rem;
        height: 2.25rem;
        border-radius: 9999px;
        background-color: var(--slate-100);
        display: flex;
        align-items: center;
        justify-content: center;
        color: var(--slate-400);
    }

    .photo-placeholder i {
        font-size: 0.75rem;
    }

    .name-text {
        font-weight: 600;
        font-size: 0.875rem;
        color: var(--slate-700);
    }

    .phone-text {
        font-size: 0.875rem;
        color: var(--slate-500);
    }

    .badge {
        padding: 0.125rem 0.5rem;
        border-radius: 0.375rem;
        font-size: 10px;
        font-weight: 700;
        text-transform: uppercase;
    }

    .badge-default {
        background-color: var(--slate-100);
        color: var(--slate-600);
    }

    .badge-type-maid {
        background-color: var(--brand-50);
        color: var(--brand-700);
    }

    .badge-type-driver {
        background-color: var(--cyan-50);
        color: var(--cyan-700);
    }

    .badge-type-cook {
        background-color: var(--purple-50);
        color: var(--purple-700);
    }

    .badge-verified {
        background-color: var(--emerald-50);
        color: var(--emerald-700);
    }

    .badge-unverified {
        background-color: var(--amber-50);
        color: var(--amber-700);
    }

    .badge-status-active {
        background-color: var(--emerald-50);
        color: var(--emerald-700);
    }

    .badge-status-inactive {
        background-color: var(--red-50);
        color: var(--red-700);
    }

    .badge i {
        margin-right: 0.25rem;
    }

    .td-date {
        padding: 0.75rem;
        font-size: 0.75rem;
        color: var(--slate-400);
    }

    .pagination {
        display: flex;
        align-items: center;
        justify-content: center;
        gap: 0.25rem;
        padding: 1rem 0;
        border-top: 1px solid var(--slate-100);
        background-color: rgba(248, 250, 252, 0.3);
    }

    .page-link {
        padding: 0.375rem 0.75rem;
        border-radius: 0.5rem;
        font-size: 0.75rem;
        font-weight: 500;
        text-decoration: none;
        color: var(--slate-600);
        transition: background-color 0.15s ease;
    }

    .page-link:hover {
        background-color: var(--slate-100);
    }

    .page-link-disabled {
        color: var(--slate-300);
        pointer-events: none;
    }

    .page-num {
        width: 2rem;
        height: 2rem;
        border-radius: 0.5rem;
        display: flex;
        align-items: center;
        justify-content: center;
        font-size: 0.75rem;
        font-weight: 600;
        text-decoration: none;
        color: var(--slate-500);
    }

    .page-num:hover {
        background-color: var(--slate-100);
    }

    .page-num-active {
        background-color: var(--brand-500);
        color: #fff;
    }
</style>

<div class="page-header">
    <div>
        <h1 class="page-title">Domestic Staff</h1>
        <p class="page-subtitle">Total domestic staff registered</p>
    </div>
</div>

<?php
$filterLabels = [
    'all'        => 'All Staff',
    'verified'   => 'Verified Staff',
    'unverified' => 'Unverified Staff',
    'maid'       => 'Maids',
    'driver'     => 'Drivers',
    'cook'       => 'Cooks',
    'inactive'   => 'Inactive Staff',
];
$tableHeading = strtoupper($filterLabels[$filter] ?? 'All Staff');
?>

<div class="card">
    <div class="card-header">
        <h3 class="card-title">
            <?php if ($filter !== 'all'): ?>
                <a href="domestic_staff.php" class="back-link"><i class="fas fa-arrow-left"></i></a>
            <?php endif; ?>
            <?php echo $tableHeading; ?>
        </h3>
        <form method="GET" class="search-form">
            <input type="hidden" name="filter" value="<?php echo htmlspecialchars($filter); ?>">
            <input type="text" name="search" placeholder="Search name or phone..."
                   value="<?php echo htmlspecialchars($search); ?>"
                   class="search-input">
            <button type="submit" class="search-btn">
                <i class="fa-solid fa-search"></i>
            </button>
        </form>
    </div>

    <div class="table-wrap">
        <table class="data-table">
            <thead>
                <tr class="table-head-row">
                    <th class="th-cell th-first">Sr No.</th>
                    <th class="th-cell">Photo</th>
                    <th class="th-cell">Name</th>
                    <th class="th-cell">Phone</th>
                    <th class="th-cell">Staff Type</th>
                    <th class="th-cell">Verified</th>
                    <th class="th-cell">Status</th>
                    <th class="th-cell">Date</th>
                </tr>
            </thead>
            <tbody>
                <?php if (empty($staffList)): ?>
                    <tr class="empty-row"><td colspan="8">No domestic staff found</td></tr>
                <?php else: foreach ($staffList as $i => $s): ?>
                <tr class="table-row">
                    <td class="td-serial"><?php echo $offset + $i + 1; ?></td>
                    <td class="td-cell">
                        <?php if (!empty($s['photo'])): ?>
                            <a href="<?php echo htmlspecialchars($s['photo']); ?>" target="_blank" rel="noopener noreferrer" title="View photo">
                                <img src="<?php echo htmlspecialchars($s['photo']); ?>" alt="" class="photo-img">
                            </a>
                        <?php else: ?>
                            <div class="photo-placeholder">
                                <i class="fa-solid fa-user"></i>
                            </div>
                        <?php endif; ?>
                    </td>
                    <td class="td-cell">
                        <span class="name-text"><?php echo htmlspecialchars($s['name']); ?></span>
                    </td>
                    <td class="td-cell phone-text"><?php echo htmlspecialchars($s['phone']); ?></td>
                    <td class="td-cell">
                        <span class="badge <?php echo $staffTypeColors[$s['staff_type']] ?? 'badge-default'; ?>">
                            <?php echo ucfirst($s['staff_type']); ?>
                        </span>
                    </td>
                    <td class="td-cell">
                        <?php if ((int)$s['is_verified'] === 1): ?>
                            <span class="badge badge-verified">
                                <i class="fa-solid fa-check"></i>Verified
                            </span>
                        <?php else: ?>
                            <span class="badge badge-unverified">
                                <i class="fa-solid fa-clock"></i>Unverified
                            </span>
                        <?php endif; ?>
                    </td>
                    <td class="td-cell">
                        <span class="badge <?php echo $statusColors[$s['status']] ?? 'badge-default'; ?>">
                            <?php echo ucfirst($s['status']); ?>
                        </span>
                    </td>
                    <td class="td-date"><?php echo date('M d, Y', strtotime($s['created_at'])); ?></td>
                </tr>
                <?php endforeach; endif; ?>
            </tbody>
        </table>
    </div>

    <?php if ($total_pages > 1): ?>
    <div class="pagination">
        <a href="?filter=<?php echo $filter; ?>&search=<?php echo urlencode($search); ?>&page=<?php echo max(1,$page-1); ?>" class="page-link <?php echo $page <= 1 ? 'page-link-disabled' : ''; ?>">Prev</a>
        <?php for ($p = max(1, $page - 2); $p <= min($total_pages, $page + 2); $p++): ?>
            <a href="?filter=<?php echo $filter; ?>&search=<?php echo urlencode($search); ?>&page=<?php echo $p; ?>" class="page-num <?php echo $p === $page ? 'page-num-active' : ''; ?>"><?php echo $p; ?></a>
        <?php endfor; ?>
        <a href="?filter=<?php echo $filter; ?>&search=<?php echo urlencode($search); ?>&page=<?php echo min($total_pages,$page+1); ?>" class="page-link <?php echo $page >= $total_pages ? 'page-link-disabled' : ''; ?>">Next</a>
    </div>
    <?php endif; ?>
</div>

<?php require_once 'includes/footer.php'; ?>