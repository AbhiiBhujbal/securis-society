<?php
require_once 'includes/auth_check.php';
require_once __DIR__ . '/../include/dbconfig.php';
require_once __DIR__ . '/../include/helpers.php';

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $action = $_POST['action'] ?? '';

    if ($action === 'approve_visitor') {
        $vid = intval($_POST['visitor_id'] ?? 0);
        if ($vid > 0) {
            $qr = bin2hex(random_bytes(8));
            $pin = str_pad(rand(0, 999999), 6, '0', STR_PAD_LEFT);
            $stmt = $conn->prepare("UPDATE tbl_visitor SET status = 'approved', qr_code = ?, pin_code = ? WHERE id = ? AND society_id = ?");
            $stmt->bind_param('ssii', $qr, $pin, $vid, $society_id);
            $stmt->execute(); $stmt->close();
            $_SESSION['flash_success'] = 'Visitor approved.';
        }
    } elseif ($action === 'reject_visitor') {
        $vid = intval($_POST['visitor_id'] ?? 0);
        if ($vid > 0) {
            $stmt = $conn->prepare("UPDATE tbl_visitor SET status = 'rejected' WHERE id = ? AND society_id = ?");
            $stmt->bind_param('ii', $vid, $society_id);
            $stmt->execute(); $stmt->close();
            $_SESSION['flash_success'] = 'Visitor rejected.';
        }
    } elseif ($action === 'checkin_visitor') {
        $vid = intval($_POST['visitor_id'] ?? 0);
        if ($vid > 0) {
            $stmt = $conn->prepare("UPDATE tbl_visitor SET status = 'checked_in', checked_in_at = NOW() WHERE id = ? AND society_id = ?");
            $stmt->bind_param('ii', $vid, $society_id);
            $stmt->execute(); $stmt->close();
            $_SESSION['flash_success'] = 'Visitor checked in.';
        }
    } elseif ($action === 'checkout_visitor') {
        $vid = intval($_POST['visitor_id'] ?? 0);
        if ($vid > 0) {
            $stmt = $conn->prepare("UPDATE tbl_visitor SET status = 'checked_out', checked_out_at = NOW() WHERE id = ? AND society_id = ?");
            $stmt->bind_param('ii', $vid, $society_id);
            $stmt->execute(); $stmt->close();
            $_SESSION['flash_success'] = 'Visitor checked out.';
        }

    } elseif ($action === 'add_blacklist') {
        $name   = trim($_POST['bl_name']   ?? '');
        $phone  = trim(preg_replace('/[^0-9]/', '', $_POST['bl_phone'] ?? ''));
        $reason = trim($_POST['bl_reason'] ?? '');

        if ($name === '') {
            $_SESSION['flash_error'] = 'Please enter name.';
        } elseif (strlen($phone) !== 10 || !ctype_digit($phone)) {
            $_SESSION['flash_error'] = 'Phone number must be exactly 10 digits. Avoid country code.';
        } else {
            $blacklisted_by = !empty($admin_id) ? intval($admin_id) : 0;
            $stmt = $conn->prepare(
                "INSERT INTO tbl_visitor_blacklist (society_id, phone, name, reason, blacklisted_by)
                 VALUES (?, ?, ?, ?, ?)"
            );
            if (!$stmt) {
                $_SESSION['flash_error'] = 'DB error: ' . $conn->error;
            } else {
                $stmt->bind_param('isssi', $society_id, $phone, $name, $reason, $blacklisted_by);
                if (!$stmt->execute()) {
                    $_SESSION['flash_error'] = 'Error: ' . $stmt->error;
                } else {
                    $_SESSION['flash_success'] = 'Added to blacklist.';
                }
                $stmt->close();
            }
        }

    } elseif ($action === 'edit_blacklist') {
        $bl_id  = intval($_POST['bl_id'] ?? 0);
        $name   = trim($_POST['bl_name']   ?? '');
        $phone  = trim(preg_replace('/[^0-9]/', '', $_POST['bl_phone'] ?? ''));
        $reason = trim($_POST['bl_reason'] ?? '');

        if ($bl_id <= 0) {
            $_SESSION['flash_error'] = 'Invalid blacklist entry.';
        } elseif ($name === '') {
            $_SESSION['flash_error'] = 'Please enter name.';
        } elseif (strlen($phone) !== 10 || !ctype_digit($phone)) {
            $_SESSION['flash_error'] = 'Phone number must be exactly 10 digits. Avoid country code.';
        } else {
            $stmt = $conn->prepare(
                "UPDATE tbl_visitor_blacklist SET name = ?, phone = ?, reason = ? WHERE id = ? AND society_id = ?"
            );
            if (!$stmt) {
                $_SESSION['flash_error'] = 'DB error: ' . $conn->error;
            } else {
                $stmt->bind_param('sssii', $name, $phone, $reason, $bl_id, $society_id);
                if (!$stmt->execute()) {
                    $_SESSION['flash_error'] = 'Error: ' . $stmt->error;
                } else {
                    $_SESSION['flash_success'] = 'Blacklist entry updated.';
                }
                $stmt->close();
            }
        }

    } elseif ($action === 'remove_blacklist') {
        $bl_id = intval($_POST['bl_id'] ?? 0);
        if ($bl_id > 0) {
            $stmt = $conn->prepare("DELETE FROM tbl_visitor_blacklist WHERE id = ? AND society_id = ?");
            $stmt->bind_param('ii', $bl_id, $society_id);
            $stmt->execute();
            $stmt->close();
            $_SESSION['flash_success'] = 'Removed from blacklist.';
        }
    }

    $redirect_params = $_GET;
    if (!empty($_POST['active_panel'])) {
        $redirect_params['panel'] = $_POST['active_panel'];
    }
    header('Location: visitors.php?' . http_build_query($redirect_params));
    exit;
}

$date_from = $_GET['date_from'] ?? date('Y-m-d');
$date_to   = $_GET['date_to']   ?? date('Y-m-d');
$page      = max(1, intval($_GET['page'] ?? 1));
$per_page  = 20;
$offset    = ($page - 1) * $per_page;
$active_panel = $_GET['panel'] ?? '';
$show_log_only = isset($_GET['scroll']) && $_GET['scroll'] === 'log';

$stmt = $conn->prepare(
    "SELECT v.*, f.flat_number, tw.name as tower_name
     FROM tbl_visitor v
     JOIN tbl_flat f ON v.flat_id = f.id
     JOIN tbl_tower tw ON f.tower_id = tw.id
     WHERE v.society_id = ? AND DATE(v.created_at) BETWEEN ? AND ?
     ORDER BY v.created_at DESC
     LIMIT ? OFFSET ?"
);
$stmt->bind_param('issii', $society_id, $date_from, $date_to, $per_page, $offset);
$stmt->execute();
$visitors = $stmt->get_result()->fetch_all(MYSQLI_ASSOC);
$stmt->close();

$stmt = $conn->prepare(
    "SELECT COUNT(*) as cnt FROM tbl_visitor WHERE society_id = ? AND DATE(created_at) BETWEEN ? AND ?"
);
$stmt->bind_param('iss', $society_id, $date_from, $date_to);
$stmt->execute();
$total = $stmt->get_result()->fetch_assoc()['cnt'];
$stmt->close();
$total_pages = max(1, ceil($total / $per_page));

$stmt = $conn->prepare(
    "SELECT bl.*, a.name as blacklisted_by_name FROM tbl_visitor_blacklist bl
     LEFT JOIN tbl_admin a ON bl.blacklisted_by = a.id
     WHERE bl.society_id = ? ORDER BY bl.created_at ASC"
);
$stmt->bind_param('i', $society_id);
$stmt->execute();
$blacklist = $stmt->get_result()->fetch_all(MYSQLI_ASSOC);
$stmt->close();

$today_str = date('Y-m-d');
$stmt = $conn->prepare("SELECT COUNT(*) as cnt FROM tbl_visitor WHERE society_id = ? AND DATE(created_at) = ?");
$stmt->bind_param('is', $society_id, $today_str); $stmt->execute(); $stat_today = $stmt->get_result()->fetch_assoc()['cnt']; $stmt->close();

$stmt = $conn->prepare("SELECT COUNT(*) as cnt FROM tbl_visitor WHERE society_id = ? AND status = 'expected'");
$stmt->bind_param('i', $society_id); $stmt->execute(); $stat_expected = $stmt->get_result()->fetch_assoc()['cnt']; $stmt->close();

$stmt = $conn->prepare("SELECT COUNT(*) as cnt FROM tbl_visitor WHERE society_id = ? AND status = 'checked_in'");
$stmt->bind_param('i', $society_id); $stmt->execute(); $stat_inside = $stmt->get_result()->fetch_assoc()['cnt']; $stmt->close();

$stmt = $conn->prepare("SELECT COUNT(*) as cnt FROM tbl_visitor_blacklist WHERE society_id = ?");
$stmt->bind_param('i', $society_id); $stmt->execute(); $stat_blacklisted = $stmt->get_result()->fetch_assoc()['cnt']; $stmt->close();

$stmt = $conn->prepare(
    "SELECT v.*, f.flat_number, tw.name as tower_name
     FROM tbl_visitor v
     JOIN tbl_flat f ON v.flat_id = f.id
     JOIN tbl_tower tw ON f.tower_id = tw.id
     WHERE v.society_id = ? AND v.status = 'expected'
     ORDER BY v.created_at DESC"
);
$stmt->bind_param('i', $society_id);
$stmt->execute();
$expected_visitors = $stmt->get_result()->fetch_all(MYSQLI_ASSOC);
$stmt->close();

$stmt = $conn->prepare(
    "SELECT v.*, f.flat_number, tw.name as tower_name
     FROM tbl_visitor v
     JOIN tbl_flat f ON v.flat_id = f.id
     JOIN tbl_tower tw ON f.tower_id = tw.id
     WHERE v.society_id = ? AND v.status = 'checked_in'
     ORDER BY v.checked_in_at DESC"
);
$stmt->bind_param('i', $society_id);
$stmt->execute();
$inside_visitors = $stmt->get_result()->fetch_all(MYSQLI_ASSOC);
$stmt->close();

require_once 'includes/header.php';
require_once 'includes/sidebar.php';
?>

<div class="flex items-center justify-between mb-6">
    <div>
        <h1 class="text-xl font-bold text-slate-800">Visitors & Access</h1>
        <p class="text-sm text-slate-500 mt-0.5">Visitor logs and blacklist management</p>
    </div>
</div>

<div class="grid grid-cols-2 md:grid-cols-4 gap-4 mb-6">
    <?php
    $visitor_stats = [
        ['Today',            $stat_today,       'fa-calendar-day',       'text-blue-600',    'bg-blue-50',    'border-blue-200',    'hover:bg-blue-50/60',    'hover:border-blue-400',    'group-hover:bg-blue-600 group-hover:text-white',    "?date_from={$today_str}&date_to={$today_str}&scroll=log", ''],
        ['Expected',         $stat_expected,    'fa-clock',              'text-cyan-600',    'bg-cyan-50',    'border-cyan-200',    'hover:bg-cyan-50/60',    'hover:border-cyan-400',    'group-hover:bg-cyan-600 group-hover:text-white',    "#", 'expected'],
        ['Currently Inside', $stat_inside,      'fa-right-to-bracket',   'text-emerald-600', 'bg-emerald-50', 'border-emerald-200', 'hover:bg-emerald-50/60', 'hover:border-emerald-400', 'group-hover:bg-emerald-600 group-hover:text-white', "#", 'inside'],
        ['Blacklisted',      $stat_blacklisted, 'fa-ban',                'text-red-600',     'bg-red-50',     'border-red-200',     'hover:bg-red-50/60',     'hover:border-red-400',     'group-hover:bg-red-600 group-hover:text-white',     "#", 'blacklist'],
    ];
    foreach ($visitor_stats as $s): ?>
    <a href="<?php echo $s[9]; ?>"
       <?php if (!empty($s[10])): ?>onclick="event.preventDefault(); showPanel('<?php echo $s[10]; ?>')"<?php endif; ?>
       class="bg-white rounded-xl border <?php echo $s[5]; ?> p-4 shadow-sm hover:shadow-md hover:-translate-y-0.5 <?php echo $s[6]; ?> <?php echo $s[7]; ?> transition-all cursor-pointer block group no-underline">
        <div class="flex items-center justify-between">
            <div class="flex-1">
                <div class="text-[10px] font-bold <?php echo $s[3]; ?> uppercase tracking-wider mb-1"><?php echo $s[0]; ?></div>
                <div class="text-2xl font-black text-slate-800 tracking-tight"><?php echo $s[1]; ?></div>
            </div>
            <div class="w-10 h-10 rounded-xl <?php echo $s[4]; ?> <?php echo $s[8]; ?> flex items-center justify-center transition-all group-hover:scale-110">
                <i class="fa-solid <?php echo $s[2]; ?> text-sm <?php echo $s[3]; ?> group-hover:text-white"></i>
            </div>
        </div>
    </a>
    <?php endforeach; ?>
</div>

<!-- ===== Expected (Pending) Panel ===== -->
<div id="panel_expected" class="<?php echo $active_panel === 'expected' ? '' : 'hidden'; ?> mb-6">
    <div class="bg-white rounded-xl border border-slate-100 overflow-hidden shadow-md">
        <div class="flex items-center justify-between px-5 py-3.5 border-b border-slate-100">
            <h3 class="text-sm font-semibold text-slate-800 uppercase tracking-tight">
                <a href="#" onclick="hidePanel('expected'); return false;" class="no-underline mr-2 text-slate-400 hover:text-slate-600"><i class="fas fa-arrow-left"></i></a>
                PENDING / EXPECTED VISITORS
            </h3>
        </div>
        <div class="overflow-x-auto">
            <table class="w-full">
                <thead>
                    <tr class="border-b border-slate-100">
                        <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Name</th>
                        <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Phone</th>
                        <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Type</th>
                        <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Flat</th>
                        <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Purpose</th>
                        <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Requested At</th>
                        <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-center">Actions</th>
                    </tr>
                </thead>
                <tbody>
                    <?php if (empty($expected_visitors)): ?>
                        <tr><td colspan="7" class="text-center text-slate-400 py-8 text-sm">No pending visitors</td></tr>
                    <?php else: ?>
                        <?php foreach ($expected_visitors as $v): ?>
                            <tr class="border-b border-slate-50 hover:bg-slate-50/50">
                                <td class="px-5 py-2.5 text-sm text-slate-700 font-medium cursor-pointer" onclick="openVisitorDetail(<?php echo htmlspecialchars(json_encode($v)); ?>)"><?php echo htmlspecialchars($v['name']); ?></td>
                                <td class="px-5 py-2.5 text-sm text-slate-500"><?php echo htmlspecialchars($v['phone'] ?? '-'); ?></td>
                                <td class="px-5 py-2.5 text-sm"><span class="inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-semibold bg-slate-100 text-slate-500"><?php echo ucfirst($v['visitor_type']); ?></span></td>
                                <td class="px-5 py-2.5 text-sm text-slate-600"><?php echo htmlspecialchars($v['tower_name'] . ' - ' . $v['flat_number']); ?></td>
                                <td class="px-5 py-2.5 text-sm text-slate-500"><?php echo htmlspecialchars($v['purpose'] ?? '-'); ?></td>
                                <td class="px-5 py-2.5 text-sm text-slate-500"><?php echo $v['created_at'] ? date('d M, H:i', strtotime($v['created_at'])) : '-'; ?></td>
                                <td class="px-5 py-2.5 text-sm text-center">
                                    <div class="flex items-center justify-center gap-2">
                                        <form method="POST" class="inline">
                                            <input type="hidden" name="action" value="approve_visitor">
                                            <input type="hidden" name="visitor_id" value="<?php echo $v['id']; ?>">
                                            <input type="hidden" name="active_panel" value="expected">
                                            <button type="submit" class="px-3 py-1 rounded-lg bg-emerald-100 text-emerald-700 hover:bg-emerald-500 hover:text-white text-xs font-semibold transition-all">
                                                <i class="fa-solid fa-check mr-1"></i>Approve
                                            </button>
                                        </form>
                                        <form method="POST" class="inline">
                                            <input type="hidden" name="action" value="reject_visitor">
                                            <input type="hidden" name="visitor_id" value="<?php echo $v['id']; ?>">
                                            <input type="hidden" name="active_panel" value="expected">
                                            <button type="submit" class="px-3 py-1 rounded-lg bg-red-100 text-red-700 hover:bg-red-500 hover:text-white text-xs font-semibold transition-all" onclick="return confirm('Reject visitor?')">
                                                <i class="fa-solid fa-xmark mr-1"></i>Reject
                                            </button>
                                        </form>
                                    </div>
                                </td>
                            </tr>
                        <?php endforeach; ?>
                    <?php endif; ?>
                </tbody>
            </table>
        </div>
    </div>
</div>

<!-- ===== Currently Inside Panel ===== -->
<div id="panel_inside" class="<?php echo $active_panel === 'inside' ? '' : 'hidden'; ?> mb-6">
    <div class="bg-white rounded-xl border border-slate-100 overflow-hidden shadow-md">
        <div class="flex items-center justify-between px-5 py-3.5 border-b border-slate-100">
            <h3 class="text-sm font-semibold text-slate-800 uppercase tracking-tight">
                <a href="#" onclick="hidePanel('inside'); return false;" class="no-underline mr-2 text-slate-400 hover:text-slate-600"><i class="fas fa-arrow-left"></i></a>
                CURRENTLY INSIDE
            </h3>
        </div>
        <div class="overflow-x-auto">
            <table class="w-full">
                <thead>
                    <tr class="border-b border-slate-100">
                        <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Name</th>
                        <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Tower</th>
                        <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Flat No</th>
                        <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Purpose</th>
                        <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Checked In At</th>
                        <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-center">Action</th>
                    </tr>
                </thead>
                <tbody>
                    <?php if (empty($inside_visitors)): ?>
                        <tr><td colspan="6" class="text-center text-slate-400 py-8 text-sm">No visitors currently inside</td></tr>
                    <?php else: ?>
                        <?php foreach ($inside_visitors as $v): ?>
                            <tr class="border-b border-slate-50 hover:bg-slate-50/50">
                                <td class="px-5 py-2.5 text-sm text-slate-700 font-medium cursor-pointer" onclick="openVisitorDetail(<?php echo htmlspecialchars(json_encode($v)); ?>)"><?php echo htmlspecialchars($v['name']); ?></td>
                                <td class="px-5 py-2.5 text-sm text-slate-600"><?php echo htmlspecialchars($v['tower_name']); ?></td>
                                <td class="px-5 py-2.5 text-sm text-slate-600"><?php echo htmlspecialchars($v['flat_number']); ?></td>
                                <td class="px-5 py-2.5 text-sm text-slate-500"><?php echo htmlspecialchars($v['purpose'] ?? '-'); ?></td>
                                <td class="px-5 py-2.5 text-sm text-slate-500"><?php echo $v['checked_in_at'] ? date('d M, H:i', strtotime($v['checked_in_at'])) : '-'; ?></td>
                                <td class="px-5 py-2.5 text-sm text-center">
                                    <form method="POST" class="inline">
                                        <input type="hidden" name="action" value="checkout_visitor">
                                        <input type="hidden" name="visitor_id" value="<?php echo $v['id']; ?>">
                                        <input type="hidden" name="active_panel" value="inside">
                                        <button type="submit" class="px-3 py-1 rounded-lg bg-indigo-100 text-indigo-700 hover:bg-indigo-500 hover:text-white text-xs font-semibold transition-all">
                                            <i class="fa-solid fa-right-from-bracket mr-1"></i>Check Out
                                        </button>
                                    </form>
                                </td>
                            </tr>
                        <?php endforeach; ?>
                    <?php endif; ?>
                </tbody>
            </table>
        </div>
    </div>
</div>

<!-- ===== Blacklist Panel ===== -->
<div id="panel_blacklist" class="<?php echo $active_panel === 'blacklist' ? '' : 'hidden'; ?> mb-6">
    <div class="bg-white rounded-xl border border-slate-100 overflow-hidden shadow-md">
        <div class="flex items-center justify-between px-5 py-3.5 border-b border-slate-100">
            <h3 class="text-sm font-semibold text-slate-800 uppercase tracking-tight">
                <a href="#" onclick="hidePanel('blacklist'); return false;" class="no-underline mr-2 text-slate-400 hover:text-slate-600"><i class="fas fa-arrow-left"></i></a>
                BLACKLISTED VISITORS
            </h3>
            <button class="px-3 py-1.5 rounded-lg bg-red-500 text-white text-xs font-semibold hover:bg-red-600 transition-colors" onclick="document.getElementById('addBlacklistModal').classList.remove('hidden')">
                <i class="fas fa-plus mr-1"></i>Add
            </button>
        </div>
        <div class="overflow-x-auto">
            <table class="w-full">
                <thead>
                    <tr class="border-b border-slate-100">
                        <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Name</th>
                        <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Phone</th>
                        <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Reason</th>
                        <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Blacklisted By</th>
                        <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Date</th>
                        <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Action</th>
                    </tr>
                </thead>
                <tbody>
                    <?php if (empty($blacklist)): ?>
                        <tr><td colspan="6" class="text-center text-slate-400 py-8 text-sm">No blacklisted visitors</td></tr>
                    <?php else: ?>
                        <?php foreach ($blacklist as $bl): ?>
                            <tr class="border-b border-slate-50 hover:bg-slate-50/50">
                                <td class="px-5 py-2.5 text-sm text-slate-700 font-medium"><?php echo htmlspecialchars($bl['name'] ?? '-'); ?></td>
                                <td class="px-5 py-2.5 text-sm text-slate-500"><?php echo htmlspecialchars($bl['phone'] ?? '-'); ?></td>
                                <td class="px-5 py-2.5 text-sm text-slate-500"><?php echo htmlspecialchars($bl['reason'] ?? '-'); ?></td>
                                <td class="px-5 py-2.5 text-sm text-slate-500"><?php echo htmlspecialchars($bl['blacklisted_by_name'] ?? '-'); ?></td>
                                <td class="px-5 py-2.5 text-sm text-slate-500"><?php echo $bl['created_at'] ? date('d M Y', strtotime($bl['created_at'])) : '-'; ?></td>
                                <td class="px-5 py-2.5 text-sm">
                                    <div class="flex items-center gap-2">
                                        <button type="button"
                                                class="w-8 h-8 rounded-lg border border-slate-200 text-slate-500 hover:bg-indigo-500 hover:text-white hover:border-indigo-500 transition-colors flex items-center justify-center"
                                                onclick="openEditBlacklist(<?php echo htmlspecialchars(json_encode($bl)); ?>)"
                                                title="Edit">
                                            <i class="fas fa-pen text-xs"></i>
                                        </button>
                                        <form method="POST" class="inline">
                                            <input type="hidden" name="action" value="remove_blacklist">
                                            <input type="hidden" name="bl_id" value="<?php echo $bl['id']; ?>">
                                            <input type="hidden" name="active_panel" value="blacklist">
                                            <button type="submit"
                                                    class="w-8 h-8 rounded-lg border border-red-200 text-red-500 hover:bg-red-500 hover:text-white transition-colors flex items-center justify-center"
                                                    onclick="return confirm('Remove from blacklist?')"
                                                    title="Remove">
                                                <i class="fas fa-trash text-xs"></i>
                                            </button>
                                        </form>
                                    </div>
                                </td>
                            </tr>
                        <?php endforeach; ?>
                    <?php endif; ?>
                </tbody>
            </table>
        </div>
    </div>
</div>

<!-- ===== Main content area ===== -->
<div id="main_content_area" class="<?php echo $show_log_only ? 'block' : 'grid grid-cols-1 lg:grid-cols-3 gap-4'; ?> transition-all duration-300">

    <!-- Visitor Log -->
    <div class="<?php echo $show_log_only ? 'w-full' : 'lg:col-span-2'; ?>">
        <div id="visitor_log_card" class="bg-white rounded-2xl border border-slate-200 overflow-hidden shadow-[0_4px_14px_rgba(0,0,0,0.08)] hover:shadow-[0_6px_20px_rgba(0,0,0,0.12)] hover:-translate-y-0.5 transition-all duration-300">
            <div class="flex items-center justify-between px-5 py-3.5 border-b border-slate-100">
                <div class="flex items-center gap-3">
                    <?php if ($show_log_only): ?>
                    <a href="visitors.php" class="text-slate-500 hover:text-slate-700 no-underline">
                        <i class="fas fa-arrow-left"></i>
                    </a>
                    <?php endif; ?>
                    <h3 class="text-sm font-semibold text-slate-800">Visitor Log</h3>
                    <?php if ($show_log_only): ?>
                    <span class="inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-semibold bg-blue-50 text-blue-600 border border-blue-200">
                        <i class="fa-solid fa-calendar-day mr-1 text-[10px]"></i>Today
                    </span>
                    <?php endif; ?>
                </div>
                <form method="GET" class="flex items-center gap-2">
                    <?php if ($show_log_only): ?>
                    <input type="hidden" name="scroll" value="log">
                    <?php endif; ?>
                    <input type="date" name="date_from" class="border border-slate-200 rounded-lg px-2.5 py-1.5 text-xs outline-none focus:border-indigo-400" value="<?php echo htmlspecialchars($date_from); ?>">
                    <span class="text-slate-400 text-xs">to</span>
                    <input type="date" name="date_to" class="border border-slate-200 rounded-lg px-2.5 py-1.5 text-xs outline-none focus:border-indigo-400" value="<?php echo htmlspecialchars($date_to); ?>">
                    <button type="submit" class="px-2.5 py-1.5 rounded-lg bg-indigo-500 text-white text-xs hover:bg-indigo-600"><i class="fas fa-filter"></i></button>
                </form>
            </div>
            <div class="overflow-x-auto">
                <table class="w-full">
                    <thead>
                        <tr class="border-b border-slate-100">
                            <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Name</th>
                            <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Phone</th>
                            <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Type</th>
                            <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Flat</th>
                            <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Status</th>
                            <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Check-In</th>
                            <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-center">Actions</th>
                        </tr>
                    </thead>
                    <tbody>
                        <?php if (empty($visitors)): ?>
                            <tr><td colspan="7" class="text-center text-slate-400 py-8 text-sm">No visitors for selected date range</td></tr>
                        <?php else: ?>
                            <?php foreach ($visitors as $v):
                                $vs_colors = [
                                    'expected'    => 'bg-blue-50 text-blue-700',
                                    'checked_in'  => 'bg-cyan-50 text-cyan-700',
                                    'checked_out' => 'bg-emerald-50 text-emerald-700',
                                    'approved'    => 'bg-emerald-50 text-emerald-700',
                                    'rejected'    => 'bg-red-50 text-red-700',
                                    'expired'     => 'bg-slate-100 text-slate-500',
                                ];
                                $vsc = $vs_colors[$v['status']] ?? 'bg-slate-100 text-slate-500';
                            ?>
                                <tr class="border-b border-slate-50 hover:bg-slate-50/50 cursor-pointer">
                                    <td class="px-5 py-2.5 text-sm text-slate-700 font-medium" onclick="openVisitorDetail(<?php echo htmlspecialchars(json_encode($v)); ?>)"><?php echo htmlspecialchars($v['name']); ?></td>
                                    <td class="px-5 py-2.5 text-sm text-slate-500" onclick="openVisitorDetail(<?php echo htmlspecialchars(json_encode($v)); ?>)"><?php echo htmlspecialchars($v['phone'] ?? '-'); ?></td>
                                    <td class="px-5 py-2.5 text-sm" onclick="openVisitorDetail(<?php echo htmlspecialchars(json_encode($v)); ?>)"><span class="inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-semibold bg-slate-100 text-slate-500"><?php echo ucfirst($v['visitor_type']); ?></span></td>
                                    <td class="px-5 py-2.5 text-sm text-slate-600" onclick="openVisitorDetail(<?php echo htmlspecialchars(json_encode($v)); ?>)"><?php echo htmlspecialchars($v['tower_name'] . ' - ' . $v['flat_number']); ?></td>
                                    <td class="px-5 py-2.5 text-sm" onclick="openVisitorDetail(<?php echo htmlspecialchars(json_encode($v)); ?>)">
                                        <span class="inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-semibold <?php echo $vsc; ?>"><?php echo ucfirst(str_replace('_', ' ', $v['status'])); ?></span>
                                    </td>
                                    <td class="px-5 py-2.5 text-sm text-slate-500" onclick="openVisitorDetail(<?php echo htmlspecialchars(json_encode($v)); ?>)"><?php echo $v['checked_in_at'] ? formatDate($v['checked_in_at'], 'H:i') : '-'; ?></td>
                                    <td class="px-5 py-2.5 text-sm text-center">
                                        <div class="flex items-center justify-center gap-2">
                                            <?php if ($v['status'] === 'expected'): ?>
                                                <form method="POST" class="inline">
                                                    <input type="hidden" name="action" value="approve_visitor">
                                                    <input type="hidden" name="visitor_id" value="<?php echo $v['id']; ?>">
                                                    <button type="submit" class="w-7 h-7 rounded-full bg-emerald-100 text-emerald-600 hover:bg-emerald-500 hover:text-white transition-all">
                                                        <i class="fa-solid fa-check text-[10px]"></i>
                                                    </button>
                                                </form>
                                                <form method="POST" class="inline">
                                                    <input type="hidden" name="action" value="reject_visitor">
                                                    <input type="hidden" name="visitor_id" value="<?php echo $v['id']; ?>">
                                                    <button type="submit" class="w-7 h-7 rounded-full bg-red-100 text-red-600 hover:bg-red-500 hover:text-white transition-all" onclick="return confirm('Reject visitor?')">
                                                        <i class="fa-solid fa-xmark text-[10px]"></i>
                                                    </button>
                                                </form>
                                            <?php else: ?>
                                                <i class="fa-solid fa-ellipsis text-slate-200"></i>
                                            <?php endif; ?>
                                        </div>
                                    </td>
                                </tr>
                            <?php endforeach; ?>
                        <?php endif; ?>
                    </tbody>
                </table>
            </div>
            <?php if ($total_pages > 1): ?>
                <div class="px-5 py-3 border-t border-slate-100 flex justify-center gap-1">
                    <a href="?date_from=<?php echo $date_from; ?>&date_to=<?php echo $date_to; ?><?php echo $show_log_only ? '&scroll=log' : ''; ?>&page=<?php echo $page - 1; ?>" class="px-2.5 py-1 rounded-lg text-xs font-semibold no-underline <?php echo $page <= 1 ? 'text-slate-300 pointer-events-none' : 'text-slate-500 hover:bg-slate-100'; ?>">Prev</a>
                    <?php for ($p = max(1, $page - 2); $p <= min($total_pages, $page + 2); $p++): ?>
                        <a href="?date_from=<?php echo $date_from; ?>&date_to=<?php echo $date_to; ?><?php echo $show_log_only ? '&scroll=log' : ''; ?>&page=<?php echo $p; ?>" class="px-2.5 py-1 rounded-lg text-xs font-semibold no-underline <?php echo $p === $page ? 'bg-indigo-500 text-white' : 'text-slate-500 hover:bg-slate-100'; ?>"><?php echo $p; ?></a>
                    <?php endfor; ?>
                    <a href="?date_from=<?php echo $date_from; ?>&date_to=<?php echo $date_to; ?><?php echo $show_log_only ? '&scroll=log' : ''; ?>&page=<?php echo $page + 1; ?>" class="px-2.5 py-1 rounded-lg text-xs font-semibold no-underline <?php echo $page >= $total_pages ? 'text-slate-300 pointer-events-none' : 'text-slate-500 hover:bg-slate-100'; ?>">Next</a>
                </div>
            <?php endif; ?>
        </div>
    </div>

    <!-- Right sidebar: hidden when show_log_only -->
    <?php if (!$show_log_only): ?>
    <div>
        <div class="bg-white rounded-2xl border border-slate-200 overflow-hidden shadow-[0_4px_14px_rgba(0,0,0,0.08)] hover:shadow-[0_6px_20px_rgba(0,0,0,0.12)] hover:-translate-y-0.5 transition-all duration-300">
            <div class="flex items-center justify-between px-5 py-3.5 border-b border-slate-100">
                <h3 class="text-sm font-semibold text-slate-800">Blacklist</h3>
                <button class="px-3 py-1.5 rounded-lg bg-red-500 text-white text-xs font-semibold hover:bg-red-600" onclick="document.getElementById('addBlacklistModal').classList.remove('hidden')">
                    <i class="fas fa-plus mr-1"></i>Add
                </button>
            </div>
            <div class="overflow-x-auto">
                <table class="w-full">
                    <thead>
                        <tr class="border-b border-slate-100">
                            <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Name</th>
                            <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Phone</th>
                            <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Action</th>
                        </tr>
                    </thead>
                    <tbody>
                        <?php if (empty($blacklist)): ?>
                            <tr><td colspan="3" class="text-center text-slate-400 py-6 text-sm">No blacklisted visitors</td></tr>
                        <?php else: ?>
                            <?php foreach (array_slice($blacklist, 0, 3) as $bl): ?>
                                <tr class="border-b border-slate-50 hover:bg-slate-50/50">
                                    <td class="px-5 py-2.5 text-sm text-slate-700">
                                        <?php echo htmlspecialchars($bl['name'] ?? '-'); ?>
                                        <?php if ($bl['reason']): ?>
                                            <br><span class="text-xs text-slate-400"><?php echo htmlspecialchars($bl['reason']); ?></span>
                                        <?php endif; ?>
                                    </td>
                                    <td class="px-5 py-2.5 text-sm text-slate-500"><?php echo htmlspecialchars($bl['phone'] ?? '-'); ?></td>
                                    <td class="px-5 py-2.5 text-sm">
                                        <div class="flex items-center gap-1.5">
                                            <button type="button"
                                                    class="w-7 h-7 rounded-lg border border-slate-200 text-slate-500 hover:bg-indigo-500 hover:text-white hover:border-indigo-500 flex items-center justify-center"
                                                    onclick="openEditBlacklist(<?php echo htmlspecialchars(json_encode($bl)); ?>)"
                                                    title="Edit">
                                                <i class="fas fa-pen text-xs"></i>
                                            </button>
                                            <form method="POST" class="inline">
                                                <input type="hidden" name="action" value="remove_blacklist">
                                                <input type="hidden" name="bl_id" value="<?php echo $bl['id']; ?>">
                                                <button type="submit"
                                                        class="w-7 h-7 rounded-lg border border-red-200 text-red-500 hover:bg-red-500 hover:text-white flex items-center justify-center"
                                                        onclick="return confirm('Remove from blacklist?')"
                                                        title="Remove">
                                                    <i class="fas fa-trash text-xs"></i>
                                                </button>
                                            </form>
                                        </div>
                                    </td>
                                </tr>
                            <?php endforeach; ?>
                        <?php endif; ?>
                    </tbody>
                </table>
            </div>
        </div>
    </div>
    <?php endif; ?>

</div>

<!-- Add Blacklist Modal -->
<div class="fixed inset-0 z-[9999] flex items-center justify-center <?php echo !empty($_SESSION['flash_error']) ? '' : 'hidden'; ?>" id="addBlacklistModal">
    <div class="absolute inset-0 bg-slate-900/50 backdrop-blur-sm" onclick="this.parentElement.classList.add('hidden')"></div>
    <div class="relative bg-white rounded-2xl shadow-2xl w-full max-w-md mx-4">
        <form method="POST" onsubmit="return showAdding(this)">
            <input type="hidden" name="action" value="add_blacklist">
            <input type="hidden" name="active_panel" value="blacklist">
            <div class="modal-header border-b border-slate-100 px-5 py-3.5 flex items-center justify-between">
                <h5 class="text-sm font-semibold text-slate-800">Add to Blacklist</h5>
                <button type="button" onclick="this.closest('#addBlacklistModal').classList.add('hidden')" class="text-slate-400 hover:text-slate-600"><i class="fa-solid fa-xmark"></i></button>
            </div>
            <div class="modal-body p-5 space-y-4">
                <?php if (!empty($_SESSION['flash_error'])): ?>
                <div class="bg-red-50 text-red-700 border border-red-200 rounded-xl px-3 py-2 text-sm font-semibold">
                    <?php echo htmlspecialchars($_SESSION['flash_error']); unset($_SESSION['flash_error']); ?>
                </div>
                <?php endif; ?>
                <div>
                    <label class="block text-xs font-semibold text-slate-600 mb-1">Name</label>
                    <input type="text" name="bl_name" required class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 focus:ring-2 focus:ring-indigo-500/10">
                </div>
                <div>
                    <label class="block text-xs font-semibold text-slate-600 mb-1">Phone</label>
                    <input type="text" name="bl_phone" maxlength="10" pattern="[0-9]{10}" inputmode="numeric"
                           oninput="this.value=this.value.replace(/[^0-9]/g,'').slice(0,10)"
                           placeholder="Enter 10 digit phone number"
                           required
                           class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 focus:ring-2 focus:ring-indigo-500/10">
                </div>
                <div>
                    <label class="block text-xs font-semibold text-slate-600 mb-1">Reason</label>
                    <textarea name="bl_reason" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 focus:ring-2 focus:ring-indigo-500/10" rows="3"></textarea>
                </div>
            </div>
            <div class="modal-footer border-t border-slate-100 px-5 py-3 flex justify-end gap-2">
                <button type="button" class="px-4 py-2 rounded-xl border border-slate-200 text-slate-600 text-sm font-semibold hover:bg-slate-50" onclick="this.closest('#addBlacklistModal').classList.add('hidden')">Cancel</button>
                <button type="submit" class="px-4 py-2 rounded-xl bg-red-500 text-white text-sm font-semibold hover:bg-red-600">
                    Add to Blacklist
                </button>
            </div>
        </form>
    </div>
</div>

<!-- Edit Blacklist Modal -->
<div class="fixed inset-0 z-[9999] flex items-center justify-center hidden" id="editBlacklistModal">
    <div class="absolute inset-0 bg-slate-900/50 backdrop-blur-sm" onclick="this.parentElement.classList.add('hidden')"></div>
    <div class="relative bg-white rounded-2xl shadow-2xl w-full max-w-md mx-4">
        <form method="POST" onsubmit="return showEditing(this)">
            <input type="hidden" name="action" value="edit_blacklist">
            <input type="hidden" name="active_panel" value="blacklist">
            <input type="hidden" name="bl_id" id="ebl_id" value="">
            <div class="modal-header border-b border-slate-100 px-5 py-3.5 flex items-center justify-between">
                <h5 class="text-sm font-semibold text-slate-800">Edit Blacklist Entry</h5>
                <button type="button" onclick="this.closest('#editBlacklistModal').classList.add('hidden')" class="text-slate-400 hover:text-slate-600"><i class="fa-solid fa-xmark"></i></button>
            </div>
            <div class="modal-body p-5 space-y-4">
                <div>
                    <label class="block text-xs font-semibold text-slate-600 mb-1">Name</label>
                    <input type="text" name="bl_name" id="ebl_name" required class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 focus:ring-2 focus:ring-indigo-500/10">
                </div>
                <div>
                    <label class="block text-xs font-semibold text-slate-600 mb-1">Phone</label>
                    <input type="text" name="bl_phone" id="ebl_phone" maxlength="10" pattern="[0-9]{10}" inputmode="numeric"
                           oninput="this.value=this.value.replace(/[^0-9]/g,'').slice(0,10)"
                           placeholder="Enter 10 digit phone number"
                           required
                           class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 focus:ring-2 focus:ring-indigo-500/10">
                </div>
                <div>
                    <label class="block text-xs font-semibold text-slate-600 mb-1">Reason</label>
                    <textarea name="bl_reason" id="ebl_reason" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 focus:ring-2 focus:ring-indigo-500/10" rows="3"></textarea>
                </div>
            </div>
            <div class="modal-footer border-t border-slate-100 px-5 py-3 flex justify-end gap-2">
                <button type="button" class="px-4 py-2 rounded-xl border border-slate-200 text-slate-600 text-sm font-semibold hover:bg-slate-50" onclick="this.closest('#editBlacklistModal').classList.add('hidden')">Cancel</button>
                <button type="submit" class="px-4 py-2 rounded-xl bg-indigo-500 text-white text-sm font-semibold hover:bg-indigo-600">
                    Save Changes
                </button>
            </div>
        </form>
    </div>
</div>

<!-- Visitor Detail Modal -->
<div class="fixed inset-0 z-[9999] flex items-center justify-center hidden" id="visitorDetailModal">
    <div class="absolute inset-0 bg-slate-900/50 backdrop-blur-sm" onclick="this.parentElement.classList.add('hidden')"></div>
    <div class="relative bg-white rounded-2xl shadow-2xl w-full max-w-2xl mx-4 max-h-[90vh] overflow-y-auto">
        <div class="flex items-center justify-between px-6 py-4 border-b border-slate-100">
            <h3 class="text-base font-bold text-slate-800">Visitor Details</h3>
            <button onclick="document.getElementById('visitorDetailModal').classList.add('hidden')" class="w-8 h-8 rounded-lg hover:bg-slate-100 flex items-center justify-center text-slate-400 hover:text-slate-600">
                <i class="fa-solid fa-xmark"></i>
            </button>
        </div>
        <div class="p-6">
            <div class="flex gap-6">
                <div class="flex-1">
                    <div class="flex items-center gap-4 mb-5">
                        <div class="w-14 h-14 rounded-2xl bg-indigo-50 flex items-center justify-center flex-shrink-0">
                            <span id="vd_avatar" class="text-indigo-600 text-xl font-bold"></span>
                        </div>
                        <div>
                            <div id="vd_name" class="text-lg font-bold text-slate-800"></div>
                            <div class="flex items-center gap-2 mt-1">
                                <span id="vd_status" class="inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-semibold"></span>
                                <span id="vd_type" class="inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-semibold bg-slate-100 text-slate-500"></span>
                            </div>
                        </div>
                    </div>
                    <div class="grid grid-cols-2 gap-3 mb-5">
                        <div class="bg-slate-50 rounded-xl p-3">
                            <div class="text-[10px] font-semibold text-slate-400 uppercase tracking-wide">Phone</div>
                            <div id="vd_phone" class="text-sm font-medium text-slate-700 mt-0.5"></div>
                        </div>
                        <div class="bg-slate-50 rounded-xl p-3">
                            <div class="text-[10px] font-semibold text-slate-400 uppercase tracking-wide">Flat</div>
                            <div id="vd_flat" class="text-sm font-medium text-slate-700 mt-0.5"></div>
                        </div>
                        <div class="bg-slate-50 rounded-xl p-3">
                            <div class="text-[10px] font-semibold text-slate-400 uppercase tracking-wide">Purpose</div>
                            <div id="vd_purpose" class="text-sm font-medium text-slate-700 mt-0.5"></div>
                        </div>
                        <div class="bg-slate-50 rounded-xl p-3">
                            <div class="text-[10px] font-semibold text-slate-400 uppercase tracking-wide">Vehicle</div>
                            <div id="vd_vehicle" class="text-sm font-medium text-slate-700 mt-0.5"></div>
                        </div>
                        <div class="bg-slate-50 rounded-xl p-3">
                            <div class="text-[10px] font-semibold text-slate-400 uppercase tracking-wide">Check-In</div>
                            <div id="vd_checkin" class="text-sm font-medium text-slate-700 mt-0.5"></div>
                        </div>
                        <div class="bg-slate-50 rounded-xl p-3">
                            <div class="text-[10px] font-semibold text-slate-400 uppercase tracking-wide">Check-Out</div>
                            <div id="vd_checkout" class="text-sm font-medium text-slate-700 mt-0.5"></div>
                        </div>
                    </div>
                    <div id="vd_actions" class="flex flex-wrap gap-2"></div>
                </div>

                <div class="w-48 flex-shrink-0 flex flex-col items-center gap-4">
                    <div class="w-full">
                        <div class="text-[10px] font-semibold text-slate-400 uppercase tracking-wide text-center mb-2">Photo</div>
                        <div id="vd_photo_wrap" class="w-full aspect-square rounded-2xl bg-slate-100 flex items-center justify-center overflow-hidden border border-slate-200">
                            <img id="vd_photo" class="w-full h-full object-cover hidden" alt="Visitor photo">
                            <div id="vd_no_photo" class="text-center">
                                <i class="fa-solid fa-user text-3xl text-slate-300"></i>
                                <div class="text-[10px] text-slate-400 mt-1">No photo</div>
                            </div>
                        </div>
                    </div>
                    <div id="vd_qr_section" class="w-full hidden">
                        <div class="text-[10px] font-semibold text-slate-400 uppercase tracking-wide text-center mb-2">QR Code</div>
                        <div class="w-full bg-white rounded-2xl border border-slate-200 p-3 flex flex-col items-center">
                            <div id="vd_qr_canvas" class="w-full aspect-square flex items-center justify-center"></div>
                            <div id="vd_pin_display" class="mt-2 text-center">
                                <div class="text-[10px] text-slate-400 uppercase tracking-wide">PIN</div>
                                <div id="vd_pin" class="text-lg font-mono font-bold text-slate-800 tracking-widest"></div>
                            </div>
                        </div>
                    </div>
                </div>
            </div>
        </div>
    </div>
</div>

<script src="https://cdn.jsdelivr.net/npm/qrcodejs@1.0.0/qrcode.min.js"></script>
<script>
var currentPanel = null;

function setMainDim(dim) {
    var el = document.getElementById('main_content_area');
    el.style.display = dim ? 'none' : '';
}

function showPanel(name) {
    ['expected', 'inside', 'blacklist'].forEach(function(p) {
        document.getElementById('panel_' + p).classList.add('hidden');
    });
    if (currentPanel === name) {
        currentPanel = null;
        setMainDim(false);
        return;
    }
    document.getElementById('panel_' + name).classList.remove('hidden');
    document.getElementById('panel_' + name).scrollIntoView({ behavior: 'smooth', block: 'start' });
    currentPanel = name;
    setMainDim(true);
}

function hidePanel(name) {
    document.getElementById('panel_' + name).classList.add('hidden');
    if (currentPanel === name) {
        currentPanel = null;
        setMainDim(false);
    }
}

(function() {
    var active = '<?php echo addslashes($active_panel); ?>';
    if (active && ['expected', 'inside', 'blacklist'].indexOf(active) !== -1) {
        currentPanel = active;
        setMainDim(true);
    }
})();

function openVisitorDetail(v) {
    document.getElementById('vd_avatar').textContent = (v.name || '?')[0].toUpperCase();
    document.getElementById('vd_name').textContent = v.name || '-';
    document.getElementById('vd_phone').textContent = v.phone || '-';
    document.getElementById('vd_flat').textContent = (v.tower_name || '') + ' - ' + (v.flat_number || '');
    document.getElementById('vd_purpose').textContent = v.purpose || '-';
    document.getElementById('vd_vehicle').textContent = v.vehicle_number || 'None';
    document.getElementById('vd_checkin').textContent = v.checked_in_at || '-';
    document.getElementById('vd_checkout').textContent = v.checked_out_at || '-';
    document.getElementById('vd_type').textContent = (v.visitor_type || 'guest').charAt(0).toUpperCase() + (v.visitor_type || 'guest').slice(1);

    var sc = {
        expected:    'bg-blue-50 text-blue-700',
        approved:    'bg-emerald-50 text-emerald-700',
        checked_in:  'bg-cyan-50 text-cyan-700',
        checked_out: 'bg-emerald-50 text-emerald-700',
        rejected:    'bg-red-50 text-red-700'
    };
    var el = document.getElementById('vd_status');
    el.className = 'inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-semibold ' + (sc[v.status] || 'bg-slate-100 text-slate-500');
    el.textContent = (v.status || '').replace('_', ' ').replace(/^\w/, function(c) { return c.toUpperCase(); });

    var photoImg = document.getElementById('vd_photo');
    var noPhoto  = document.getElementById('vd_no_photo');
    if (v.photo) {
        photoImg.src = '../uploads/visitors/' + v.photo;
        photoImg.classList.remove('hidden');
        noPhoto.classList.add('hidden');
    } else {
        photoImg.classList.add('hidden');
        noPhoto.classList.remove('hidden');
    }

    var qrSection = document.getElementById('vd_qr_section');
    var qrCanvas  = document.getElementById('vd_qr_canvas');
    while (qrCanvas.firstChild) qrCanvas.removeChild(qrCanvas.firstChild);

    if (v.qr_code && v.status !== 'rejected') {
        qrSection.classList.remove('hidden');
        try {
            new QRCode(qrCanvas, {
                text: v.qr_code,
                width: 140,
                height: 140,
                colorDark: '#1e293b',
                colorLight: '#ffffff',
                correctLevel: QRCode.CorrectLevel.M
            });
        } catch(e) {
            qrCanvas.textContent = v.qr_code;
        }
        document.getElementById('vd_pin').textContent = v.pin_code || '-';
    } else {
        qrSection.classList.add('hidden');
    }

    var actions = document.getElementById('vd_actions');
    while (actions.firstChild) actions.removeChild(actions.firstChild);

    function addBtn(label, icon, color, actionName) {
        var form = document.createElement('form');
        form.method = 'POST';
        form.style.display = 'inline';
        var i1 = document.createElement('input');
        i1.type = 'hidden'; i1.name = 'action'; i1.value = actionName;
        form.appendChild(i1);
        var i2 = document.createElement('input');
        i2.type = 'hidden'; i2.name = 'visitor_id'; i2.value = v.id;
        form.appendChild(i2);
        var btn = document.createElement('button');
        btn.type = 'submit';
        btn.className = 'px-4 py-2 rounded-xl text-sm font-semibold ' + color;
        var iconEl = document.createElement('i');
        iconEl.className = 'fa-solid ' + icon + ' mr-1.5';
        btn.appendChild(iconEl);
        btn.appendChild(document.createTextNode(label));
        form.appendChild(btn);
        actions.appendChild(form);
    }

    if (v.status === 'expected') {
        addBtn('Approve', 'fa-check',               'bg-emerald-500 text-white hover:bg-emerald-600', 'approve_visitor');
        addBtn('Reject',  'fa-xmark',               'bg-red-500 text-white hover:bg-red-600',         'reject_visitor');
    }
    if (v.status === 'approved') {
        addBtn('Check In',  'fa-right-to-bracket',  'bg-cyan-500 text-white hover:bg-cyan-600',       'checkin_visitor');
        addBtn('Reject',    'fa-xmark',             'bg-red-500 text-white hover:bg-red-600',         'reject_visitor');
    }
    if (v.status === 'checked_in') {
        addBtn('Check Out', 'fa-right-from-bracket','bg-indigo-500 text-white hover:bg-indigo-600',   'checkout_visitor');
    }

    document.getElementById('visitorDetailModal').classList.remove('hidden');
}

function openEditBlacklist(bl) {
    document.getElementById('ebl_id').value = bl.id || '';
    document.getElementById('ebl_name').value = bl.name || '';
    document.getElementById('ebl_phone').value = bl.phone || '';
    document.getElementById('ebl_reason').value = bl.reason || '';
    document.getElementById('editBlacklistModal').classList.remove('hidden');
}

function showAdding(form) {
    var btn = form.querySelector('button[type="submit"]');
    if (btn.disabled) return false;
    btn.disabled = true;
    btn.innerHTML = '<i class="fas fa-spinner fa-spin mr-1"></i> Adding...';
    form.querySelectorAll('input:not([type="hidden"]), textarea').forEach(function(el) {
        el.readOnly = true;
    });
    return true;
}

function showEditing(form) {
    var btn = form.querySelector('button[type="submit"]');
    if (btn.disabled) return false;
    btn.disabled = true;
    btn.innerHTML = '<i class="fas fa-spinner fa-spin mr-1"></i> Saving...';
    form.querySelectorAll('input:not([type="hidden"]), textarea').forEach(function(el) {
        el.readOnly = true;
    });
    return true;
}
</script>

<?php require_once 'includes/footer.php'; ?>