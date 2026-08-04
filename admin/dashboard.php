<?php
require_once __DIR__ . '/includes/auth_check.php';
require_once __DIR__ . '/../include/dbconfig.php';

$pageTitle = 'Dashboard';

// Total Societies
$res = $conn->query("SELECT COUNT(*) AS cnt FROM tbl_society");
$totalSocieties = $res->fetch_assoc()['cnt'];

// Active Societies
$res = $conn->query("SELECT COUNT(*) AS cnt FROM tbl_society WHERE status = 'active'");
$activeSocieties = $res->fetch_assoc()['cnt'];

// Total Residents
$res = $conn->query("SELECT COUNT(*) AS cnt FROM tbl_resident WHERE status = 'approved'");
$totalResidents = $res->fetch_assoc()['cnt'];

// Total Flats
$res = $conn->query("SELECT COUNT(*) AS cnt FROM tbl_flat");
$totalFlats = $res->fetch_assoc()['cnt'];

// Active Subscriptions
$res = $conn->query("SELECT COUNT(*) AS cnt FROM tbl_subscription WHERE status = 'active'");
$activeSubscriptions = $res->fetch_assoc()['cnt'];

// Revenue
$res = $conn->query("SELECT COALESCE(SUM(amount), 0) AS total FROM tbl_subscription WHERE status IN ('active', 'expired')");
$totalRevenue = $res->fetch_assoc()['total'];

// Recent Societies
$recentSocieties = $conn->query("
    SELECT s.*,
        (SELECT COUNT(*) FROM tbl_flat f JOIN tbl_tower t ON f.tower_id = t.id WHERE t.society_id = s.id) AS flat_count,
        (SELECT COUNT(*) FROM tbl_resident r WHERE r.society_id = s.id AND r.status = 'approved') AS resident_count
    FROM tbl_society s
    ORDER BY s.id ASC
    LIMIT 3
");

// Click logic
$view = $_GET['view'] ?? '';
$societyId = intval($_GET['society_id'] ?? 0);

$residentList = null;
$flatList = null;

if ($view === 'all_residents') {
    $residentList = $conn->query("
        SELECT 
            r.*,
            COALESCE(r.name, u.name, '—') AS resident_name,
            COALESCE(r.phone, u.phone, '—') AS resident_phone,
           s.name AS society_name,
f.flat_number
FROM tbl_resident r
LEFT JOIN tbl_user u ON r.user_id = u.id
LEFT JOIN tbl_society s ON r.society_id = s.id
LEFT JOIN tbl_flat f ON r.flat_id = f.id
        ORDER BY r.id ASC
    ");
}

if ($view === 'residents' && $societyId > 0) {
    $stmt = $conn->prepare("
        SELECT 
            r.*,
            COALESCE(r.name, u.name, '—') AS resident_name,
            COALESCE(r.phone, u.phone, '—') AS resident_phone,
            s.name AS society_name,
f.flat_number
FROM tbl_resident r
LEFT JOIN tbl_user u ON r.user_id = u.id
LEFT JOIN tbl_society s ON r.society_id = s.id
LEFT JOIN tbl_flat f ON r.flat_id = f.id
        WHERE r.society_id = ?
        ORDER BY r.id ASC
    ");
    $stmt->bind_param("i", $societyId);
    $stmt->execute();
    $residentList = $stmt->get_result();
}

if ($view === 'all_flats') {
    $flatList = $conn->query("
        SELECT 
            f.*,
            t.name AS tower_name,
            s.name AS society_name
        FROM tbl_flat f
        JOIN tbl_tower t ON f.tower_id = t.id
        JOIN tbl_society s ON t.society_id = s.id
        ORDER BY f.id ASC
    ");
}

if ($view === 'flats' && $societyId > 0) {    $stmt = $conn->prepare("
        SELECT 
            f.*,
            t.name AS tower_name,
            s.name AS society_name
        FROM tbl_flat f
        JOIN tbl_tower t ON f.tower_id = t.id
        JOIN tbl_society s ON t.society_id = s.id
        WHERE t.society_id = ?
        ORDER BY f.id ASC
    ");
    $stmt->bind_param("i", $societyId);
    $stmt->execute();
    $flatList = $stmt->get_result();
}

include __DIR__ . '/includes/header.php';
include __DIR__ . '/includes/sidebar.php';
?>

<style>
.stat-card {
    background: #fff;
    border: 1px solid #e9ecef;
    border-radius: 12px;
    padding: 12px 16px;
    display: block;
    text-decoration: none;
    position: relative;
    overflow: hidden;
    transition: transform 0.18s ease, box-shadow 0.18s ease, border-color 0.18s ease;
    cursor: pointer;
    box-shadow: 0 2px 8px rgba(0, 0, 0, 0.06);
}
.stat-card:hover {
    transform: translateY(-3px);
    box-shadow: 0 8px 24px rgba(0, 0, 0, 0.09);
    text-decoration: none;
}
.stat-card.ic-blue:hover   { border-color: #185FA5; box-shadow: 0 8px 24px rgba(24, 95, 165, 0.15); }
.stat-card.ic-green:hover  { border-color: #3B6D11; box-shadow: 0 8px 24px rgba(59, 109, 17, 0.15); }
.stat-card.ic-teal:hover   { border-color: #0F6E56; box-shadow: 0 8px 24px rgba(15, 110, 86, 0.15); }
.stat-card.ic-amber:hover  { border-color: #854F0B; box-shadow: 0 8px 24px rgba(133, 79, 11, 0.15); }
.stat-card.ic-red:hover    { border-color: #fa6262; box-shadow: 0 8px 24px rgba(163, 45, 45, 0.15); }
.stat-card.ic-coral:hover  { border-color: #f44a11; box-shadow: 0 8px 24px rgba(153, 60, 29, 0.15); }
.stat-card:hover .stat-icon {
    transform: scale(1.12);
    filter: brightness(1.08);
}
.stat-card .stat-top {
    display: flex;
    justify-content: space-between;
    align-items: flex-start;
    margin-bottom: 14px;
}
.stat-card .stat-lbl {
    font-size: 11px;
    font-weight: 700;
    letter-spacing: 0.7px;
    text-transform: uppercase;
    color: #6b7280;
    line-height: 1.4;
    max-width: 65%;
}
.stat-card .stat-icon {
    width: 38px;
    height: 38px;
    border-radius: 10px;
    display: flex;
    align-items: center;
    justify-content: center;
    font-size: 16px;
    flex-shrink: 0;
    transition: transform 0.18s ease, filter 0.18s ease;
}
.stat-card .stat-val {
    font-size: 22px;
    font-weight: 700;
    color: #111827;
    line-height: 1;
}
.ic-blue  .stat-icon { background: #E6F1FB; color: #185FA5; }
.ic-green .stat-icon { background: #EAF3DE; color: #3B6D11; }
.ic-teal  .stat-icon { background: #E1F5EE; color: #0F6E56; }
.ic-amber .stat-icon { background: #FAEEDA; color: #854F0B; }
.ic-red   .stat-icon { background: #FCEBEB; color: #A32D2D; }
.ic-coral .stat-icon { background: #FAECE7; color: #993C1D; }

.table-card {
    background: #fff;
    border: 1px solid #e9ecef;
    border-radius: 12px;
    overflow: hidden;
    box-shadow: 0 2px 8px rgba(0, 0, 0, 0.06);
    margin-bottom: 20px;
}
.table-card .t-header {
    display: flex;
    justify-content: space-between;
    align-items: center;
    padding: 12px 18px;
    background: #f9fafb;
    border-bottom: 1px solid #e9ecef;
}
.table-card .t-header-title {
    font-size: 13px;
    font-weight: 600;
    color: #374151;
    display: flex;
    align-items: center;
    gap: 8px;
}
.table-card .t-header-title i {
    color: #49a1b8;
    font-size: 16px;
}
.btn-view-all {
    font-size: 11px;
    padding: 6px 14px;
    border-radius: 7px;
    border: 1px solid #185FA5;
    background: #E6F1FB;
    color: #185FA5;
    text-decoration: none;
    font-weight: 600;
}
.btn-view-all:hover {
    background: #185FA5;
    border-color: #185FA5;
    color: #fff;
    text-decoration: none;
}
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
.table-card tbody tr:hover td {
    background: #f0f7ff;
}
.society-link {
    font-weight: 600;
    color: #185FA5;
    text-decoration: none;
}
.society-link:hover {
    text-decoration: underline;
}
.sr-no { color: #9ca3af; font-size: 12px; }

.badge-status {
    display: inline-block;
    font-size: 12px;
    font-weight: 700;
    padding: 6px 14px;
    border-radius: 20px;
    text-transform: capitalize;
    letter-spacing: 0.3px;
}
.badge-active   { background: #EAF3DE; color: #3B6D11; }
.badge-inactive { background: #f3f4f6; color: #6b7280; }
.badge-pending  { background: #FAEEDA; color: #854F0B; }
.badge-expired  { background: #FCEBEB; color: #A32D2D; }

.page-header-title {
    font-size: 22px;
    font-weight: 700;
    color: #111827;
    margin-bottom: 2px;
}
.page-header-sub {
    font-size: 12px;
    color: #6b806c;
}
.status-approved {
    background: #EAF3DE;
    color: #3B6D11;
}

.status-rejected {
    background: #FCEBEB;
    color: #A32D2D;
}

.status-vacant {
    background: #E6F1FB;
    color: #185FA5;
}

.status-occupied {
    background: #FAEEDA;
    color: #854F0B;
}

.status-available {
    background: #EAF3DE;
    color: #3B6D11;
}

.status-maintenance {
    background: #FCEBEB;
    color: #A32D2D;
}

.status-pill {
    display: inline-block;
    font-size: 12px;
    font-weight: 700;
    padding: 6px 14px;
    border-radius: 20px;
    text-transform: capitalize;
}
</style>

<?php
$isListView = in_array($view, ['all_residents', 'residents', 'all_flats', 'flats']);
?>

<?php if (!$isListView): ?>

<div class="mb-4">
    <h1 class="page-header-title">Dashboard</h1>
    <p class="page-header-sub mb-0">Platform overview</p>
</div>

<!-- ── Stat Cards — 3 per row ── -->
<div class="row g-3 mb-4">

    <?php
    $stats = [
        [
            'href' => 'societies.php',
            'icon' => 'fas fa-building',
            'cls'  => 'ic-blue',
            'val'  => number_format((int)$totalSocieties),
            'lbl'  => 'Total Societies',
        ],
        [
            'href' => 'societies.php?status=active',
            'icon' => 'fas fa-circle-check',
            'cls'  => 'ic-green',
            'val'  => number_format((int)$activeSocieties),
            'lbl'  => 'Active Societies',
        ],
        [
            'href' => 'dashboard.php?view=all_residents',
            'icon' => 'fas fa-users',
            'cls'  => 'ic-teal',
            'val'  => number_format((int)$totalResidents),
            'lbl'  => 'Total Residents',
        ],
        [
            'href' => 'dashboard.php?view=all_flats',
            'icon' => 'fas fa-door-open',
            'cls'  => 'ic-amber',
            'val'  => number_format((int)$totalFlats),
            'lbl'  => 'Total Flats',
        ],
        [
            'href' => 'subscriptions.php?status=active',
            'icon' => 'fas fa-credit-card',
            'cls'  => 'ic-red',
            'val'  => number_format((int)$activeSubscriptions),
            'lbl'  => 'Active Subscriptions',
        ],
        [
            'href' => 'subscriptions.php',
            'icon' => 'fas fa-indian-rupee-sign',
            'cls'  => 'ic-coral',
            'val'  => '₹' . number_format((float)$totalRevenue, 0),
            'lbl'  => 'Total Revenue',
        ],
    ];
    ?>

    <?php foreach ($stats as $s): ?>
    <div class="col-lg-4 col-md-4 col-sm-6 col-6">
        <a href="<?php echo htmlspecialchars($s['href']); ?>" class="stat-card h-100 <?php echo $s['cls']; ?>">
            <div class="stat-top">
                <div class="stat-lbl"><?php echo $s['lbl']; ?></div>
                <div class="stat-icon">
                    <i class="<?php echo $s['icon']; ?>"></i>
                </div>
            </div>
            <div class="stat-val"><?php echo $s['val']; ?></div>
        </a>
    </div>
    <?php endforeach; ?>
</div>

<div class="table-card">
    <div class="t-header">
        <div class="t-header-title">
            <i class="fas fa-building"></i>
            Recent Societies
        </div>
        <a href="societies.php" class="btn-view-all">View All →</a>
    </div>

    <div class="table-responsive">
        <table>
            <thead>
                <tr>
                    <th>Sr No.</th>
                    <th>Name</th>
                    <th>City</th>
                    <th>Flats</th>
                    <th>Residents</th>
                    <th>Status</th>
                    <th>Created</th>
                </tr>
            </thead>
            <tbody>
                <?php if ($recentSocieties && $recentSocieties->num_rows > 0): ?>
                    <?php $i = 1; while ($row = $recentSocieties->fetch_assoc()): ?>
                    <tr>
                        <td class="sr-no"><?php echo $i++; ?></td>
                        <td>
                            <a href="society_detail.php?id=<?php echo (int)$row['id']; ?>" class="society-link">
                                <?php echo htmlspecialchars($row['name']); ?>
                            </a>
                        </td>
                        <td><?php echo htmlspecialchars($row['city'] ?? '—'); ?></td>

                        <td>
                           <a href="?view=flats&society_id=<?php echo (int)$row['id']; ?>#flat-table" class="society-link">
                                <?php echo number_format((int)$row['flat_count']); ?>
                            </a>
                        </td>

                        <td>
                            <a href="?view=residents&society_id=<?php echo (int)$row['id']; ?>#resident-table" class="society-link">
                                <?php echo number_format((int)$row['resident_count']); ?>
                            </a>
                        </td>

                        <td>
                            <?php
                            $status = strtolower($row['status']);
                            $badgeClass = match($status) {
                                'active'   => 'badge-active',
                                'inactive' => 'badge-inactive',
                                'pending'  => 'badge-pending',
                                'expired'  => 'badge-expired',
                                default    => 'badge-inactive',
                            };
                            ?>
                            <span class="badge-status <?php echo $badgeClass; ?>">
                                <?php echo ucfirst(htmlspecialchars($row['status'])); ?>
                            </span>
                        </td>
                        <td><?php echo date('d M Y', strtotime($row['created_at'])); ?></td>
                    </tr>
                    <?php endwhile; ?>
                <?php else: ?>
                    <tr>
                        <td colspan="7" class="text-center py-4" style="color:#9ca3af; font-size:13px;">
                            No societies found.
                        </td>
                    </tr>
                <?php endif; ?>
            </tbody>
        </table>
    </div>
</div>

<?php endif; ?>

<?php if (($view === 'residents' || $view === 'all_residents') && $residentList): ?>
<div class="table-card" id="resident-table">
    <div class="t-header">
        <div class="t-header-title">
            <i class="fas fa-users"></i>
            Residents List
        </div>
        <a href="dashboard.php" class="btn-view-all">Back</a>
    </div>

    <div class="table-responsive">
        <table>
            <thead>
                <tr>
                    <th>Sr No.</th>
                    <th>Name</th>
                    <th>Phone</th>
                    <th>Society Name</th>
                    <th>Flat Number</th>
                    <th>Type</th>
                    <th>Status</th>
                </tr>
            </thead>
            <tbody>
                <?php if ($residentList->num_rows > 0): ?>
                    <?php $j = 1; while ($r = $residentList->fetch_assoc()): ?>
                    <tr>
                        <td><?php echo $j++; ?></td>
                        <td><?php echo htmlspecialchars($r['resident_name']); ?></td>
                        <td><?php echo htmlspecialchars($r['resident_phone']); ?></td>
                        <td><?php echo htmlspecialchars($r['society_name'] ?? '—'); ?></td>
                        <td><?php echo htmlspecialchars($r['flat_number'] ?? '—'); ?></td>
                        <td><?php echo htmlspecialchars($r['resident_type'] ?? '—'); ?></td>
                        <td>
    <?php
    $rStatus = strtolower($r['status'] ?? '');
    $rClass = match($rStatus) {
        'approved' => 'status-approved',
        'rejected' => 'status-rejected',
        default => 'badge-inactive',
    };
    ?>
    <span class="status-pill <?php echo $rClass; ?>">
        <?php echo htmlspecialchars($r['status'] ?? '—'); ?>
    </span>
</td>
                    </tr>
                    <?php endwhile; ?>
                <?php else: ?>
                    <tr>
                        <td colspan="7" class="text-center py-4">No residents found.</td>
                    </tr>
                <?php endif; ?>
            </tbody>
        </table>
    </div>
</div>
<?php endif; ?>

<?php if (($view === 'flats' || $view === 'all_flats') && $flatList): ?>
<div class="table-card" id="flat-table">
    <div class="t-header">
        <div class="t-header-title">
            <i class="fas fa-door-open"></i>
            Flats List
        </div>
        <a href="dashboard.php" class="btn-view-all">Back</a>
    </div>

    <div class="table-responsive">
        <table>
            <thead>
                <tr>
                    <th>Sr No.</th>
                    <th>Flat Number</th>
                    <th>Floor</th>
                    <th>Type</th>
                    <th>Area</th>
                    <th>Tower</th>
                    <th>Society Name</th>
                    <th>Status</th>
                </tr>
            </thead>
            <tbody>
                <?php if ($flatList->num_rows > 0): ?>
                    <?php $k = 1; while ($f = $flatList->fetch_assoc()): ?>
                    <tr>
                        <td><?php echo $k++; ?></td>
                        <td><?php echo htmlspecialchars($f['flat_number'] ?? '—'); ?></td>
                        <td><?php echo htmlspecialchars($f['floor'] ?? '—'); ?></td>
                        <td><?php echo htmlspecialchars($f['type'] ?? '—'); ?></td>
                        <td><?php echo htmlspecialchars($f['area_sqft'] ?? '—'); ?></td>
                        <td><?php echo htmlspecialchars($f['tower_name'] ?? '—'); ?></td>
                        <td><?php echo htmlspecialchars($f['society_name'] ?? '—'); ?></td>
                        <td>
    <?php
    $fStatus = strtolower($f['status'] ?? '');
    $fClass = match($fStatus) {
        'vacant' => 'status-vacant',
        'occupied' => 'status-occupied',
        'available' => 'status-available',
        'maintenance' => 'status-maintenance',
        default => 'badge-inactive',
    };
    ?>
    <span class="status-pill <?php echo $fClass; ?>">
        <?php echo htmlspecialchars($f['status'] ?? '—'); ?>
    </span>
</td>
                    </tr>
                    <?php endwhile; ?>
                <?php else: ?>
                    <tr>
                        <td colspan="8" class="text-center py-4">No flats found.</td>
                    </tr>
                <?php endif; ?>
            </tbody>
        </table>
    </div>
</div>
<?php endif; ?>

<?php
$conn->close();
include __DIR__ . '/includes/footer.php';
?>