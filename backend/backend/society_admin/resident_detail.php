<?php
require_once 'includes/auth_check.php';
require_once __DIR__ . '/../include/dbconfig.php';
require_once __DIR__ . '/../include/helpers.php';
require_once __DIR__ . '/../include/security.php';

$resident_id = intval($_GET['id'] ?? 0);
if ($resident_id <= 0) { $_SESSION['flash_error'] = 'Invalid resident ID.'; header('Location: residents'); exit; }

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $action = $_POST['action'] ?? '';
    if ($action === 'update') {
        $name = trim($_POST['name'] ?? '');
        $email = trim($_POST['email'] ?? '');
        $resident_type = $_POST['resident_type'] ?? 'owner';
        $status = $_POST['status'] ?? 'approved';
        if ($name !== '') {
            $stmt = $conn->prepare("UPDATE tbl_user u JOIN tbl_resident r ON r.user_id = u.id SET u.name = ?, u.email = ? WHERE r.id = ? AND r.society_id = ?");
            $stmt->bind_param('ssii', $name, $email, $resident_id, $society_id); $stmt->execute(); $stmt->close();
            $stmt = $conn->prepare("UPDATE tbl_resident SET resident_type = ?, status = ?, updated_at = NOW() WHERE id = ? AND society_id = ?");
            $stmt->bind_param('ssii', $resident_type, $status, $resident_id, $society_id); $stmt->execute(); $stmt->close();
            $_SESSION['flash_success'] = 'Resident updated.';
        }
    }
    header('Location: resident_detail?id=' . $resident_id); exit;
}

$stmt = $conn->prepare("SELECT r.*, u.name, u.phone, u.email, f.id AS flat_id, f.flat_number, tw.name AS tower_name FROM tbl_resident r JOIN tbl_user u ON r.user_id = u.id JOIN tbl_flat f ON r.flat_id = f.id JOIN tbl_tower tw ON f.tower_id = tw.id WHERE r.id = ? AND r.society_id = ?");
$stmt->bind_param('ii', $resident_id, $society_id); $stmt->execute(); $r = $stmt->get_result()->fetch_assoc(); $stmt->close();
if (!$r) { $_SESSION['flash_error'] = 'Not found.'; header('Location: residents'); exit; }

$stmt = $conn->prepare("SELECT ap.*, u.name AS bound_by_name FROM tbl_access_point ap LEFT JOIN tbl_user u ON ap.bound_by = u.id WHERE ap.flat_id = ? AND ap.tuya_device_id IS NOT NULL ORDER BY ap.bound_at DESC");
$stmt->bind_param('i', $r['flat_id']); $stmt->execute(); $locks = $stmt->get_result()->fetch_all(MYSQLI_ASSOC); $stmt->close();

$stmt = $conn->prepare("SELECT al.access_type, al.status, al.timestamp, al.direction, u.name AS user_name, v.name AS visitor_name, ap.name AS access_point_name FROM tbl_access_log al JOIN tbl_access_point ap ON al.access_point_id = ap.id LEFT JOIN tbl_user u ON al.user_id = u.id LEFT JOIN tbl_visitor v ON al.visitor_id = v.id WHERE ap.flat_id = ? ORDER BY al.timestamp DESC LIMIT 50");
$stmt->bind_param('i', $r['flat_id']); $stmt->execute(); $logs = $stmt->get_result()->fetch_all(MYSQLI_ASSOC); $stmt->close();

$stmt = $conn->prepare("SELECT id, name, phone, visitor_type, status, created_at FROM tbl_visitor WHERE flat_id = ? AND society_id = ? ORDER BY created_at DESC LIMIT 20");
$stmt->bind_param('ii', $r['flat_id'], $society_id); $stmt->execute(); $visitors = $stmt->get_result()->fetch_all(MYSQLI_ASSOC); $stmt->close();

$stmt = $conn->prepare("SELECT id, month, year, total_amount, status, due_date, paid_at FROM tbl_maintenance_bill WHERE flat_id = ? AND society_id = ? ORDER BY year DESC, month DESC LIMIT 12");
$stmt->bind_param('ii', $r['flat_id'], $society_id); $stmt->execute(); $bills = $stmt->get_result()->fetch_all(MYSQLI_ASSOC); $stmt->close();

$total_paid = 0; $total_pending = 0;
foreach ($bills as $b) { if ($b['status'] === 'paid') $total_paid += $b['total_amount']; else $total_pending += $b['total_amount']; }

require_once 'includes/header.php';
require_once 'includes/sidebar.php';

$initials = strtoupper(substr($r['name'], 0, 1));
$sc = ['approved'=>'bg-emerald-500 text-white','pending'=>'bg-amber-500 text-white','rejected'=>'bg-red-500 text-white'];
$tc = ['owner'=>'bg-indigo-100 text-indigo-700','tenant'=>'bg-cyan-100 text-cyan-700','family'=>'bg-purple-100 text-purple-700'];
$activeTab = $_GET['tab'] ?? 'locks';
?>

<!-- Back -->
<a href="residents" class="inline-flex items-center gap-1.5 text-sm text-slate-400 hover:text-slate-600 no-underline mb-4">
    <i class="fa-solid fa-arrow-left text-xs"></i>Back to Residents
</a>

<!-- Profile Hero -->
<div class="relative rounded-2xl bg-gradient-to-br from-slate-800 to-slate-900 p-6 text-white mb-6 overflow-hidden">
    <div class="absolute -right-10 -top-10 w-44 h-44 rounded-full bg-white/5"></div>
    <div class="absolute right-16 bottom-4 w-28 h-28 rounded-full bg-white/[0.03]"></div>
    <div class="relative flex items-center gap-5">
        <div class="w-16 h-16 rounded-full bg-white/15 border-2 border-white/20 flex items-center justify-center text-2xl font-bold flex-shrink-0"><?php echo $initials; ?></div>
        <div class="flex-1 min-w-0">
            <h2 class="text-lg font-bold"><?php echo htmlspecialchars($r['name']); ?></h2>
            <div class="flex items-center gap-3 text-white/60 text-xs mt-1">
                <span><i class="fa-solid fa-phone mr-1"></i><?php echo htmlspecialchars($r['phone']); ?></span>
                <?php if ($r['email']): ?><span><i class="fa-solid fa-envelope mr-1"></i><?php echo htmlspecialchars($r['email']); ?></span><?php endif; ?>
            </div>
            <div class="flex gap-2 mt-2.5">
                <span class="px-2.5 py-1 rounded-lg text-[11px] font-bold <?php echo $sc[$r['status']] ?? 'bg-slate-500 text-white'; ?>"><?php echo ucfirst($r['status']); ?></span>
                <span class="px-2.5 py-1 rounded-lg text-[11px] font-bold <?php echo $tc[$r['resident_type']] ?? 'bg-slate-100 text-slate-600'; ?>"><?php echo ucfirst($r['resident_type']); ?></span>
                <span class="px-2.5 py-1 rounded-lg text-[11px] font-medium bg-white/15 text-white/80"><i class="fa-solid fa-building text-[9px] mr-1"></i><?php echo htmlspecialchars($r['tower_name'] . ' - ' . $r['flat_number']); ?></span>
            </div>
        </div>
        <button onclick="document.getElementById('editModal').classList.remove('hidden')" class="px-4 py-2 rounded-xl bg-white/10 hover:bg-white/20 text-sm font-semibold transition-all flex-shrink-0">
            <i class="fa-solid fa-pen-to-square mr-1.5"></i>Edit
        </button>
    </div>
</div>

<!-- Stats -->
<div class="grid grid-cols-2 lg:grid-cols-4 gap-4 mb-6">
    <?php
    $stats = [
        ['Smart Locks', count($locks), 'fa-lock', 'text-emerald-600', 'bg-emerald-50', 'border-emerald-200'],
        ['Visitors', count($visitors), 'fa-users', 'text-blue-600', 'bg-blue-50', 'border-blue-200'],
        ['Paid', '₹'.number_format($total_paid), 'fa-circle-check', 'text-emerald-600', 'bg-emerald-50', 'border-emerald-200'],
        ['Pending', '₹'.number_format($total_pending), 'fa-clock', 'text-red-600', 'bg-red-50', 'border-red-200'],
    ];
    foreach ($stats as $s): ?>
    <div class="bg-white rounded-xl border <?php echo $s[5]; ?> p-4 text-center hover:shadow-card transition-shadow">
        <div class="w-9 h-9 rounded-lg <?php echo $s[4]; ?> flex items-center justify-center mx-auto mb-2">
            <i class="fa-solid <?php echo $s[2]; ?> text-sm <?php echo $s[3]; ?>"></i>
        </div>
        <div class="text-xl font-extrabold text-slate-800"><?php echo $s[1]; ?></div>
        <div class="text-[10px] font-semibold text-slate-400 uppercase tracking-wide mt-0.5"><?php echo $s[0]; ?></div>
    </div>
    <?php endforeach; ?>
</div>

<!-- Tabs -->
<div class="flex gap-1 mb-4">
    <?php
    $tabItems = [
        ['locks', 'Locks', count($locks), 'fa-lock'],
        ['history', 'Access Log', count($logs), 'fa-history'],
        ['visitors', 'Visitors', count($visitors), 'fa-users'],
        ['bills', 'Bills', count($bills), 'fa-receipt'],
    ];
    foreach ($tabItems as $t):
        $isActive = $activeTab === $t[0];
    ?>
    <a href="?id=<?php echo $resident_id; ?>&tab=<?php echo $t[0]; ?>" class="px-4 py-2 rounded-lg text-xs font-semibold transition-all no-underline <?php echo $isActive ? 'bg-brand-500 text-white' : 'text-slate-500 hover:bg-slate-100'; ?>">
        <i class="fa-solid <?php echo $t[3]; ?> mr-1"></i><?php echo $t[1]; ?> (<?php echo $t[2]; ?>)
    </a>
    <?php endforeach; ?>
</div>

<!-- Tab Content -->
<div class="bg-white rounded-xl border border-slate-100 overflow-hidden">
<?php if ($activeTab === 'locks'): ?>
    <?php if (empty($locks)): ?>
        <div class="text-center py-12 text-slate-400"><i class="fa-solid fa-lock-open text-3xl mb-3 block opacity-30"></i><p class="text-sm">No smart locks linked</p></div>
    <?php else: foreach ($locks as $lock): ?>
        <div class="flex items-center gap-4 px-5 py-4 border-b border-slate-50 hover:bg-slate-50/50 transition-colors">
            <div class="w-10 h-10 rounded-xl bg-emerald-50 flex items-center justify-center flex-shrink-0"><i class="fa-solid fa-lock text-emerald-500 text-sm"></i></div>
            <div class="flex-1 min-w-0">
                <div class="font-semibold text-sm text-slate-700"><?php echo htmlspecialchars($lock['name']); ?></div>
                <div class="text-xs text-slate-400 mt-0.5">Bound by <?php echo htmlspecialchars($lock['bound_by_name'] ?? '-'); ?> · <?php echo formatDate($lock['bound_at']); ?> · <span class="uppercase"><?php echo $lock['device_category'] ?? 'lock'; ?></span></div>
            </div>
            <span class="inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-semibold <?php echo $lock['status'] === 'active' ? 'bg-emerald-50 text-emerald-700' : 'bg-slate-100 text-slate-500'; ?>"><?php echo $lock['status']; ?></span>
        </div>
    <?php endforeach; endif; ?>

<?php elseif ($activeTab === 'history'): ?>
    <?php if (empty($logs)): ?>
        <div class="text-center py-12 text-slate-400"><i class="fa-solid fa-history text-3xl mb-3 block opacity-30"></i><p class="text-sm">No access logs</p></div>
    <?php else: ?>
    <div class="overflow-x-auto">
        <table class="w-full">
            <thead><tr class="border-b border-slate-50">
                <th class="text-left text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5">Who</th>
                <th class="text-left text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-3 py-2.5">Lock</th>
                <th class="text-left text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-3 py-2.5">Type</th>
                <th class="text-left text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-3 py-2.5">Status</th>
                <th class="text-left text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-3 py-2.5">Time</th>
            </tr></thead>
            <tbody>
            <?php foreach ($logs as $l): ?>
                <tr class="border-b border-slate-50 hover:bg-slate-50/50">
                    <td class="px-5 py-2.5 text-sm font-medium text-slate-700"><?php echo htmlspecialchars($l['user_name'] ?? $l['visitor_name'] ?? '-'); ?></td>
                    <td class="px-3 py-2.5 text-sm text-slate-500"><?php echo htmlspecialchars($l['access_point_name'] ?? '-'); ?></td>
                    <td class="px-3 py-2.5"><span class="inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-semibold bg-cyan-50 text-cyan-700"><?php echo $l['access_type'] ?? '-'; ?></span></td>
                    <td class="px-3 py-2.5"><span class="inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-semibold <?php echo ($l['status'] ?? '') === 'granted' ? 'bg-emerald-50 text-emerald-700' : 'bg-red-50 text-red-700'; ?>"><?php echo ucfirst($l['status'] ?? '-'); ?></span></td>
                    <td class="px-3 py-2.5 text-xs text-slate-400"><?php echo formatDate($l['timestamp'] ?? '', 'd M Y H:i'); ?></td>
                </tr>
            <?php endforeach; ?>
            </tbody>
        </table>
    </div>
    <?php endif; ?>

<?php elseif ($activeTab === 'visitors'): ?>
    <?php if (empty($visitors)): ?>
        <div class="text-center py-12 text-slate-400"><i class="fa-solid fa-users text-3xl mb-3 block opacity-30"></i><p class="text-sm">No visitors</p></div>
    <?php else: ?>
    <div class="overflow-x-auto">
        <table class="w-full">
            <thead><tr class="border-b border-slate-50">
                <th class="text-left text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5">Name</th>
                <th class="text-left text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-3 py-2.5">Phone</th>
                <th class="text-left text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-3 py-2.5">Type</th>
                <th class="text-left text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-3 py-2.5">Status</th>
                <th class="text-left text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-3 py-2.5">Date</th>
            </tr></thead>
            <tbody>
            <?php foreach ($visitors as $v):
                $vsc = ['approved'=>'bg-emerald-50 text-emerald-700','expected'=>'bg-blue-50 text-blue-700','checked_in'=>'bg-cyan-50 text-cyan-700','checked_out'=>'bg-slate-100 text-slate-500','rejected'=>'bg-red-50 text-red-700'];
            ?>
                <tr class="border-b border-slate-50 hover:bg-slate-50/50">
                    <td class="px-5 py-2.5 text-sm font-medium text-slate-700"><?php echo htmlspecialchars($v['name']); ?></td>
                    <td class="px-3 py-2.5 text-sm text-slate-500"><?php echo htmlspecialchars($v['phone'] ?? '-'); ?></td>
                    <td class="px-3 py-2.5"><span class="inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-semibold bg-slate-100 text-slate-600"><?php echo ucfirst($v['visitor_type'] ?? 'guest'); ?></span></td>
                    <td class="px-3 py-2.5"><span class="inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-semibold <?php echo $vsc[$v['status']] ?? 'bg-slate-100 text-slate-500'; ?>"><?php echo ucfirst(str_replace('_',' ',$v['status'])); ?></span></td>
                    <td class="px-3 py-2.5 text-xs text-slate-400"><?php echo formatDate($v['created_at']); ?></td>
                </tr>
            <?php endforeach; ?>
            </tbody>
        </table>
    </div>
    <?php endif; ?>

<?php elseif ($activeTab === 'bills'): ?>
    <?php if (empty($bills)): ?>
        <div class="text-center py-12 text-slate-400"><i class="fa-solid fa-receipt text-3xl mb-3 block opacity-30"></i><p class="text-sm">No bills</p></div>
    <?php else: ?>
    <div class="overflow-x-auto">
        <table class="w-full">
            <thead><tr class="border-b border-slate-50">
                <th class="text-left text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5">Month</th>
                <th class="text-left text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-3 py-2.5">Amount</th>
                <th class="text-left text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-3 py-2.5">Due</th>
                <th class="text-left text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-3 py-2.5">Status</th>
                <th class="text-left text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-3 py-2.5">Paid On</th>
            </tr></thead>
            <tbody>
            <?php foreach ($bills as $b):
                $bsc = ['paid'=>'bg-emerald-50 text-emerald-700','pending'=>'bg-amber-50 text-amber-700','overdue'=>'bg-red-50 text-red-700'];
            ?>
                <tr class="border-b border-slate-50 hover:bg-slate-50/50">
                    <td class="px-5 py-2.5 text-sm font-medium text-slate-700"><?php echo date('M Y', mktime(0,0,0,$b['month'],1,$b['year'])); ?></td>
                    <td class="px-3 py-2.5 text-sm font-bold text-slate-800">₹<?php echo number_format($b['total_amount'],2); ?></td>
                    <td class="px-3 py-2.5 text-xs text-slate-400"><?php echo $b['due_date'] ? formatDate($b['due_date']) : '-'; ?></td>
                    <td class="px-3 py-2.5"><span class="inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-semibold <?php echo $bsc[$b['status']] ?? 'bg-slate-100 text-slate-500'; ?>"><?php echo ucfirst($b['status']); ?></span></td>
                    <td class="px-3 py-2.5 text-xs text-slate-400"><?php echo $b['paid_at'] ? formatDate($b['paid_at']) : '-'; ?></td>
                </tr>
            <?php endforeach; ?>
            </tbody>
        </table>
    </div>
    <?php endif; ?>
<?php endif; ?>
</div>

<!-- Edit Modal -->
<div id="editModal" class="fixed inset-0 z-[9999] flex items-center justify-center hidden">
    <div class="absolute inset-0 bg-slate-900/50 backdrop-blur-sm" onclick="this.parentElement.classList.add('hidden')"></div>
    <div class="relative bg-white rounded-2xl shadow-2xl w-full max-w-md mx-4 overflow-hidden">
        <div class="bg-gradient-to-r from-slate-800 to-slate-900 px-6 py-4 text-white flex items-center justify-between">
            <h3 class="text-sm font-bold"><i class="fa-solid fa-pen-to-square mr-2"></i>Edit Resident</h3>
            <button onclick="this.closest('#editModal').classList.add('hidden')" class="text-white/50 hover:text-white"><i class="fa-solid fa-xmark"></i></button>
        </div>
        <form method="POST" class="p-6 space-y-4">
            <input type="hidden" name="action" value="update">
            <div>
                <label class="block text-xs font-semibold text-slate-500 mb-1">Name</label>
                <input type="text" name="name" value="<?php echo htmlspecialchars($r['name']); ?>" required class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-brand-400 focus:ring-2 focus:ring-brand-500/10">
            </div>
            <div>
                <label class="block text-xs font-semibold text-slate-500 mb-1">Email</label>
                <input type="email" name="email" value="<?php echo htmlspecialchars($r['email'] ?? ''); ?>" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-brand-400 focus:ring-2 focus:ring-brand-500/10">
            </div>
            <div class="grid grid-cols-2 gap-3">
                <div>
                    <label class="block text-xs font-semibold text-slate-500 mb-1">Type</label>
                    <select name="resident_type" class="w-full border border-slate-200 rounded-xl px-3 py-2.5 text-sm outline-none focus:border-brand-400">
                        <option value="owner" <?php echo $r['resident_type']==='owner'?'selected':''; ?>>Owner</option>
                        <option value="tenant" <?php echo $r['resident_type']==='tenant'?'selected':''; ?>>Tenant</option>
                        <option value="family" <?php echo $r['resident_type']==='family'?'selected':''; ?>>Family</option>
                    </select>
                </div>
                <div>
                    <label class="block text-xs font-semibold text-slate-500 mb-1">Status</label>
                    <select name="status" class="w-full border border-slate-200 rounded-xl px-3 py-2.5 text-sm outline-none focus:border-brand-400">
                        <option value="approved" <?php echo $r['status']==='approved'?'selected':''; ?>>Approved</option>
                        <option value="pending" <?php echo $r['status']==='pending'?'selected':''; ?>>Pending</option>
                        <option value="rejected" <?php echo $r['status']==='rejected'?'selected':''; ?>>Rejected</option>
                    </select>
                </div>
            </div>
            <div class="flex gap-2 pt-2">
                <button type="button" onclick="this.closest('#editModal').classList.add('hidden')" class="flex-1 py-2.5 rounded-xl border border-slate-200 text-sm font-semibold text-slate-600 hover:bg-slate-50">Cancel</button>
                <button type="submit" class="flex-1 py-2.5 rounded-xl bg-brand-500 text-white text-sm font-semibold hover:bg-brand-600"><i class="fa-solid fa-save mr-1.5"></i>Save</button>
            </div>
        </form>
    </div>
</div>

<?php require_once 'includes/footer.php'; ?>
