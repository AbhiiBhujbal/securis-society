<?php
require_once 'includes/auth_check.php';
require_once __DIR__ . '/../include/dbconfig.php';
require_once __DIR__ . '/../include/helpers.php';

// ─── Gather all stats ──────────────────────────────
$today = date('Y-m-d');
$this_month = date('m');
$this_year = date('Y');

// Residents
$stmt = $conn->prepare("SELECT COUNT(*) as cnt FROM tbl_resident WHERE society_id = ? AND status = 'approved'");
$stmt->bind_param('i', $society_id); $stmt->execute(); $total_residents = $stmt->get_result()->fetch_assoc()['cnt']; $stmt->close();

$stmt = $conn->prepare("SELECT COUNT(*) as cnt FROM tbl_resident WHERE society_id = ? AND status = 'pending'");
$stmt->bind_param('i', $society_id); $stmt->execute(); $pending_approvals = $stmt->get_result()->fetch_assoc()['cnt']; $stmt->close();

// Flats
$stmt = $conn->prepare("SELECT COUNT(*) as cnt FROM tbl_flat f JOIN tbl_tower t ON f.tower_id = t.id WHERE t.society_id = ?");
$stmt->bind_param('i', $society_id); $stmt->execute(); $total_flats = $stmt->get_result()->fetch_assoc()['cnt']; $stmt->close();

$stmt = $conn->prepare("SELECT COUNT(*) as cnt FROM tbl_flat f JOIN tbl_tower t ON f.tower_id = t.id WHERE t.society_id = ? AND f.status = 'occupied'");
$stmt->bind_param('i', $society_id); $stmt->execute(); $occupied_flats = $stmt->get_result()->fetch_assoc()['cnt']; $stmt->close();

// Bills
$stmt = $conn->prepare("SELECT COUNT(*) as cnt FROM tbl_maintenance_bill WHERE society_id = ? AND status IN ('pending','overdue')");
$stmt->bind_param('i', $society_id); $stmt->execute(); $bills_pending = $stmt->get_result()->fetch_assoc()['cnt']; $stmt->close();

$stmt = $conn->prepare("SELECT COALESCE(SUM(total_amount),0) as total FROM tbl_maintenance_bill WHERE society_id = ? AND status = 'paid'");
$stmt->bind_param('i', $society_id); $stmt->execute(); $total_collected = $stmt->get_result()->fetch_assoc()['total']; $stmt->close();

$stmt = $conn->prepare("SELECT COALESCE(SUM(total_amount),0) as total FROM tbl_maintenance_bill WHERE society_id = ? AND status IN ('pending','overdue')");
$stmt->bind_param('i', $society_id); $stmt->execute(); $total_pending_amount = $stmt->get_result()->fetch_assoc()['total']; $stmt->close();

$stmt = $conn->prepare("SELECT COALESCE(SUM(total_amount),0) as total FROM tbl_maintenance_bill WHERE society_id = ? AND month = ? AND year = ? AND status = 'paid'");
$stmt->bind_param('iii', $society_id, $this_month, $this_year); $stmt->execute(); $this_month_collected = $stmt->get_result()->fetch_assoc()['total']; $stmt->close();

// Complaints
$stmt = $conn->prepare("SELECT COUNT(*) as cnt FROM tbl_complaint WHERE society_id = ? AND status IN ('open','in_progress','reopened')");
$stmt->bind_param('i', $society_id); $stmt->execute(); $open_complaints = $stmt->get_result()->fetch_assoc()['cnt']; $stmt->close();

// Visitors
$stmt = $conn->prepare("SELECT COUNT(*) as cnt FROM tbl_visitor WHERE society_id = ? AND DATE(created_at) = ?");
$stmt->bind_param('is', $society_id, $today); $stmt->execute(); $visitors_today = $stmt->get_result()->fetch_assoc()['cnt']; $stmt->close();

$stmt = $conn->prepare("SELECT COUNT(*) as cnt FROM tbl_visitor WHERE society_id = ? AND status = 'expected'");
$stmt->bind_param('i', $society_id); $stmt->execute(); $expected_visitors = $stmt->get_result()->fetch_assoc()['cnt']; $stmt->close();

// Smart Locks
$stmt = $conn->prepare("SELECT COUNT(*) as cnt FROM tbl_access_point WHERE society_id = ? AND tuya_device_id IS NOT NULL");
$stmt->bind_param('i', $society_id); $stmt->execute(); $smart_locks = $stmt->get_result()->fetch_assoc()['cnt']; $stmt->close();

// Access logs today
$stmt = $conn->prepare("SELECT COUNT(*) as cnt FROM tbl_access_log al JOIN tbl_access_point ap ON al.access_point_id = ap.id WHERE ap.society_id = ? AND ap.is_common = 1 AND DATE(al.timestamp) = ?");
$stmt->bind_param('is', $society_id, $today); $stmt->execute(); $access_today = $stmt->get_result()->fetch_assoc()['cnt']; $stmt->close();

// Towers
$stmt = $conn->prepare("SELECT COUNT(*) as cnt FROM tbl_tower WHERE society_id = ?");
$stmt->bind_param('i', $society_id); $stmt->execute(); $total_towers = $stmt->get_result()->fetch_assoc()['cnt']; $stmt->close();

// Recent Residents
$stmt = $conn->prepare("SELECT r.id, u.name, u.phone, r.status, r.created_at, f.flat_number, tw.name as tower_name FROM tbl_resident r JOIN tbl_user u ON r.user_id = u.id JOIN tbl_flat f ON r.flat_id = f.id JOIN tbl_tower tw ON f.tower_id = tw.id WHERE r.society_id = ? ORDER BY r.created_at DESC LIMIT 5");
$stmt->bind_param('i', $society_id); $stmt->execute(); $recent_residents = $stmt->get_result()->fetch_all(MYSQLI_ASSOC); $stmt->close();

// Recent Complaints
$stmt = $conn->prepare("SELECT c.id, c.title, c.priority, c.status, c.created_at, u.name as raised_by_name FROM tbl_complaint c JOIN tbl_user u ON c.raised_by = u.id WHERE c.society_id = ? ORDER BY c.created_at DESC LIMIT 5");
$stmt->bind_param('i', $society_id); $stmt->execute(); $recent_complaints = $stmt->get_result()->fetch_all(MYSQLI_ASSOC); $stmt->close();

// Recent Visitors
$stmt = $conn->prepare("SELECT v.name, v.visitor_type, v.status, v.created_at, f.flat_number, tw.name as tower_name FROM tbl_visitor v LEFT JOIN tbl_flat f ON v.flat_id = f.id LEFT JOIN tbl_tower tw ON f.tower_id = tw.id WHERE v.society_id = ? ORDER BY v.created_at DESC LIMIT 5");
$stmt->bind_param('i', $society_id); $stmt->execute(); $recent_visitors = $stmt->get_result()->fetch_all(MYSQLI_ASSOC); $stmt->close();

// Recent Access Logs
$stmt = $conn->prepare("SELECT al.access_type, al.status, al.timestamp, u.name as user_name, ap.name as ap_name FROM tbl_access_log al JOIN tbl_access_point ap ON al.access_point_id = ap.id LEFT JOIN tbl_user u ON al.user_id = u.id WHERE ap.society_id = ? AND ap.is_common = 1 ORDER BY al.timestamp DESC LIMIT 5");
$stmt->bind_param('i', $society_id); $stmt->execute(); $recent_access = $stmt->get_result()->fetch_all(MYSQLI_ASSOC); $stmt->close();

// Occupancy rate
$occupancy_rate = $total_flats > 0 ? round(($occupied_flats / $total_flats) * 100) : 0;

require_once 'includes/header.php';
require_once 'includes/sidebar.php';
?>

<!-- Page Header -->
<div class="flex items-center justify-between mb-6">
    <div>
        <h1 class="text-xl font-bold text-slate-800">Dashboard</h1>
        <p class="text-sm text-slate-500 mt-0.5">Welcome back, <?php echo htmlspecialchars($admin_name); ?> · <?php echo date('l, d M Y'); ?></p>
    </div>
</div>

<!-- Revenue Hero Row -->
<div class="grid grid-cols-1 lg:grid-cols-3 gap-4 mb-6">
    <!-- Total Collection -->
    <div class="relative rounded-2xl bg-gradient-to-br from-brand-500 to-brand-700 p-6 text-white shadow-lg overflow-hidden">
        <div class="absolute -right-8 -top-8 w-40 h-40 rounded-full bg-white/10 pointer-events-none"></div>
        <div class="absolute right-12 bottom-4 w-24 h-24 rounded-full bg-white/5 pointer-events-none"></div>
        <div class="relative">
            <div class="text-xs font-medium text-white/60 uppercase tracking-wide">Total Collection</div>
            <div class="text-3xl font-extrabold tracking-tight mt-1">₹<?php echo number_format($total_collected); ?></div>
            <div class="text-xs text-white/50 mt-2"><?php echo date('F Y'); ?> · ₹<?php echo number_format($this_month_collected); ?> this month</div>
        </div>
    </div>

    <!-- Pending Amount -->
    <div class="relative rounded-2xl bg-gradient-to-br from-amber-500 to-orange-600 p-6 text-white shadow-lg overflow-hidden">
        <div class="absolute -right-6 -top-6 w-32 h-32 rounded-full bg-white/10 pointer-events-none"></div>
        <div class="relative">
            <div class="text-xs font-medium text-white/60 uppercase tracking-wide">Pending Dues</div>
            <div class="text-3xl font-extrabold tracking-tight mt-1">₹<?php echo number_format($total_pending_amount); ?></div>
            <div class="text-xs text-white/50 mt-2"><?php echo $bills_pending; ?> unpaid bills</div>
        </div>
    </div>

    <!-- Occupancy -->
    <div class="bg-white rounded-2xl border border-slate-100 p-6 overflow-hidden">
        <div class="text-xs font-medium text-slate-400 uppercase tracking-wide">Occupancy Rate</div>
        <div class="text-3xl font-extrabold text-slate-800 mt-1"><?php echo $occupancy_rate; ?>%</div>
        <div class="w-full bg-slate-100 rounded-full h-2 mt-3">
            <div class="bg-brand-500 h-2 rounded-full transition-all" style="width: <?php echo $occupancy_rate; ?>%"></div>
        </div>
        <div class="text-xs text-slate-400 mt-2"><?php echo $occupied_flats; ?> of <?php echo $total_flats; ?> flats · <?php echo $total_towers; ?> towers</div>
    </div>
</div>

<!-- Stats Grid -->
<div class="grid grid-cols-2 md:grid-cols-4 gap-4 mb-6">
    <?php
    $stats = [
        ['Residents', $total_residents, 'fa-users', 'text-brand-600', 'bg-brand-50', 'border-brand-200'],
        ['Pending Approvals', $pending_approvals, 'fa-user-clock', 'text-amber-600', 'bg-amber-50', 'border-amber-200'],
        ['Visitors Today', $visitors_today, 'fa-id-card', 'text-cyan-600', 'bg-cyan-50', 'border-cyan-200'],
        ['Open Complaints', $open_complaints, 'fa-triangle-exclamation', 'text-red-600', 'bg-red-50', 'border-red-200'],
        ['Smart Locks', $smart_locks, 'fa-lock', 'text-emerald-600', 'bg-emerald-50', 'border-emerald-200'],
        ['Access Today', $access_today, 'fa-door-open', 'text-violet-600', 'bg-violet-50', 'border-violet-200'],
        ['Expected Visitors', $expected_visitors, 'fa-clock', 'text-blue-600', 'bg-blue-50', 'border-blue-200'],
        ['Bills Pending', $bills_pending, 'fa-file-invoice', 'text-orange-600', 'bg-orange-50', 'border-orange-200'],
    ];
    foreach ($stats as $s): ?>
    <div class="bg-white rounded-xl border <?php echo $s[5]; ?> p-4 hover:shadow-card transition-all">
        <div class="flex items-center justify-between">
            <div>
                <div class="text-[10px] font-semibold text-slate-400 uppercase tracking-wide"><?php echo $s[0]; ?></div>
                <div class="text-2xl font-extrabold text-slate-800 mt-1"><?php echo $s[1]; ?></div>
            </div>
            <div class="w-9 h-9 rounded-xl <?php echo $s[4]; ?> flex items-center justify-center">
                <i class="fa-solid <?php echo $s[2]; ?> text-sm <?php echo $s[3]; ?>"></i>
            </div>
        </div>
    </div>
    <?php endforeach; ?>
</div>

<!-- Quick Actions -->
<div class="grid grid-cols-2 md:grid-cols-4 lg:grid-cols-6 gap-3 mb-6">
    <?php
    $actions = [
        ['residents', 'Add Resident', 'fa-user-plus', 'bg-brand-50 text-brand-600 hover:bg-brand-100'],
        ['billing', 'Generate Bills', 'fa-receipt', 'bg-amber-50 text-amber-600 hover:bg-amber-100'],
        ['notices', 'Post Notice', 'fa-bullhorn', 'bg-cyan-50 text-cyan-600 hover:bg-cyan-100'],
        ['visitors', 'View Visitors', 'fa-id-card', 'bg-emerald-50 text-emerald-600 hover:bg-emerald-100'],
        ['complaints', 'Complaints', 'fa-triangle-exclamation', 'bg-red-50 text-red-600 hover:bg-red-100'],
        ['settings', 'Settings', 'fa-gear', 'bg-slate-100 text-slate-600 hover:bg-slate-200'],
    ];
    foreach ($actions as $a): ?>
    <a href="<?php echo $a[0]; ?>" class="flex flex-col items-center gap-2 p-4 rounded-xl <?php echo $a[3]; ?> transition-all no-underline text-center">
        <i class="fa-solid <?php echo $a[2]; ?> text-lg"></i>
        <span class="text-xs font-semibold"><?php echo $a[1]; ?></span>
    </a>
    <?php endforeach; ?>
</div>

<!-- 4-column content grid -->
<div class="grid grid-cols-1 lg:grid-cols-2 gap-4 mb-6">

    <!-- Recent Residents -->
    <div class="bg-white rounded-xl border border-slate-100 overflow-hidden">
        <div class="flex items-center justify-between px-5 py-3.5 border-b border-slate-100">
            <h3 class="text-sm font-bold text-slate-700"><i class="fa-solid fa-user-plus mr-2 text-brand-400"></i>Recent Residents</h3>
            <a href="residents" class="text-xs font-semibold text-brand-500 hover:text-brand-700 no-underline">View All →</a>
        </div>
        <?php if (empty($recent_residents)): ?>
            <div class="text-center text-slate-400 py-8 text-sm">No residents</div>
        <?php else: ?>
        <div class="divide-y divide-slate-50">
            <?php foreach ($recent_residents as $r): ?>
            <a href="resident_detail?id=<?php echo $r['id']; ?>" class="flex items-center gap-3 px-5 py-3 hover:bg-slate-50 transition-colors no-underline">
                <div class="w-8 h-8 rounded-full bg-brand-50 flex items-center justify-center flex-shrink-0">
                    <span class="text-brand-600 text-xs font-bold"><?php echo strtoupper(substr($r['name'],0,1)); ?></span>
                </div>
                <div class="flex-1 min-w-0">
                    <div class="text-sm font-medium text-slate-700 truncate"><?php echo htmlspecialchars($r['name']); ?></div>
                    <div class="text-[11px] text-slate-400"><?php echo htmlspecialchars($r['tower_name'].'-'.$r['flat_number']); ?></div>
                </div>
                <?php
                $rsc = ['approved'=>'bg-emerald-50 text-emerald-700','pending'=>'bg-amber-50 text-amber-700','rejected'=>'bg-red-50 text-red-700'];
                ?>
                <span class="inline-flex items-center px-2 py-0.5 rounded-full text-[10px] font-semibold <?php echo $rsc[$r['status']] ?? 'bg-slate-100 text-slate-500'; ?>"><?php echo ucfirst($r['status']); ?></span>
            </a>
            <?php endforeach; ?>
        </div>
        <?php endif; ?>
    </div>

    <!-- Recent Complaints -->
    <div class="bg-white rounded-xl border border-slate-100 overflow-hidden">
        <div class="flex items-center justify-between px-5 py-3.5 border-b border-slate-100">
            <h3 class="text-sm font-bold text-slate-700"><i class="fa-solid fa-triangle-exclamation mr-2 text-amber-400"></i>Recent Complaints</h3>
            <a href="complaints" class="text-xs font-semibold text-brand-500 hover:text-brand-700 no-underline">View All →</a>
        </div>
        <?php if (empty($recent_complaints)): ?>
            <div class="text-center text-slate-400 py-8 text-sm">No complaints</div>
        <?php else: ?>
        <div class="divide-y divide-slate-50">
            <?php foreach ($recent_complaints as $c): ?>
            <div class="flex items-center gap-3 px-5 py-3 hover:bg-slate-50 transition-colors">
                <?php $pc = ['low'=>'bg-emerald-500','medium'=>'bg-amber-500','high'=>'bg-red-500','urgent'=>'bg-red-700']; ?>
                <div class="w-2 h-2 rounded-full <?php echo $pc[$c['priority']] ?? 'bg-slate-300'; ?> flex-shrink-0"></div>
                <div class="flex-1 min-w-0">
                    <div class="text-sm font-medium text-slate-700 truncate"><?php echo htmlspecialchars($c['title']); ?></div>
                    <div class="text-[11px] text-slate-400">by <?php echo htmlspecialchars($c['raised_by_name']); ?> · <?php echo formatDate($c['created_at']); ?></div>
                </div>
                <?php $csc = ['open'=>'bg-blue-50 text-blue-700','in_progress'=>'bg-cyan-50 text-cyan-700','resolved'=>'bg-emerald-50 text-emerald-700','closed'=>'bg-slate-100 text-slate-500']; ?>
                <span class="inline-flex items-center px-2 py-0.5 rounded-full text-[10px] font-semibold <?php echo $csc[$c['status']] ?? 'bg-slate-100 text-slate-500'; ?>"><?php echo ucfirst(str_replace('_',' ',$c['status'])); ?></span>
            </div>
            <?php endforeach; ?>
        </div>
        <?php endif; ?>
    </div>

    <!-- Recent Visitors -->
    <div class="bg-white rounded-xl border border-slate-100 overflow-hidden">
        <div class="flex items-center justify-between px-5 py-3.5 border-b border-slate-100">
            <h3 class="text-sm font-bold text-slate-700"><i class="fa-solid fa-id-card mr-2 text-cyan-400"></i>Recent Visitors</h3>
            <a href="visitors" class="text-xs font-semibold text-brand-500 hover:text-brand-700 no-underline">View All →</a>
        </div>
        <?php if (empty($recent_visitors)): ?>
            <div class="text-center text-slate-400 py-8 text-sm">No visitors</div>
        <?php else: ?>
        <div class="divide-y divide-slate-50">
            <?php foreach ($recent_visitors as $v): ?>
            <div class="flex items-center gap-3 px-5 py-3 hover:bg-slate-50 transition-colors">
                <div class="w-8 h-8 rounded-full bg-cyan-50 flex items-center justify-center flex-shrink-0">
                    <i class="fa-solid fa-user text-cyan-500 text-[10px]"></i>
                </div>
                <div class="flex-1 min-w-0">
                    <div class="text-sm font-medium text-slate-700 truncate"><?php echo htmlspecialchars($v['name']); ?></div>
                    <div class="text-[11px] text-slate-400"><?php echo ucfirst($v['visitor_type'] ?? 'guest'); ?> · <?php echo htmlspecialchars(($v['tower_name'] ?? '') . '-' . ($v['flat_number'] ?? '')); ?></div>
                </div>
                <?php $vsc = ['expected'=>'bg-blue-50 text-blue-700','approved'=>'bg-emerald-50 text-emerald-700','checked_in'=>'bg-cyan-50 text-cyan-700','checked_out'=>'bg-slate-100 text-slate-500','rejected'=>'bg-red-50 text-red-700']; ?>
                <span class="inline-flex items-center px-2 py-0.5 rounded-full text-[10px] font-semibold <?php echo $vsc[$v['status']] ?? 'bg-slate-100 text-slate-500'; ?>"><?php echo ucfirst(str_replace('_',' ',$v['status'])); ?></span>
            </div>
            <?php endforeach; ?>
        </div>
        <?php endif; ?>
    </div>

    <!-- Recent Access Logs -->
    <div class="bg-white rounded-xl border border-slate-100 overflow-hidden">
        <div class="flex items-center justify-between px-5 py-3.5 border-b border-slate-100">
            <h3 class="text-sm font-bold text-slate-700"><i class="fa-solid fa-door-open mr-2 text-violet-400"></i>Access Activity</h3>
            <a href="access_points" class="text-xs font-semibold text-brand-500 hover:text-brand-700 no-underline">View All →</a>
        </div>
        <?php if (empty($recent_access)): ?>
            <div class="text-center text-slate-400 py-8 text-sm">No activity today</div>
        <?php else: ?>
        <div class="divide-y divide-slate-50">
            <?php foreach ($recent_access as $a): ?>
            <div class="flex items-center gap-3 px-5 py-3 hover:bg-slate-50 transition-colors">
                <div class="w-8 h-8 rounded-full <?php echo $a['status'] === 'granted' ? 'bg-emerald-50' : 'bg-red-50'; ?> flex items-center justify-center flex-shrink-0">
                    <i class="fa-solid <?php echo $a['status'] === 'granted' ? 'fa-check text-emerald-500' : 'fa-xmark text-red-500'; ?> text-[10px]"></i>
                </div>
                <div class="flex-1 min-w-0">
                    <div class="text-sm font-medium text-slate-700 truncate"><?php echo htmlspecialchars($a['user_name'] ?? 'Unknown'); ?></div>
                    <div class="text-[11px] text-slate-400"><?php echo htmlspecialchars($a['ap_name']); ?> · <?php echo $a['access_type']; ?></div>
                </div>
                <div class="text-[11px] text-slate-400"><?php echo date('H:i', strtotime($a['timestamp'])); ?></div>
            </div>
            <?php endforeach; ?>
        </div>
        <?php endif; ?>
    </div>
</div>

<?php require_once 'includes/footer.php'; ?>
