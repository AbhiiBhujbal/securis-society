<?php
require_once 'includes/auth_check.php';
require_once __DIR__ . '/../include/dbconfig.php';
require_once __DIR__ . '/../include/helpers.php';

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $action = $_POST['action'] ?? '';

    if ($action === 'add') {
        $name = trim($_POST['ap_name'] ?? '');
        $type = $_POST['ap_type'] ?? 'main_gate';
        $location = trim($_POST['ap_location'] ?? '');
        $device_id = trim($_POST['device_id'] ?? '');
        $device_category = $_POST['device_category'] ?? null;
        $is_common = isset($_POST['is_common']) ? 1 : 0;
        if ($device_category === '') $device_category = null;
        if ($name !== '') {
            $stmt = $conn->prepare(
               "INSERT INTO tbl_access_point (society_id, name, type, location, tuya_device_id, device_category, is_common)
VALUES (?, ?, ?, ?, ?, ?, ?)"
            );
            $stmt->bind_param('isssssi', $society_id, $name, $type, $location, $device_id, $device_category, $is_common);
            $stmt->execute();
            $stmt->close();
            $_SESSION['flash_success'] = 'Access point added.';
        }
    } elseif ($action === 'edit') {
        $ap_id = intval($_POST['ap_id'] ?? 0);
        $name = trim($_POST['ap_name'] ?? '');
        $type = $_POST['ap_type'] ?? 'main_gate';
        $location = trim($_POST['ap_location'] ?? '');
        $device_id = trim($_POST['device_id'] ?? '');
        $status = $_POST['ap_status'] ?? 'active';
        $device_category = $_POST['device_category'] ?? null;
        $is_common = isset($_POST['is_common']) ? 1 : 0;
        if ($device_category === '') $device_category = null;
        if ($ap_id > 0 && $name !== '') {
            $stmt = $conn->prepare(
                "UPDATE tbl_access_point SET name = ?, type = ?, location = ?, tuya_device_id = ?, status = ?, device_category = ?, is_common = ? WHERE id = ? AND society_id = ?"
            );
            $stmt->bind_param('ssssssiii', $name, $type, $location, $device_id, $status, $device_category, $is_common, $ap_id, $society_id);
            $stmt->execute();
            $stmt->close();
            $_SESSION['flash_success'] = 'Access point updated.';
        }
    } elseif ($action === 'delete') {
        $ap_id = intval($_POST['ap_id'] ?? 0);
        if ($ap_id > 0) {
            $stmt = $conn->prepare("DELETE FROM tbl_access_point WHERE id = ? AND society_id = ?");
            $stmt->bind_param('ii', $ap_id, $society_id);
            $stmt->execute();
            $stmt->close();
            $_SESSION['flash_success'] = 'Access point deleted.';
        }
    } elseif ($action === 'share_device') {
        $ap_id = intval($_POST['ap_id'] ?? 0);
        $user_id = intval($_POST['share_user_id'] ?? 0);
        if ($ap_id > 0 && $user_id > 0) {
            $stmt = $conn->prepare("SELECT tuya_device_id FROM tbl_access_point WHERE id = ? AND society_id = ? AND is_common = 1");
            $stmt->bind_param('ii', $ap_id, $society_id);
            $stmt->execute();
            $result = $stmt->get_result()->fetch_assoc();
            $stmt->close();
            if ($result && $result['tuya_device_id']) {
                $stmt = $conn->prepare(
                    "INSERT INTO tbl_tuya_device_share (access_point_id, shared_to_user_id, tuya_device_id, status)
                     VALUES (?, ?, ?, 'active')
                     ON DUPLICATE KEY UPDATE status = 'active', revoked_at = NULL"
                );
                $stmt->bind_param('iis', $ap_id, $user_id, $result['tuya_device_id']);
                $stmt->execute();
                $stmt->close();
                $_SESSION['flash_success'] = 'Device shared successfully.';
            } else {
                $_SESSION['flash_error'] = 'Invalid access point or device not bound.';
            }
        }
    } elseif ($action === 'revoke_share') {
        $share_id = intval($_POST['share_id'] ?? 0);
        if ($share_id > 0) {
            $stmt = $conn->prepare(
                "UPDATE tbl_tuya_device_share ds
                 JOIN tbl_access_point ap ON ds.access_point_id = ap.id
                 SET ds.status = 'revoked', ds.revoked_at = NOW()
                 WHERE ds.id = ? AND ap.society_id = ?"
            );
            $stmt->bind_param('ii', $share_id, $society_id);
            $stmt->execute();
            $stmt->close();
            $_SESSION['flash_success'] = 'Share revoked.';
        }
    } elseif ($action === 'share_all') {
        $ap_id = intval($_POST['ap_id'] ?? 0);
        if ($ap_id > 0) {
            $stmt = $conn->prepare("SELECT tuya_device_id FROM tbl_access_point WHERE id = ? AND society_id = ? AND is_common = 1");
            $stmt->bind_param('ii', $ap_id, $society_id);
            $stmt->execute();
            $result = $stmt->get_result()->fetch_assoc();
            $stmt->close();
            if ($result && $result['tuya_device_id']) {
                $tuya_dev_id = $result['tuya_device_id'];
                $stmt = $conn->prepare(
                    "SELECT u.id FROM tbl_user u
                     JOIN tbl_resident r ON r.user_id = u.id
                     WHERE r.society_id = ? AND r.status = 'approved'"
                );
                $stmt->bind_param('i', $society_id);
                $stmt->execute();
                $users = $stmt->get_result()->fetch_all(MYSQLI_ASSOC);
                $stmt->close();
                $shared_count = 0;
                $stmt = $conn->prepare(
                    "INSERT INTO tbl_tuya_device_share (access_point_id, shared_to_user_id, tuya_device_id, status)
                     VALUES (?, ?, ?, 'active')
                     ON DUPLICATE KEY UPDATE status = 'active', revoked_at = NULL"
                );
                foreach ($users as $u) {
                    $stmt->bind_param('iis', $ap_id, $u['id'], $tuya_dev_id);
                    $stmt->execute();
                    $shared_count++;
                }
                $stmt->close();
                $_SESSION['flash_success'] = "Device shared with {$shared_count} residents.";
            } else {
                $_SESSION['flash_error'] = 'Invalid access point or device not bound.';
            }
        }
    }

    header('Location: access_points.php');
    exit;
}

$stmt = $conn->prepare(
    "SELECT ap.*, u.name AS bound_by_name
     FROM tbl_access_point ap
     LEFT JOIN tbl_user u ON ap.bound_by = u.id
     WHERE ap.society_id = ?
       AND (ap.is_common = 1 OR ap.flat_id IS NULL)
       AND (ap.type IN ('main_gate','parking_gate','tower_gate','door') OR ap.is_common = 1 OR ap.tuya_device_id IS NULL)
     ORDER BY ap.name"
);
$stmt->bind_param('i', $society_id);
$stmt->execute();
$access_points = $stmt->get_result()->fetch_all(MYSQLI_ASSOC);
$stmt->close();

$stmt = $conn->prepare(
    "SELECT ds.*, u.name AS user_name, ap.id AS ap_id
     FROM tbl_tuya_device_share ds
     JOIN tbl_user u ON ds.shared_to_user_id = u.id
     JOIN tbl_access_point ap ON ds.access_point_id = ap.id
     WHERE ap.society_id = ? AND ap.is_common = 1
     ORDER BY ds.shared_at DESC"
);
$stmt->bind_param('i', $society_id);
$stmt->execute();
$all_shares = $stmt->get_result()->fetch_all(MYSQLI_ASSOC);
$stmt->close();

$shares_by_ap = [];
foreach ($all_shares as $share) {
    $shares_by_ap[$share['ap_id']][] = $share;
}

$stmt = $conn->prepare(
    "SELECT u.id, u.name, f.flat_number
     FROM tbl_user u
     JOIN tbl_resident r ON r.user_id = u.id
     JOIN tbl_flat f ON r.flat_id = f.id
     WHERE r.society_id = ? AND r.status = 'approved'
     ORDER BY u.name"
);
$stmt->bind_param('i', $society_id);
$stmt->execute();
$society_residents = $stmt->get_result()->fetch_all(MYSQLI_ASSOC);
$stmt->close();

$date_filter = $_GET['log_date'] ?? date('Y-m-d');
$page = max(1, intval($_GET['page'] ?? 1));
$per_page = 20;
$offset = ($page - 1) * $per_page;

$stmt = $conn->prepare(
    "SELECT al.*, ap.name as ap_name, ap.type as ap_type,
            u.name as user_name, v.name as visitor_name
     FROM tbl_access_log al
     JOIN tbl_access_point ap ON al.access_point_id = ap.id
     LEFT JOIN tbl_user u ON al.user_id = u.id
     LEFT JOIN tbl_visitor v ON al.visitor_id = v.id
     WHERE ap.society_id = ? AND DATE(al.timestamp) = ?
       AND (ap.is_common = 1 OR ap.flat_id IS NULL)
     ORDER BY al.timestamp DESC
     LIMIT ? OFFSET ?"
);
$stmt->bind_param('isii', $society_id, $date_filter, $per_page, $offset);
$stmt->execute();
$logs = $stmt->get_result()->fetch_all(MYSQLI_ASSOC);
$stmt->close();

$stmt = $conn->prepare(
    "SELECT COUNT(*) as cnt FROM tbl_access_log al
     JOIN tbl_access_point ap ON al.access_point_id = ap.id
     WHERE ap.society_id = ? AND DATE(al.timestamp) = ?
       AND (ap.is_common = 1 OR ap.flat_id IS NULL)"
);
$stmt->bind_param('is', $society_id, $date_filter);
$stmt->execute();
$total_logs = $stmt->get_result()->fetch_assoc()['cnt'];
$stmt->close();
$total_pages = max(1, ceil($total_logs / $per_page));

$stmt = $conn->prepare("SELECT COUNT(*) as cnt FROM tbl_access_point WHERE society_id = ? AND is_common = 1");
$stmt->bind_param('i', $society_id); $stmt->execute(); $stat_gates = $stmt->get_result()->fetch_assoc()['cnt']; $stmt->close();

$stmt = $conn->prepare("SELECT COUNT(*) as cnt FROM tbl_access_point WHERE society_id = ? AND is_common = 1 AND tuya_device_id IS NOT NULL");
$stmt->bind_param('i', $society_id); $stmt->execute(); $stat_smart_gates = $stmt->get_result()->fetch_assoc()['cnt']; $stmt->close();

$stmt = $conn->prepare("SELECT COUNT(*) as cnt FROM tbl_access_log al JOIN tbl_access_point ap ON al.access_point_id = ap.id WHERE ap.society_id = ? AND ap.is_common = 1 AND DATE(al.timestamp) = CURDATE()");
$stmt->bind_param('i', $society_id); $stmt->execute(); $stat_entries_today = $stmt->get_result()->fetch_assoc()['cnt']; $stmt->close();

$stmt = $conn->prepare("SELECT COUNT(*) as cnt FROM tbl_access_log al JOIN tbl_access_point ap ON al.access_point_id = ap.id WHERE ap.society_id = ? AND ap.is_common = 1 AND al.status = 'denied' AND DATE(al.timestamp) = CURDATE()");
$stmt->bind_param('i', $society_id); $stmt->execute(); $stat_denied_today = $stmt->get_result()->fetch_assoc()['cnt']; $stmt->close();

require_once 'includes/header.php';
require_once 'includes/sidebar.php';
?>

<div class="flex items-center justify-between mb-6">
    <div>
        <h1 class="text-xl font-bold text-slate-800">Access Points</h1>
        <p class="text-sm text-slate-500 mt-0.5">Manage gates, doors, and smart locks</p>
    </div>
    <button class="px-4 py-2 rounded-xl bg-indigo-500 text-white text-sm font-semibold hover:bg-indigo-600" onclick="document.getElementById('addAPModal').classList.remove('hidden')">
        <i class="fa-solid fa-plus mr-1.5"></i>Add Access Point
    </button>
</div>

<!-- Stats -->
<div class="grid grid-cols-2 md:grid-cols-4 gap-4 mb-6">
    <?php
    $ap_stats = [
        ['Total Gates',   $stat_gates,         'fa-door-closed',      'text-indigo-600', 'bg-indigo-50',  'access_points.php', 'border-indigo-200', 'hover:bg-indigo-50/60',  'hover:border-indigo-400', 'group-hover:bg-indigo-600 group-hover:text-white'],
        ['Smart Locks',   $stat_smart_gates,   'fa-lock',             'text-emerald-600','bg-emerald-50', 'access_points.php', 'border-emerald-200','hover:bg-emerald-50/60', 'hover:border-emerald-400','group-hover:bg-emerald-600 group-hover:text-white'],
        ['Entries Today', $stat_entries_today, 'fa-right-to-bracket', 'text-blue-600',   'bg-blue-50',    'access_points.php', 'border-blue-200',   'hover:bg-blue-50/60',    'hover:border-blue-400',   'group-hover:bg-blue-600 group-hover:text-white'],
        ['Denied Today',  $stat_denied_today,  'fa-shield-halved',    'text-red-600',    'bg-red-50',     'access_points.php', 'border-red-200',    'hover:bg-red-50/60',     'hover:border-red-400',    'group-hover:bg-red-600 group-hover:text-white'],
    ];
    foreach ($ap_stats as $s): ?>
    <a href="<?php echo $s[5]; ?>" class="bg-white rounded-xl border <?php echo $s[6]; ?> p-4 shadow-md hover:shadow-lg hover:-translate-y-0.5 <?php echo $s[7]; ?> <?php echo $s[8]; ?> transition-all no-underline block group">
        <div class="flex items-center justify-between">
            <div class="flex-1">
                <div class="text-[10px] font-bold <?php echo $s[3]; ?> uppercase tracking-wider mb-1"><?php echo $s[0]; ?></div>
                <div class="text-2xl font-black text-slate-800 tracking-tight"><?php echo $s[1]; ?></div>
            </div>
            <div class="w-10 h-10 rounded-xl <?php echo $s[4]; ?> <?php echo $s[9]; ?> flex items-center justify-center transition-all group-hover:scale-110">
                <i class="fa-solid <?php echo $s[2]; ?> text-sm <?php echo $s[3]; ?> group-hover:text-white"></i>
            </div>
        </div>
    </a>
    <?php endforeach; ?>
</div>

<div class="grid grid-cols-1 md:grid-cols-3 lg:grid-cols-4 gap-4 mb-6">
    <?php foreach ($access_points as $ap): ?>
        <div class="bg-white rounded-xl border border-slate-100 overflow-hidden">
            <div class="p-4">
                <div class="flex items-start justify-between mb-2">
                    <div>
                        <h3 class="text-sm font-semibold text-slate-800 mb-0.5"><?php echo htmlspecialchars($ap['name']); ?></h3>
                        <p class="text-xs text-slate-400"><?php echo ucfirst(str_replace('_', ' ', $ap['type'])); ?></p>
                    </div>
                    <?php
                    $ap_colors = ['active' => 'bg-emerald-50 text-emerald-700', 'inactive' => 'bg-red-50 text-red-700', 'maintenance' => 'bg-amber-50 text-amber-700'];
                    $apc = $ap_colors[$ap['status']] ?? 'bg-slate-100 text-slate-500';
                    ?>
                    <span class="inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-semibold <?php echo $apc; ?>"><?php echo ucfirst($ap['status']); ?></span>
                </div>
                <?php if ($ap['location']): ?>
                    <p class="text-xs text-slate-400 mb-1"><i class="fas fa-map-marker-alt mr-1"></i><?php echo htmlspecialchars($ap['location']); ?></p>
                <?php endif; ?>
                <div class="flex flex-wrap gap-1 mb-2">
                    <?php if (!empty($ap['tuya_device_id'])): ?>
                        <span class="inline-flex items-center px-2 py-0.5 rounded-full text-[10px] font-semibold bg-emerald-50 text-emerald-700" title="<?php echo htmlspecialchars($ap['tuya_device_id']); ?>">
                            <i class="fas fa-link mr-1"></i>Smart Lock Linked
                        </span>
                    <?php else: ?>
                        <span class="inline-flex items-center px-2 py-0.5 rounded-full text-[10px] font-semibold bg-slate-100 text-slate-500"><i class="fas fa-unlink mr-1"></i>No Device</span>
                    <?php endif; ?>
                    <?php if (!empty($ap['is_common'])): ?>
                        <span class="inline-flex items-center px-2 py-0.5 rounded-full text-[10px] font-semibold bg-cyan-50 text-cyan-700"><i class="fas fa-building mr-1"></i>Common Door</span>
                    <?php else: ?>
                        <span class="inline-flex items-center px-2 py-0.5 rounded-full text-[10px] font-semibold bg-slate-50 text-slate-500"><i class="fas fa-key mr-1"></i>Personal Lock</span>
                    <?php endif; ?>
                    <?php if (!empty($ap['device_category'])): ?>
                        <span class="inline-flex items-center px-2 py-0.5 rounded-full text-[10px] font-semibold bg-indigo-50 text-indigo-700"><i class="fas fa-microchip mr-1"></i><?php echo htmlspecialchars(ucfirst($ap['device_category'])); ?></span>
                    <?php endif; ?>
                </div>
                <?php if (!empty($ap['bound_by_name'])): ?>
                    <p class="text-xs text-slate-400 mb-2">
                        <i class="fas fa-user-check mr-1"></i>Bound by <?php echo htmlspecialchars($ap['bound_by_name']); ?>
                        <?php if (!empty($ap['bound_at'])): ?>
                            on <?php echo date('M j, Y', strtotime($ap['bound_at'])); ?>
                        <?php endif; ?>
                    </p>
                <?php endif; ?>
                <div class="flex gap-1">
                    <button class="px-2 py-1 rounded-lg border border-indigo-200 text-indigo-600 text-xs hover:bg-indigo-50 edit-ap"
                            data-id="<?php echo $ap['id']; ?>"
                            data-name="<?php echo htmlspecialchars($ap['name']); ?>"
                            data-type="<?php echo $ap['type']; ?>"
                            data-location="<?php echo htmlspecialchars($ap['location'] ?? ''); ?>"
                            data-device="<?php echo htmlspecialchars($ap['tuya_device_id'] ?? ''); ?>"
                            data-status="<?php echo $ap['status']; ?>"
                            data-category="<?php echo htmlspecialchars($ap['device_category'] ?? ''); ?>"
                            data-common="<?php echo $ap['is_common'] ?? 0; ?>">
                        <i class="fas fa-edit"></i>
                    </button>
                    <form method="POST" class="inline">
                        <input type="hidden" name="action" value="delete">
                        <input type="hidden" name="ap_id" value="<?php echo $ap['id']; ?>">
                        <button type="submit" class="px-2 py-1 rounded-lg border border-red-200 text-red-500 text-xs hover:bg-red-50"
                                onclick="return confirm('Delete this access point?')">
                            <i class="fas fa-trash"></i>
                        </button>
                    </form>
                </div>
            </div>
        </div>
    <?php endforeach; ?>
    <?php if (empty($access_points)): ?>
        <div class="col-span-full text-center text-slate-400 py-8 text-sm">No access points configured.</div>
    <?php endif; ?>
</div>

<div class="bg-white rounded-xl border border-slate-100 overflow-hidden mb-4">
    <div class="flex items-center justify-between px-5 py-3.5 border-b border-slate-100">
        <h3 class="text-sm font-semibold text-slate-800">Access Logs</h3>
        <form method="GET" class="flex items-center gap-2">
            <input type="date" name="log_date" class="border border-slate-200 rounded-lg px-2.5 py-1.5 text-xs outline-none focus:border-indigo-400" value="<?php echo htmlspecialchars($date_filter); ?>">
            <button type="submit" class="px-2.5 py-1.5 rounded-lg bg-indigo-500 text-white text-xs hover:bg-indigo-600"><i class="fas fa-filter"></i></button>
        </form>
    </div>
    <div class="overflow-x-auto">
        <table class="w-full">
            <thead>
                <tr class="border-b border-slate-100">
                    <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">User / Visitor</th>
                    <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Access Point</th>
                    <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Direction</th>
                    <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Type</th>
                    <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Time</th>
                    <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Status</th>
                </tr>
            </thead>
            <tbody>
                <?php if (empty($logs)): ?>
                    <tr><td colspan="6" class="text-center text-slate-400 py-8 text-sm">No logs for selected date</td></tr>
                <?php else: ?>
                    <?php foreach ($logs as $l): ?>
                        <tr class="border-b border-slate-50 hover:bg-slate-50/50">
                            <td class="px-5 py-2.5 text-sm text-slate-700 font-medium"><?php echo htmlspecialchars($l['user_name'] ?? $l['visitor_name'] ?? 'Unknown'); ?></td>
                            <td class="px-5 py-2.5 text-sm text-slate-600"><?php echo htmlspecialchars($l['ap_name']); ?></td>
                            <td class="px-5 py-2.5 text-sm">
                                <?php if ($l['direction'] === 'entry'): ?>
                                    <span class="text-emerald-600"><i class="fas fa-arrow-right mr-1"></i>Entry</span>
                                <?php else: ?>
                                    <span class="text-red-500"><i class="fas fa-arrow-left mr-1"></i>Exit</span>
                                <?php endif; ?>
                            </td>
                            <td class="px-5 py-2.5 text-sm"><span class="inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-semibold bg-slate-100 text-slate-500"><?php echo strtoupper($l['access_type']); ?></span></td>
                            <td class="px-5 py-2.5 text-sm text-slate-500"><?php echo formatDate($l['timestamp'], 'H:i:s'); ?></td>
                            <td class="px-5 py-2.5 text-sm">
                                <?php
                                $log_colors = ['granted' => 'bg-emerald-50 text-emerald-700', 'denied' => 'bg-red-50 text-red-700'];
                                $lc = $log_colors[$l['status']] ?? 'bg-slate-100 text-slate-500';
                                ?>
                                <span class="inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-semibold <?php echo $lc; ?>"><?php echo ucfirst($l['status']); ?></span>
                            </td>
                        </tr>
                    <?php endforeach; ?>
                <?php endif; ?>
            </tbody>
        </table>
    </div>
    <?php if ($total_pages > 1): ?>
        <div class="px-5 py-3 border-t border-slate-100 flex justify-center gap-1">
            <a href="?log_date=<?php echo $date_filter; ?>&page=<?php echo $page - 1; ?>" class="px-2.5 py-1 rounded-lg text-xs font-semibold no-underline <?php echo $page <= 1 ? 'text-slate-300 pointer-events-none' : 'text-slate-500 hover:bg-slate-100'; ?>">Prev</a>
            <?php for ($p = max(1, $page - 2); $p <= min($total_pages, $page + 2); $p++): ?>
                <a href="?log_date=<?php echo $date_filter; ?>&page=<?php echo $p; ?>" class="px-2.5 py-1 rounded-lg text-xs font-semibold no-underline <?php echo $p === $page ? 'bg-indigo-500 text-white' : 'text-slate-500 hover:bg-slate-100'; ?>"><?php echo $p; ?></a>
            <?php endfor; ?>
            <a href="?log_date=<?php echo $date_filter; ?>&page=<?php echo $page + 1; ?>" class="px-2.5 py-1 rounded-lg text-xs font-semibold no-underline <?php echo $page >= $total_pages ? 'text-slate-300 pointer-events-none' : 'text-slate-500 hover:bg-slate-100'; ?>">Next</a>
        </div>
    <?php endif; ?>
</div>

<!-- Device Sharing Section (Common Devices Only) -->
<?php
$common_aps = array_filter($access_points, function($ap) { return !empty($ap['is_common']) && !empty($ap['tuya_device_id']); });
if (!empty($common_aps)):
?>
<div class="bg-white rounded-xl border border-slate-100 overflow-hidden mb-4">
    <div class="px-5 py-3.5 border-b border-slate-100">
        <h3 class="text-sm font-semibold text-slate-800"><i class="fas fa-share-alt mr-2"></i>Device Sharing - Common Doors</h3>
    </div>
    <div class="p-5">
        <?php foreach ($common_aps as $ap): ?>
            <div class="mb-6 pb-4 border-b border-slate-100 last:border-0 last:mb-0 last:pb-0">
                <div class="flex items-center justify-between mb-3">
                    <div class="flex items-center gap-2">
                        <span class="text-sm font-semibold text-slate-800"><?php echo htmlspecialchars($ap['name']); ?></span>
                        <span class="inline-flex items-center px-2 py-0.5 rounded-full text-[10px] font-semibold bg-emerald-50 text-emerald-700">Smart Lock Linked</span>
                    </div>
                    <form method="POST" class="inline">
                        <input type="hidden" name="action" value="share_all">
                        <input type="hidden" name="ap_id" value="<?php echo $ap['id']; ?>">
                        <button type="submit" class="px-3 py-1.5 rounded-lg border border-cyan-200 text-cyan-600 text-xs font-semibold hover:bg-cyan-50"
                                onclick="return confirm('Share this device with ALL approved residents?')">
                            <i class="fas fa-users mr-1"></i>Share to All
                        </button>
                    </form>
                </div>

                <form method="POST" class="flex gap-2 mb-3">
                    <input type="hidden" name="action" value="share_device">
                    <input type="hidden" name="ap_id" value="<?php echo $ap['id']; ?>">
                    <select name="share_user_id" class="flex-1 border border-slate-200 rounded-lg px-2.5 py-1.5 text-xs outline-none focus:border-indigo-400" required>
                        <option value="">Select Resident...</option>
                        <?php foreach ($society_residents as $r): ?>
                            <option value="<?php echo $r['id']; ?>">
                                <?php echo htmlspecialchars($r['name']); ?> (Flat <?php echo htmlspecialchars($r['flat_number']); ?>)
                            </option>
                        <?php endforeach; ?>
                    </select>
                    <button type="submit" class="px-3 py-1.5 rounded-lg bg-indigo-500 text-white text-xs font-semibold hover:bg-indigo-600">
                        <i class="fas fa-share mr-1"></i>Share
                    </button>
                </form>

                <?php $ap_shares = $shares_by_ap[$ap['id']] ?? []; ?>
                <?php if (!empty($ap_shares)): ?>
                    <div class="overflow-x-auto">
                        <table class="w-full">
                            <thead>
                                <tr class="border-b border-slate-100">
                                    <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-3 py-2 text-left">User Name</th>
                                    <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-3 py-2 text-left">Status</th>
                                    <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-3 py-2 text-left">Shared At</th>
                                    <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-3 py-2 text-left">Actions</th>
                                </tr>
                            </thead>
                            <tbody>
                                <?php foreach ($ap_shares as $share): ?>
                                    <tr class="border-b border-slate-50">
                                        <td class="px-3 py-2 text-sm text-slate-700"><?php echo htmlspecialchars($share['user_name']); ?></td>
                                        <td class="px-3 py-2 text-sm">
                                            <?php if ($share['status'] === 'active'): ?>
                                                <span class="inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-semibold bg-emerald-50 text-emerald-700">Active</span>
                                            <?php else: ?>
                                                <span class="inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-semibold bg-slate-100 text-slate-500">Revoked</span>
                                            <?php endif; ?>
                                        </td>
                                        <td class="px-3 py-2 text-sm text-slate-500"><?php echo date('M j, Y H:i', strtotime($share['shared_at'])); ?></td>
                                        <td class="px-3 py-2 text-sm">
                                            <?php if ($share['status'] === 'active'): ?>
                                                <form method="POST" class="inline">
                                                    <input type="hidden" name="action" value="revoke_share">
                                                    <input type="hidden" name="share_id" value="<?php echo $share['id']; ?>">
                                                    <button type="submit" class="px-2 py-1 rounded-lg border border-red-200 text-red-500 text-xs hover:bg-red-50"
                                                            onclick="return confirm('Revoke this share?')">
                                                        <i class="fas fa-times mr-1"></i>Revoke
                                                    </button>
                                                </form>
                                            <?php else: ?>
                                                <span class="text-slate-300">-</span>
                                            <?php endif; ?>
                                        </td>
                                    </tr>
                                <?php endforeach; ?>
                            </tbody>
                        </table>
                    </div>
                <?php else: ?>
                    <p class="text-slate-400 text-xs">No shares yet for this device.</p>
                <?php endif; ?>
            </div>
        <?php endforeach; ?>
    </div>
</div>
<?php endif; ?>

<!-- Add Access Point Modal -->
<div class="fixed inset-0 z-[9999] flex items-center justify-center hidden" id="addAPModal">
    <div class="absolute inset-0 bg-slate-900/50 backdrop-blur-sm" onclick="this.parentElement.classList.add('hidden')"></div>
    <div class="relative bg-white rounded-2xl shadow-2xl w-full max-w-md mx-4">
            <form method="POST">
                <input type="hidden" name="action" value="add">
                <div class="modal-header border-b border-slate-100 px-5 py-3.5">
                    <h5 class="text-sm font-semibold text-slate-800">Add Access Point</h5>
                    <button type="button" onclick="this.closest('[id]').classList.add('hidden')" class="text-slate-400 hover:text-slate-600"><i class="fa-solid fa-xmark"></i></button>
                </div>
                <div class="modal-body p-5 space-y-4">
                    <div>
                        <label class="block text-xs font-semibold text-slate-600 mb-1">Name</label>
                        <input type="text" name="ap_name" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 focus:ring-2 focus:ring-indigo-500/10" required>
                    </div>
                    <div>
                        <label class="block text-xs font-semibold text-slate-600 mb-1">Type</label>
                        <select name="ap_type" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 focus:ring-2 focus:ring-indigo-500/10">
                            <option value="main_gate">Main Gate</option>
                            <option value="tower_gate">Tower Gate</option>
                            <option value="door">Door</option>
                            <option value="parking_gate">Parking Gate</option>
                        </select>
                    </div>
                    <div>
                        <label class="block text-xs font-semibold text-slate-600 mb-1">Location</label>
                        <input type="text" name="ap_location" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 focus:ring-2 focus:ring-indigo-500/10">
                    </div>
                    <div>
                        <label class="block text-xs font-semibold text-slate-600 mb-1">Device ID</label>
                        <input type="text" name="device_id" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 focus:ring-2 focus:ring-indigo-500/10">
                    </div>
                    <hr class="border-slate-100">
                    <p class="text-xs text-slate-400">Smart Lock Settings (Optional)</p>
                    <div>
                        <label class="block text-xs font-semibold text-slate-600 mb-1">Device Category</label>
                        <select name="device_category" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 focus:ring-2 focus:ring-indigo-500/10">
                            <option value="">-- None --</option>
                            <option value="lock">Lock</option>
                            <option value="camera">Camera</option>
                            <option value="sensor">Sensor</option>
                        </select>
                    </div>
                    <div class="flex items-center gap-2">
                        <input type="checkbox" name="is_common" value="1" class="rounded border-slate-300 text-indigo-500 focus:ring-indigo-500" id="add_is_common">
                        <label for="add_is_common" class="text-sm text-slate-600">Common Door - accessible by all residents</label>
                    </div>
                </div>
                <div class="modal-footer border-t border-slate-100 px-5 py-3">
                    <button type="button" class="px-4 py-2 rounded-xl border border-slate-200 text-slate-600 text-sm font-semibold hover:bg-slate-50" onclick="this.closest('[id]').classList.add('hidden')">Cancel</button>
                   <button type="submit"
        id="addAPBtn"
        class="px-4 py-2 rounded-xl bg-indigo-500 text-white text-sm font-semibold hover:bg-indigo-600">
    Add
</button>
                </div>
            </form>
    </div>
</div>

<!-- Edit Access Point Modal -->
<div class="fixed inset-0 z-[9999] flex items-center justify-center hidden" id="editAPModal">
    <div class="absolute inset-0 bg-slate-900/50 backdrop-blur-sm" onclick="this.parentElement.classList.add('hidden')"></div>
    <div class="relative bg-white rounded-2xl shadow-2xl w-full max-w-md mx-4">
            <form method="POST">
                <input type="hidden" name="action" value="edit">
                <input type="hidden" name="ap_id" id="edit_ap_id">
                <div class="modal-header border-b border-slate-100 px-5 py-3.5">
                    <h5 class="text-sm font-semibold text-slate-800">Edit Access Point</h5>
                    <button type="button" onclick="this.closest('[id]').classList.add('hidden')" class="text-slate-400 hover:text-slate-600"><i class="fa-solid fa-xmark"></i></button>
                </div>
                <div class="modal-body p-5 space-y-4">
                    <div>
                        <label class="block text-xs font-semibold text-slate-600 mb-1">Name</label>
                        <input type="text" name="ap_name" id="edit_ap_name" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 focus:ring-2 focus:ring-indigo-500/10" required>
                    </div>
                    <div>
                        <label class="block text-xs font-semibold text-slate-600 mb-1">Type</label>
                        <select name="ap_type" id="edit_ap_type" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 focus:ring-2 focus:ring-indigo-500/10">
                            <option value="main_gate">Main Gate</option>
                            <option value="tower_gate">Tower Gate</option>
                            <option value="door">Door</option>
                            <option value="parking_gate">Parking Gate</option>
                        </select>
                    </div>
                    <div>
                        <label class="block text-xs font-semibold text-slate-600 mb-1">Location</label>
                        <input type="text" name="ap_location" id="edit_ap_location" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 focus:ring-2 focus:ring-indigo-500/10">
                    </div>
                    <div>
                        <label class="block text-xs font-semibold text-slate-600 mb-1">Device ID</label>
                        <input type="text" name="device_id" id="edit_ap_device" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 focus:ring-2 focus:ring-indigo-500/10">
                    </div>
                    <div>
                        <label class="block text-xs font-semibold text-slate-600 mb-1">Status</label>
                        <select name="ap_status" id="edit_ap_status" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 focus:ring-2 focus:ring-indigo-500/10">
                            <option value="active">Active</option>
                            <option value="inactive">Inactive</option>
                            <option value="maintenance">Maintenance</option>
                        </select>
                    </div>
                    <hr class="border-slate-100">
                    <p class="text-xs text-slate-400">Smart Lock Settings (Optional)</p>
                    <div>
                        <label class="block text-xs font-semibold text-slate-600 mb-1">Device Category</label>
                        <select name="device_category" id="edit_device_category" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 focus:ring-2 focus:ring-indigo-500/10">
                            <option value="">-- None --</option>
                            <option value="lock">Lock</option>
                            <option value="camera">Camera</option>
                            <option value="sensor">Sensor</option>
                        </select>
                    </div>
                    <div class="flex items-center gap-2">
                        <input type="checkbox" name="is_common" value="1" class="rounded border-slate-300 text-indigo-500 focus:ring-indigo-500" id="edit_is_common">
                        <label for="edit_is_common" class="text-sm text-slate-600">Common Door - accessible by all residents</label>
                    </div>
                </div>
                <div class="modal-footer border-t border-slate-100 px-5 py-3">
                    <button type="button" class="px-4 py-2 rounded-xl border border-slate-200 text-slate-600 text-sm font-semibold hover:bg-slate-50" onclick="this.closest('[id]').classList.add('hidden')">Cancel</button>
                    <button type="submit" class="px-4 py-2 rounded-xl bg-indigo-500 text-white text-sm font-semibold hover:bg-indigo-600">Save Changes</button>
                </div>
            </form>
    </div>
</div>

<?php require_once 'includes/footer.php'; ?>

<script>
$(document).ready(function() {

    // Existing Edit Modal Code
    $('.edit-ap').on('click', function() {
        $('#edit_ap_id').val($(this).data('id'));
        $('#edit_ap_name').val($(this).data('name'));
        $('#edit_ap_type').val($(this).data('type'));
        $('#edit_ap_location').val($(this).data('location'));
        $('#edit_ap_device').val($(this).data('device'));
        $('#edit_ap_status').val($(this).data('status'));
        $('#edit_device_category').val($(this).data('category'));

        $('#edit_is_common').prop('checked', $(this).data('common') == 1);

        $('#editAPModal').removeClass('hidden');
    });

    // Add Access Point Loading
    $('#addAPModal form').on('submit', function() {
        const btn = $('#addAPBtn');

        btn.prop('disabled', true);
        btn.html('<i class="fas fa-spinner fa-spin mr-2"></i>Adding...');
    });

});
</script>