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
        $name = trim($_POST['bl_name'] ?? '');
        $phone = trim($_POST['bl_phone'] ?? '');
        $reason = trim($_POST['bl_reason'] ?? '');
        if ($name !== '' || $phone !== '') {
            $stmt = $conn->prepare(
                "INSERT INTO tbl_visitor_blacklist (society_id, phone, name, reason, blacklisted_by)
                 VALUES (?, ?, ?, ?, ?)"
            );
            $stmt->bind_param('isssi', $society_id, $phone, $name, $reason, $admin_id);
            $stmt->execute();
            $stmt->close();
            $_SESSION['flash_success'] = 'Added to blacklist.';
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

    header('Location: visitors?' . http_build_query($_GET));
    exit;
}

$date_from = $_GET['date_from'] ?? date('Y-m-d');
$date_to = $_GET['date_to'] ?? date('Y-m-d');
$page = max(1, intval($_GET['page'] ?? 1));
$per_page = 20;
$offset = ($page - 1) * $per_page;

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

// Blacklist
$stmt = $conn->prepare(
    "SELECT bl.*, a.name as blacklisted_by_name FROM tbl_visitor_blacklist bl
     LEFT JOIN tbl_admin a ON bl.blacklisted_by = a.id
     WHERE bl.society_id = ? ORDER BY bl.created_at DESC"
);
$stmt->bind_param('i', $society_id);
$stmt->execute();
$blacklist = $stmt->get_result()->fetch_all(MYSQLI_ASSOC);
$stmt->close();

// Stats for visitors page
$today = date('Y-m-d');
$stmt = $conn->prepare("SELECT COUNT(*) as cnt FROM tbl_visitor WHERE society_id = ? AND DATE(created_at) = ?");
$stmt->bind_param('is', $society_id, $today); $stmt->execute(); $stat_today = $stmt->get_result()->fetch_assoc()['cnt']; $stmt->close();

$stmt = $conn->prepare("SELECT COUNT(*) as cnt FROM tbl_visitor WHERE society_id = ? AND status = 'expected'");
$stmt->bind_param('i', $society_id); $stmt->execute(); $stat_expected = $stmt->get_result()->fetch_assoc()['cnt']; $stmt->close();

$stmt = $conn->prepare("SELECT COUNT(*) as cnt FROM tbl_visitor WHERE society_id = ? AND status = 'checked_in'");
$stmt->bind_param('i', $society_id); $stmt->execute(); $stat_inside = $stmt->get_result()->fetch_assoc()['cnt']; $stmt->close();

$stmt = $conn->prepare("SELECT COUNT(*) as cnt FROM tbl_visitor_blacklist WHERE society_id = ?");
$stmt->bind_param('i', $society_id); $stmt->execute(); $stat_blacklisted = $stmt->get_result()->fetch_assoc()['cnt']; $stmt->close();

require_once 'includes/header.php';
require_once 'includes/sidebar.php';
?>

<div class="flex items-center justify-between mb-6">
    <div>
        <h1 class="text-xl font-bold text-slate-800">Visitors & Access</h1>
        <p class="text-sm text-slate-500 mt-0.5">Visitor logs and blacklist management</p>
    </div>
</div>

<!-- Stats -->
<div class="grid grid-cols-2 md:grid-cols-4 gap-4 mb-6">
    <div class="bg-white rounded-xl border border-slate-100 p-4">
        <div class="flex items-center justify-between">
            <div>
                <div class="text-[10px] font-semibold text-slate-400 uppercase tracking-wide">Today</div>
                <div class="text-2xl font-extrabold text-slate-800 mt-1"><?php echo $stat_today; ?></div>
            </div>
            <div class="w-9 h-9 rounded-xl bg-blue-50 flex items-center justify-center">
                <i class="fa-solid fa-calendar-day text-sm text-blue-600"></i>
            </div>
        </div>
    </div>
    <div class="bg-white rounded-xl border border-slate-100 p-4">
        <div class="flex items-center justify-between">
            <div>
                <div class="text-[10px] font-semibold text-slate-400 uppercase tracking-wide">Expected</div>
                <div class="text-2xl font-extrabold text-slate-800 mt-1"><?php echo $stat_expected; ?></div>
            </div>
            <div class="w-9 h-9 rounded-xl bg-cyan-50 flex items-center justify-center">
                <i class="fa-solid fa-clock text-sm text-cyan-600"></i>
            </div>
        </div>
    </div>
    <div class="bg-white rounded-xl border border-slate-100 p-4">
        <div class="flex items-center justify-between">
            <div>
                <div class="text-[10px] font-semibold text-slate-400 uppercase tracking-wide">Currently Inside</div>
                <div class="text-2xl font-extrabold text-slate-800 mt-1"><?php echo $stat_inside; ?></div>
            </div>
            <div class="w-9 h-9 rounded-xl bg-emerald-50 flex items-center justify-center">
                <i class="fa-solid fa-right-to-bracket text-sm text-emerald-600"></i>
            </div>
        </div>
    </div>
    <div class="bg-white rounded-xl border border-slate-100 p-4">
        <div class="flex items-center justify-between">
            <div>
                <div class="text-[10px] font-semibold text-slate-400 uppercase tracking-wide">Blacklisted</div>
                <div class="text-2xl font-extrabold text-slate-800 mt-1"><?php echo $stat_blacklisted; ?></div>
            </div>
            <div class="w-9 h-9 rounded-xl bg-red-50 flex items-center justify-center">
                <i class="fa-solid fa-ban text-sm text-red-600"></i>
            </div>
        </div>
    </div>
</div>

<div class="grid grid-cols-1 lg:grid-cols-3 gap-4">
    <div class="lg:col-span-2">
        <div class="bg-white rounded-xl border border-slate-100 overflow-hidden">
            <div class="flex items-center justify-between px-5 py-3.5 border-b border-slate-100">
                <h3 class="text-sm font-semibold text-slate-800">Visitor Log</h3>
                <form method="GET" class="flex items-center gap-2">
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
                            <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Check-Out</th>
                        </tr>
                    </thead>
                    <tbody>
                        <?php if (empty($visitors)): ?>
                            <tr><td colspan="7" class="text-center text-slate-400 py-8 text-sm">No visitors for selected date range</td></tr>
                        <?php else: ?>
                            <?php foreach ($visitors as $v):
                                $vs_colors = ['expected' => 'bg-blue-50 text-blue-700', 'checked_in' => 'bg-cyan-50 text-cyan-700', 'checked_out' => 'bg-emerald-50 text-emerald-700', 'approved' => 'bg-emerald-50 text-emerald-700', 'rejected' => 'bg-red-50 text-red-700', 'expired' => 'bg-slate-100 text-slate-500'];
                                $vsc = $vs_colors[$v['status']] ?? 'bg-slate-100 text-slate-500';
                            ?>
                                <tr class="border-b border-slate-50 hover:bg-slate-50/50 cursor-pointer" onclick="openVisitorDetail(<?php echo htmlspecialchars(json_encode($v)); ?>)">
                                    <td class="px-5 py-2.5 text-sm text-slate-700 font-medium"><?php echo htmlspecialchars($v['name']); ?></td>
                                    <td class="px-5 py-2.5 text-sm text-slate-500"><?php echo htmlspecialchars($v['phone'] ?? '-'); ?></td>
                                    <td class="px-5 py-2.5 text-sm"><span class="inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-semibold bg-slate-100 text-slate-500"><?php echo ucfirst($v['visitor_type']); ?></span></td>
                                    <td class="px-5 py-2.5 text-sm text-slate-600"><?php echo htmlspecialchars($v['tower_name'] . ' - ' . $v['flat_number']); ?></td>
                                    <td class="px-5 py-2.5 text-sm">
                                        <span class="inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-semibold <?php echo $vsc; ?>"><?php echo ucfirst(str_replace('_', ' ', $v['status'])); ?></span>
                                    </td>
                                    <td class="px-5 py-2.5 text-sm text-slate-500"><?php echo $v['checked_in_at'] ? formatDate($v['checked_in_at'], 'H:i') : '-'; ?></td>
                                    <td class="px-5 py-2.5 text-sm text-slate-500"><?php echo $v['checked_out_at'] ? formatDate($v['checked_out_at'], 'H:i') : '-'; ?></td>
                                </tr>
                            <?php endforeach; ?>
                        <?php endif; ?>
                    </tbody>
                </table>
            </div>
            <?php if ($total_pages > 1): ?>
                <div class="px-5 py-3 border-t border-slate-100 flex justify-center gap-1">
                    <a href="?date_from=<?php echo $date_from; ?>&date_to=<?php echo $date_to; ?>&page=<?php echo $page - 1; ?>" class="px-2.5 py-1 rounded-lg text-xs font-semibold no-underline <?php echo $page <= 1 ? 'text-slate-300 pointer-events-none' : 'text-slate-500 hover:bg-slate-100'; ?>">Prev</a>
                    <?php for ($p = max(1, $page - 2); $p <= min($total_pages, $page + 2); $p++): ?>
                        <a href="?date_from=<?php echo $date_from; ?>&date_to=<?php echo $date_to; ?>&page=<?php echo $p; ?>" class="px-2.5 py-1 rounded-lg text-xs font-semibold no-underline <?php echo $p === $page ? 'bg-indigo-500 text-white' : 'text-slate-500 hover:bg-slate-100'; ?>"><?php echo $p; ?></a>
                    <?php endfor; ?>
                    <a href="?date_from=<?php echo $date_from; ?>&date_to=<?php echo $date_to; ?>&page=<?php echo $page + 1; ?>" class="px-2.5 py-1 rounded-lg text-xs font-semibold no-underline <?php echo $page >= $total_pages ? 'text-slate-300 pointer-events-none' : 'text-slate-500 hover:bg-slate-100'; ?>">Next</a>
                </div>
            <?php endif; ?>
        </div>
    </div>
    <div>
        <div class="bg-white rounded-xl border border-slate-100 overflow-hidden">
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
                            <?php foreach ($blacklist as $bl): ?>
                                <tr class="border-b border-slate-50 hover:bg-slate-50/50">
                                    <td class="px-5 py-2.5 text-sm text-slate-700">
                                        <?php echo htmlspecialchars($bl['name'] ?? '-'); ?>
                                        <?php if ($bl['reason']): ?>
                                            <br><span class="text-xs text-slate-400"><?php echo htmlspecialchars($bl['reason']); ?></span>
                                        <?php endif; ?>
                                    </td>
                                    <td class="px-5 py-2.5 text-sm text-slate-500"><?php echo htmlspecialchars($bl['phone'] ?? '-'); ?></td>
                                    <td class="px-5 py-2.5 text-sm">
                                        <form method="POST">
                                            <input type="hidden" name="action" value="remove_blacklist">
                                            <input type="hidden" name="bl_id" value="<?php echo $bl['id']; ?>">
                                            <button type="submit" class="px-2 py-1 rounded-lg border border-red-200 text-red-500 text-xs hover:bg-red-50"
                                                    onclick="return confirm('Remove from blacklist?')">
                                                <i class="fas fa-times"></i>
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

<!-- Add Blacklist Modal -->
<div class="fixed inset-0 z-[9999] flex items-center justify-center hidden" id="addBlacklistModal">
    <div class="absolute inset-0 bg-slate-900/50 backdrop-blur-sm" onclick="this.parentElement.classList.add('hidden')"></div>
    <div class="relative bg-white rounded-2xl shadow-2xl w-full max-w-md mx-4">
            <form method="POST">
                <input type="hidden" name="action" value="add_blacklist">
                <div class="modal-header border-b border-slate-100 px-5 py-3.5">
                    <h5 class="text-sm font-semibold text-slate-800">Add to Blacklist</h5>
                    <button type="button" onclick="this.closest('[id]').classList.add('hidden')" class="text-slate-400 hover:text-slate-600"><i class="fa-solid fa-xmark"></i></button>
                </div>
                <div class="modal-body p-5 space-y-4">
                    <div>
                        <label class="block text-xs font-semibold text-slate-600 mb-1">Name</label>
                        <input type="text" name="bl_name" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 focus:ring-2 focus:ring-indigo-500/10">
                    </div>
                    <div>
                        <label class="block text-xs font-semibold text-slate-600 mb-1">Phone</label>
                        <input type="text" name="bl_phone" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 focus:ring-2 focus:ring-indigo-500/10">
                    </div>
                    <div>
                        <label class="block text-xs font-semibold text-slate-600 mb-1">Reason</label>
                        <textarea name="bl_reason" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 focus:ring-2 focus:ring-indigo-500/10" rows="3"></textarea>
                    </div>
                </div>
                <div class="modal-footer border-t border-slate-100 px-5 py-3">
                    <button type="button" class="px-4 py-2 rounded-xl border border-slate-200 text-slate-600 text-sm font-semibold hover:bg-slate-50" onclick="this.closest('[id]').classList.add('hidden')">Cancel</button>
                    <button type="submit" class="px-4 py-2 rounded-xl bg-red-500 text-white text-sm font-semibold hover:bg-red-600">Add to Blacklist</button>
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
                <!-- Left: Details -->
                <div class="flex-1">
                    <div class="flex items-center gap-4 mb-5">
                        <div class="w-14 h-14 rounded-2xl bg-brand-50 flex items-center justify-center flex-shrink-0">
                            <span id="vd_avatar" class="text-brand-600 text-xl font-bold"></span>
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

                <!-- Right: Photo + QR -->
                <div class="w-48 flex-shrink-0 flex flex-col items-center gap-4">
                    <!-- Visitor Photo -->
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

                    <!-- QR Code -->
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

    var sc = {expected:'bg-blue-50 text-blue-700', approved:'bg-emerald-50 text-emerald-700', checked_in:'bg-cyan-50 text-cyan-700', checked_out:'bg-emerald-50 text-emerald-700', rejected:'bg-red-50 text-red-700'};
    var el = document.getElementById('vd_status');
    el.className = 'inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-semibold ' + (sc[v.status] || 'bg-slate-100 text-slate-500');
    el.textContent = (v.status || '').replace('_', ' ').replace(/^\w/, function(c) { return c.toUpperCase(); });

    // Photo
    var photoImg = document.getElementById('vd_photo');
    var noPhoto = document.getElementById('vd_no_photo');
    if (v.photo) {
        photoImg.src = '../uploads/visitors/' + v.photo;
        photoImg.classList.remove('hidden');
        noPhoto.classList.add('hidden');
    } else {
        photoImg.classList.add('hidden');
        noPhoto.classList.remove('hidden');
    }

    // QR Code
    var qrSection = document.getElementById('vd_qr_section');
    var qrCanvas = document.getElementById('vd_qr_canvas');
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

        var input1 = document.createElement('input');
        input1.type = 'hidden'; input1.name = 'action'; input1.value = actionName;
        form.appendChild(input1);

        var input2 = document.createElement('input');
        input2.type = 'hidden'; input2.name = 'visitor_id'; input2.value = v.id;
        form.appendChild(input2);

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
        addBtn('Approve', 'fa-check', 'bg-emerald-500 text-white hover:bg-emerald-600', 'approve_visitor');
        addBtn('Reject', 'fa-xmark', 'bg-red-500 text-white hover:bg-red-600', 'reject_visitor');
    }
    if (v.status === 'approved') {
        addBtn('Check In', 'fa-right-to-bracket', 'bg-cyan-500 text-white hover:bg-cyan-600', 'checkin_visitor');
        addBtn('Reject', 'fa-xmark', 'bg-red-500 text-white hover:bg-red-600', 'reject_visitor');
    }
    if (v.status === 'checked_in') {
        addBtn('Check Out', 'fa-right-from-bracket', 'bg-indigo-500 text-white hover:bg-indigo-600', 'checkout_visitor');
    }

    document.getElementById('visitorDetailModal').classList.remove('hidden');
}
</script>

<?php require_once 'includes/footer.php'; ?>
