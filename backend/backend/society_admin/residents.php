<?php
require_once 'includes/auth_check.php';
require_once __DIR__ . '/../include/dbconfig.php';
require_once __DIR__ . '/../include/helpers.php';

/**
 * Share all common Tuya-bound access points in the society to a user.
 * Called when a resident is approved.
 */
function autoShareCommonDevices($conn, $userId, $societyId) {
    $stmt = $conn->prepare(
        "SELECT id, tuya_device_id FROM tbl_access_point
         WHERE society_id = ? AND is_common = 1
           AND tuya_device_id IS NOT NULL AND status = 'active'"
    );
    $stmt->bind_param('i', $societyId);
    $stmt->execute();
    $result = $stmt->get_result();

    while ($ap = $result->fetch_assoc()) {
        $shareStmt = $conn->prepare(
            "INSERT INTO tbl_tuya_device_share
                (access_point_id, shared_to_user_id, tuya_device_id, status)
             VALUES (?, ?, ?, 'active')
             ON DUPLICATE KEY UPDATE status = 'active', revoked_at = NULL"
        );
        $apId = (int)$ap['id'];
        $tuyaDevId = $ap['tuya_device_id'];
        $shareStmt->bind_param('iis', $apId, $userId, $tuyaDevId);
        $shareStmt->execute();
    }
}

/**
 * Revoke all Tuya device shares for a user in a society.
 * Called when a resident is rejected or moved out.
 */
function revokeAllShares($conn, $userId, $societyId) {
    $stmt = $conn->prepare(
        "UPDATE tbl_tuya_device_share tds
         INNER JOIN tbl_access_point ap ON ap.id = tds.access_point_id
         SET tds.status = 'revoked', tds.revoked_at = NOW()
         WHERE tds.shared_to_user_id = ? AND ap.society_id = ? AND tds.status = 'active'"
    );
    $stmt->bind_param('ii', $userId, $societyId);
    $stmt->execute();
}

// Handle approve/reject
if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $action = $_POST['action'] ?? '';
    $resident_id = intval($_POST['resident_id'] ?? 0);

    if ($action === 'delete' && $resident_id > 0) {
        // Verify resident belongs to this society
        $stmt = $conn->prepare("SELECT id, user_id FROM tbl_resident WHERE id = ? AND society_id = ?");
        $stmt->bind_param('ii', $resident_id, $society_id);
        $stmt->execute();
        $delRes = $stmt->get_result()->fetch_assoc();
        $stmt->close();

        if ($delRes) {
            // Revoke shares
            revokeAllShares($conn, (int)$delRes['user_id'], $society_id);
            // Delete resident record
            $stmt = $conn->prepare("DELETE FROM tbl_resident WHERE id = ? AND society_id = ?");
            $stmt->bind_param('ii', $resident_id, $society_id);
            $stmt->execute();
            $stmt->close();
            $_SESSION['flash_success'] = 'Resident deleted.';
        } else {
            $_SESSION['flash_error'] = 'Resident not found.';
        }
        header('Location: residents?' . http_build_query($_GET));
        exit;
    }

    if ($resident_id > 0 && in_array($action, ['approve', 'reject'])) {
        $new_status = ($action === 'approve') ? 'approved' : 'rejected';

        // Verify resident belongs to this society
        $stmt = $conn->prepare("SELECT id, flat_id, user_id FROM tbl_resident WHERE id = ? AND society_id = ?");
        $stmt->bind_param('ii', $resident_id, $society_id);
        $stmt->execute();
        $res = $stmt->get_result()->fetch_assoc();
        $stmt->close();

        if ($res) {
            $stmt = $conn->prepare("UPDATE tbl_resident SET status = ?, approved_by = ?, updated_at = NOW() WHERE id = ?");
            $stmt->bind_param('sii', $new_status, $admin_id, $resident_id);
            $stmt->execute();
            $stmt->close();

            if ($action === 'approve') {
                $stmt = $conn->prepare("UPDATE tbl_flat SET status = 'occupied' WHERE id = ?");
                $stmt->bind_param('i', $res['flat_id']);
                $stmt->execute();
                $stmt->close();

                // Auto-share common Tuya devices with newly approved resident
                autoShareCommonDevices($conn, (int)$res['user_id'], $society_id);
            }

            if ($action === 'reject') {
                // Revoke all Tuya device shares for this user in this society
                revokeAllShares($conn, (int)$res['user_id'], $society_id);
            }

            $_SESSION['flash_success'] = 'Resident ' . $action . 'd successfully.';
        } else {
            $_SESSION['flash_error'] = 'Resident not found.';
        }
    }
    header('Location: residents?' . http_build_query($_GET));
    exit;
}

// AJAX: Return flat lock history as JSON
if (isset($_GET['ajax']) && $_GET['ajax'] === 'lock_history') {
    $flat_id = intval($_GET['flat_id'] ?? 0);
    header('Content-Type: application/json');

    if ($flat_id <= 0) {
        echo json_encode(['error' => 'Invalid flat_id']);
        exit;
    }

    // Get devices linked to this flat
    $stmt = $conn->prepare(
        "SELECT ap.name, ap.device_category, ap.bound_at, ap.tuya_device_id, u.name AS bound_by_name
         FROM tbl_access_point ap
         LEFT JOIN tbl_user u ON ap.bound_by = u.id
         WHERE ap.flat_id = ? AND ap.tuya_device_id IS NOT NULL
         ORDER BY ap.bound_at DESC"
    );
    $stmt->bind_param('i', $flat_id);
    $stmt->execute();
    $devices = $stmt->get_result()->fetch_all(MYSQLI_ASSOC);
    $stmt->close();

    // Get access logs for this flat's devices
    $stmt = $conn->prepare(
        "SELECT al.access_type, al.status, al.timestamp, al.direction,
                u.name AS user_name, v.name AS visitor_name, ap.name AS access_point_name
         FROM tbl_access_log al
         JOIN tbl_access_point ap ON al.access_point_id = ap.id
         LEFT JOIN tbl_user u ON al.user_id = u.id
         LEFT JOIN tbl_visitor v ON al.visitor_id = v.id
         WHERE ap.flat_id = ?
         ORDER BY al.timestamp DESC
         LIMIT 50"
    );
    $stmt->bind_param('i', $flat_id);
    $stmt->execute();
    $logs = $stmt->get_result()->fetch_all(MYSQLI_ASSOC);
    $stmt->close();

    echo json_encode(['devices' => $devices, 'logs' => $logs]);
    exit;
}

$filter = $_GET['filter'] ?? 'all';
$search = trim($_GET['search'] ?? '');
$page = max(1, intval($_GET['page'] ?? 1));
$per_page = 15;
$offset = ($page - 1) * $per_page;

$where = "r.society_id = ?";
$params = [$society_id];
$types = 'i';

if ($filter === 'pending') {
    $where .= " AND r.status = 'pending'";
} elseif ($filter === 'approved') {
    $where .= " AND r.status = 'approved'";
} elseif ($filter === 'rejected') {
    $where .= " AND r.status = 'rejected'";
}

if ($search !== '') {
    $where .= " AND (u.name LIKE ? OR u.phone LIKE ?)";
    $search_param = '%' . $search . '%';
    $params[] = $search_param;
    $params[] = $search_param;
    $types .= 'ss';
}

// Count
$stmt = $conn->prepare("SELECT COUNT(*) as cnt FROM tbl_resident r JOIN tbl_user u ON r.user_id = u.id WHERE $where");
$stmt->bind_param($types, ...$params);
$stmt->execute();
$total = $stmt->get_result()->fetch_assoc()['cnt'];
$stmt->close();
$total_pages = max(1, ceil($total / $per_page));

// Fetch
$stmt = $conn->prepare(
    "SELECT r.id, r.flat_id, r.user_id, r.resident_type, r.status, r.created_at,
            u.name, u.phone, u.email,
            f.flat_number, tw.name as tower_name,
            ps.slot_number AS parking_slot, ps.slot_type AS parking_type,
            (SELECT COUNT(*) FROM tbl_access_point ap2
             WHERE ap2.flat_id = r.flat_id AND ap2.tuya_device_id IS NOT NULL) AS lock_count
     FROM tbl_resident r
     JOIN tbl_user u ON r.user_id = u.id
     JOIN tbl_flat f ON r.flat_id = f.id
     JOIN tbl_tower tw ON f.tower_id = tw.id
     LEFT JOIN tbl_parking_slot ps ON ps.assigned_flat_id = f.id
     WHERE $where
     ORDER BY r.created_at DESC
     LIMIT ? OFFSET ?"
);
$params[] = $per_page;
$params[] = $offset;
$types .= 'ii';
$stmt->bind_param($types, ...$params);
$stmt->execute();
$residents = $stmt->get_result()->fetch_all(MYSQLI_ASSOC);
$stmt->close();

// Stats for residents page
$stmt = $conn->prepare("SELECT COUNT(*) as cnt FROM tbl_resident WHERE society_id = ? AND status = 'approved'");
$stmt->bind_param('i', $society_id); $stmt->execute(); $stat_approved = $stmt->get_result()->fetch_assoc()['cnt']; $stmt->close();

$stmt = $conn->prepare("SELECT COUNT(*) as cnt FROM tbl_resident WHERE society_id = ? AND status = 'pending'");
$stmt->bind_param('i', $society_id); $stmt->execute(); $stat_pending = $stmt->get_result()->fetch_assoc()['cnt']; $stmt->close();

$stmt = $conn->prepare("SELECT COUNT(*) as cnt FROM tbl_resident WHERE society_id = ? AND resident_type = 'owner'");
$stmt->bind_param('i', $society_id); $stmt->execute(); $stat_owners = $stmt->get_result()->fetch_assoc()['cnt']; $stmt->close();

$stmt = $conn->prepare("SELECT COUNT(*) as cnt FROM tbl_resident WHERE society_id = ? AND resident_type = 'tenant'");
$stmt->bind_param('i', $society_id); $stmt->execute(); $stat_tenants = $stmt->get_result()->fetch_assoc()['cnt']; $stmt->close();

require_once 'includes/header.php';
require_once 'includes/sidebar.php';

$statusColors = ['approved'=>'bg-emerald-50 text-emerald-700','pending'=>'bg-amber-50 text-amber-700','rejected'=>'bg-red-50 text-red-700'];
$typeColors = ['owner'=>'bg-brand-50 text-brand-700','tenant'=>'bg-cyan-50 text-cyan-700','family'=>'bg-purple-50 text-purple-700'];
?>

<!-- Page Header -->
<div class="flex items-center justify-between mb-6">
    <div>
        <h1 class="text-xl font-bold text-slate-800">Residents</h1>
        <p class="text-sm text-slate-500 mt-0.5"><?php echo $total; ?> total residents</p>
    </div>
</div>

<!-- Stats -->
<div class="grid grid-cols-2 md:grid-cols-4 gap-4 mb-6">
    <div class="bg-white rounded-xl border border-slate-100 p-4">
        <div class="flex items-center justify-between">
            <div>
                <div class="text-[10px] font-semibold text-slate-400 uppercase tracking-wide">Total Approved</div>
                <div class="text-2xl font-extrabold text-slate-800 mt-1"><?php echo $stat_approved; ?></div>
            </div>
            <div class="w-9 h-9 rounded-xl bg-emerald-50 flex items-center justify-center">
                <i class="fa-solid fa-users text-sm text-emerald-600"></i>
            </div>
        </div>
    </div>
    <div class="bg-white rounded-xl border border-slate-100 p-4">
        <div class="flex items-center justify-between">
            <div>
                <div class="text-[10px] font-semibold text-slate-400 uppercase tracking-wide">Pending Approval</div>
                <div class="text-2xl font-extrabold text-slate-800 mt-1"><?php echo $stat_pending; ?></div>
            </div>
            <div class="w-9 h-9 rounded-xl bg-amber-50 flex items-center justify-center">
                <i class="fa-solid fa-user-clock text-sm text-amber-600"></i>
            </div>
        </div>
    </div>
    <div class="bg-white rounded-xl border border-slate-100 p-4">
        <div class="flex items-center justify-between">
            <div>
                <div class="text-[10px] font-semibold text-slate-400 uppercase tracking-wide">Owners</div>
                <div class="text-2xl font-extrabold text-slate-800 mt-1"><?php echo $stat_owners; ?></div>
            </div>
            <div class="w-9 h-9 rounded-xl bg-indigo-50 flex items-center justify-center">
                <i class="fa-solid fa-house-user text-sm text-indigo-600"></i>
            </div>
        </div>
    </div>
    <div class="bg-white rounded-xl border border-slate-100 p-4">
        <div class="flex items-center justify-between">
            <div>
                <div class="text-[10px] font-semibold text-slate-400 uppercase tracking-wide">Tenants</div>
                <div class="text-2xl font-extrabold text-slate-800 mt-1"><?php echo $stat_tenants; ?></div>
            </div>
            <div class="w-9 h-9 rounded-xl bg-cyan-50 flex items-center justify-center">
                <i class="fa-solid fa-key text-sm text-cyan-600"></i>
            </div>
        </div>
    </div>
</div>

<!-- Filters + Search -->
<div class="bg-white rounded-xl border border-slate-100 overflow-hidden">
    <div class="flex flex-col sm:flex-row items-start sm:items-center justify-between gap-3 px-5 py-3.5 border-b border-slate-100">
        <div class="flex gap-1">
            <?php
            $tabs = [['all','All',$total],['pending','Pending',null],['approved','Approved',null],['rejected','Rejected',null]];
            foreach ($tabs as $t):
                $active = $filter === $t[0];
            ?>
            <a href="?filter=<?php echo $t[0]; ?>" class="px-3 py-1.5 rounded-lg text-xs font-semibold transition-all no-underline <?php echo $active ? 'bg-brand-500 text-white' : 'text-slate-500 hover:bg-slate-100'; ?>">
                <?php echo $t[1]; ?><?php if($t[2] !== null) echo " ({$t[2]})"; ?>
            </a>
            <?php endforeach; ?>
        </div>
        <form method="GET" class="flex gap-2">
            <input type="hidden" name="filter" value="<?php echo htmlspecialchars($filter); ?>">
            <input type="text" name="search" placeholder="Search name or phone..."
                   value="<?php echo htmlspecialchars($search); ?>"
                   class="w-56 border border-slate-200 rounded-lg px-3 py-1.5 text-sm outline-none focus:border-brand-400 focus:ring-2 focus:ring-brand-500/10">
            <button type="submit" class="px-3 py-1.5 rounded-lg bg-brand-500 text-white text-sm hover:bg-brand-600 transition-colors">
                <i class="fa-solid fa-search"></i>
            </button>
        </form>
    </div>

    <!-- Table -->
    <div class="overflow-x-auto">
        <table class="w-full">
            <thead>
                <tr class="border-b border-slate-50">
                    <th class="text-left text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-3">#</th>
                    <th class="text-left text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-3 py-3">Name</th>
                    <th class="text-left text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-3 py-3">Phone</th>
                    <th class="text-left text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-3 py-3">Unit</th>
                    <th class="text-left text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-3 py-3">Type</th>
                    <th class="text-left text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-3 py-3">Status</th>
                    <th class="text-left text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-3 py-3">Date</th>
                    <th class="text-right text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-3">Actions</th>
                </tr>
            </thead>
            <tbody>
                <?php if (empty($residents)): ?>
                    <tr><td colspan="8" class="text-center text-slate-400 py-10 text-sm">No residents found</td></tr>
                <?php else: foreach ($residents as $i => $r): ?>
                <tr class="border-b border-slate-50 hover:bg-slate-50/50 transition-colors">
                    <td class="px-5 py-3 text-xs text-slate-400"><?php echo $offset + $i + 1; ?></td>
                    <td class="px-3 py-3">
                        <a href="resident_detail?id=<?php echo $r['id']; ?>" class="font-semibold text-sm text-slate-700 hover:text-brand-600 no-underline">
                            <?php echo htmlspecialchars($r['name']); ?>
                        </a>
                    </td>
                    <td class="px-3 py-3 text-sm text-slate-500"><?php echo htmlspecialchars($r['phone']); ?></td>
                    <td class="px-3 py-3 text-sm text-slate-600">
                        <?php echo htmlspecialchars($r['tower_name'] . ' - ' . $r['flat_number']); ?>
                        <?php if ($r['lock_count'] > 0): ?>
                            <span class="ml-1 sc-badge bg-emerald-50 text-emerald-700"><i class="fa-solid fa-lock mr-1 text-[9px]"></i><?php echo $r['lock_count']; ?></span>
                        <?php endif; ?>
                    </td>
                    <td class="px-3 py-3"><span class="sc-badge <?php echo $typeColors[$r['resident_type']] ?? 'bg-slate-100 text-slate-600'; ?>"><?php echo ucfirst($r['resident_type']); ?></span></td>
                    <td class="px-3 py-3"><span class="sc-badge <?php echo $statusColors[$r['status']] ?? 'bg-slate-100 text-slate-600'; ?>"><?php echo ucfirst($r['status']); ?></span></td>
                    <td class="px-3 py-3 text-xs text-slate-400"><?php echo formatDate($r['created_at']); ?></td>
                    <td class="px-5 py-3 text-right">
                        <div class="flex items-center justify-end gap-1.5">
                            <a href="resident_detail?id=<?php echo $r['id']; ?>" class="w-7 h-7 rounded-lg flex items-center justify-center text-slate-400 hover:bg-brand-50 hover:text-brand-600 transition-colors" title="View">
                                <i class="fa-solid fa-eye text-xs"></i>
                            </a>
                            <?php if ($r['status'] === 'pending'): ?>
                                <form method="POST" class="inline">
                                    <input type="hidden" name="resident_id" value="<?php echo $r['id']; ?>">
                                    <input type="hidden" name="action" value="approve">
                                    <button class="w-7 h-7 rounded-lg flex items-center justify-center text-emerald-500 hover:bg-emerald-50 transition-colors" title="Approve">
                                        <i class="fa-solid fa-check text-xs"></i>
                                    </button>
                                </form>
                                <form method="POST" class="inline">
                                    <input type="hidden" name="resident_id" value="<?php echo $r['id']; ?>">
                                    <input type="hidden" name="action" value="reject">
                                    <button class="w-7 h-7 rounded-lg flex items-center justify-center text-red-400 hover:bg-red-50 transition-colors" title="Reject" onclick="return confirm('Reject this resident?')">
                                        <i class="fa-solid fa-xmark text-xs"></i>
                                    </button>
                                </form>
                            <?php endif; ?>
                            <form method="POST" class="inline">
                                <input type="hidden" name="resident_id" value="<?php echo $r['id']; ?>">
                                <input type="hidden" name="action" value="delete">
                                <button class="w-7 h-7 rounded-lg flex items-center justify-center text-slate-300 hover:bg-red-50 hover:text-red-500 transition-colors" title="Delete" onclick="return confirm('Delete permanently?')">
                                    <i class="fa-solid fa-trash text-[10px]"></i>
                                </button>
                            </form>
                        </div>
                    </td>
                </tr>
                <?php endforeach; endif; ?>
            </tbody>
        </table>
    </div>

    <!-- Pagination -->
    <?php if ($total_pages > 1): ?>
    <div class="flex items-center justify-center gap-1 py-3 border-t border-slate-100">
        <a href="?filter=<?php echo $filter; ?>&search=<?php echo urlencode($search); ?>&page=<?php echo max(1,$page-1); ?>"
           class="px-3 py-1.5 rounded-lg text-xs font-medium <?php echo $page <= 1 ? 'text-slate-300 pointer-events-none' : 'text-slate-600 hover:bg-slate-100'; ?> no-underline">Prev</a>
        <?php for ($p = max(1, $page - 2); $p <= min($total_pages, $page + 2); $p++): ?>
            <a href="?filter=<?php echo $filter; ?>&search=<?php echo urlencode($search); ?>&page=<?php echo $p; ?>"
               class="w-8 h-8 rounded-lg flex items-center justify-center text-xs font-semibold no-underline <?php echo $p === $page ? 'bg-brand-500 text-white' : 'text-slate-500 hover:bg-slate-100'; ?>"><?php echo $p; ?></a>
        <?php endfor; ?>
        <a href="?filter=<?php echo $filter; ?>&search=<?php echo urlencode($search); ?>&page=<?php echo min($total_pages,$page+1); ?>"
           class="px-3 py-1.5 rounded-lg text-xs font-medium <?php echo $page >= $total_pages ? 'text-slate-300 pointer-events-none' : 'text-slate-600 hover:bg-slate-100'; ?> no-underline">Next</a>
    </div>
    <?php endif; ?>
</div>

<?php require_once 'includes/footer.php'; ?>
