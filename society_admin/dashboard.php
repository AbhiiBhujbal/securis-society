<?php
require_once 'includes/auth_check.php';
require_once __DIR__ . '/../include/dbconfig.php';
require_once __DIR__ . '/../include/helpers.php';

$society_id = $_SESSION['society_id'] ?? 0;
$admin_name = $_SESSION['admin_name'] ?? 'Admin';

// ─── 1. POST HANDLER ─────────────────────────────────────────
// Resident photo upload folder
define('RESIDENT_UPLOAD_DIR', __DIR__ . '/uploads/residents/');
define('RESIDENT_UPLOAD_URL', 'uploads/residents/');

if (!is_dir(RESIDENT_UPLOAD_DIR)) {
    mkdir(RESIDENT_UPLOAD_DIR, 0775, true);
}

// ─── 1. POST HANDLER ─────────────────────────────────────────
if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    header('Content-Type: application/json');

    $name  = trim($_POST['name'] ?? '');
    $phone = preg_replace('/\D/', '', trim($_POST['phone'] ?? ''));
    $email = trim($_POST['email'] ?? '');

    $avatar = null;

    if (!empty($_FILES['avatar']['name'])) {
        $ext = strtolower(pathinfo($_FILES['avatar']['name'], PATHINFO_EXTENSION));
        $allowed = ['jpg', 'jpeg', 'png', 'webp'];

        if (!in_array($ext, $allowed)) {
            echo json_encode(['success' => false, 'message' => 'Photo must be JPG, PNG or WEBP.']);
            exit;
        }

        $fileName = uniqid('resident_', true) . '.' . $ext;

        if (move_uploaded_file($_FILES['avatar']['tmp_name'], RESIDENT_UPLOAD_DIR . $fileName)) {
            $avatar = RESIDENT_UPLOAD_URL . $fileName;
        }
    }

    // Ignore India country code 91 if entered
    if (strlen($phone) == 12 && substr($phone, 0, 2) == '91') {
        $phone = substr($phone, 2);
    }
    $tower_name    = trim($_POST['tower_name'] ?? '');
$flat_number   = trim($_POST['flat_number'] ?? '');
$resident_type = in_array($_POST['resident_type'] ?? '', ['owner', 'tenant']) ? $_POST['resident_type'] : 'owner';

    if (!$name || !$phone || !$tower_name || !$flat_number) {
        echo json_encode(['success' => false, 'message' => 'All fields are required.']);
        exit;
    }

    if (strlen($phone) != 10) {
        echo json_encode(['success' => false, 'message' => 'Phone number must be exactly 10 digits.']);
        exit;
    }

    // Validate email if provided
    if ($email !== '' && !filter_var($email, FILTER_VALIDATE_EMAIL)) {
        echo json_encode(['success' => false, 'message' => 'Invalid email address.']);
        exit;
    }

    $conn->begin_transaction();
    try {
        // Tower Check only - do not create new tower
        $stmt = $conn->prepare("
            SELECT id 
            FROM tbl_tower 
            WHERE society_id = ? 
            AND LOWER(TRIM(name)) = LOWER(TRIM(?))
        ");
        $stmt->bind_param('is', $society_id, $tower_name);
        $stmt->execute();
        $tower = $stmt->get_result()->fetch_assoc();
        $stmt->close();

        if (!$tower) {
            throw new Exception('Tower does not exist. Please add tower first.');
        }
        $tower_id = $tower['id'];

        // Flat Check only - do not create new flat
        $stmt = $conn->prepare("
            SELECT id 
            FROM tbl_flat 
            WHERE tower_id = ? 
            AND LOWER(TRIM(flat_number)) = LOWER(TRIM(?))
        ");
        $stmt->bind_param('is', $tower_id, $flat_number);
        $stmt->execute();
        $flat = $stmt->get_result()->fetch_assoc();
        $stmt->close();

        if (!$flat) {
            throw new Exception('Flat does not exist. Please add flat first.');
        }
        $flat_id = $flat['id'];

        // User Check/Insert
        $stmt = $conn->prepare("SELECT id, name FROM tbl_user WHERE phone = ?");
        $stmt->bind_param('s', $phone);
        $stmt->execute();
        $user = $stmt->get_result()->fetch_assoc();
        $stmt->close();

        if ($user) {
            $user_id  = $user['id'];
            $emailVal = $email !== '' ? $email : null;

            // Update user name and email to keep data fresh
           if ($avatar) {
    $stmtUpd = $conn->prepare("UPDATE tbl_user SET name = ?, email = ?, avatar = ?, updated_at = NOW() WHERE id = ?");
    $stmtUpd->bind_param('sssi', $name, $emailVal, $avatar, $user_id);
} else {
    $stmtUpd = $conn->prepare("UPDATE tbl_user SET name = ?, email = ?, updated_at = NOW() WHERE id = ?");
    $stmtUpd->bind_param('ssi', $name, $emailVal, $user_id);
}
            $stmtUpd->execute();
            $stmtUpd->close();
        } else {
            // Create new user
            $emailVal = $email !== '' ? $email : null;
           $stmt = $conn->prepare("INSERT INTO tbl_user (phone, name, email, avatar, status, preferred_language, device_type, created_at, updated_at) VALUES (?, ?, ?, ?, 'active', 'en', 'android', NOW(), NOW())");
$stmt->bind_param('ssss', $phone, $name, $emailVal, $avatar);
            $stmt->execute();
            $user_id = $stmt->insert_id;
            $stmt->close();
        }

        // Mark flat as occupied
        $upd = $conn->prepare("UPDATE tbl_flat SET status = 'occupied' WHERE id = ?");
        $upd->bind_param('i', $flat_id);
        $upd->execute();
        $upd->close();

        // Resident Insert
        $admin_id = $_SESSION['admin_id'] ?? 1;

        // Check flat occupancy rules:
        // - Max 1 owner per flat
        // - Max 1 tenant per flat
        // - Max 2 residents total per flat (1 owner + 1 tenant)
        $stmt = $conn->prepare("
            SELECT 
                COUNT(*) as total_count,
                SUM(CASE WHEN resident_type = 'owner' THEN 1 ELSE 0 END) as owner_count,
                SUM(CASE WHEN resident_type = 'tenant' THEN 1 ELSE 0 END) as tenant_count
            FROM tbl_resident
            WHERE society_id = ? AND flat_id = ? AND status = 'approved'
        ");
        $stmt->bind_param('ii', $society_id, $flat_id);
        $stmt->execute();
        $flatOccupancy = $stmt->get_result()->fetch_assoc();
        $stmt->close();

        $ownerCount  = (int)($flatOccupancy['owner_count']  ?? 0);
        $tenantCount = (int)($flatOccupancy['tenant_count'] ?? 0);
        $totalCount  = (int)($flatOccupancy['total_count']  ?? 0);

        if ($resident_type === 'owner' && $ownerCount >= 1) {
            throw new Exception('This flat already has an owner. You can only add a tenant for this flat.');
        }

        if ($resident_type === 'tenant' && $tenantCount >= 1) {
            throw new Exception('This flat already has a tenant. Maximum 1 tenant allowed per flat.');
        }

        if ($totalCount >= 2) {
            throw new Exception('This flat already has an owner and a tenant. No more residents can be added.');
        }

        // Insert New Resident — always store name & phone in tbl_resident too
        $is_primary = ($resident_type == 'owner') ? 1 : 0;

        $stmt = $conn->prepare("
            INSERT INTO tbl_resident
            (
                name,
                phone,
                user_id,
                society_id,
                flat_id,
                resident_type,
                is_primary,
                is_guard,
                status,
                approved_by,
                created_at,
                updated_at
            )
            VALUES
            (
                ?, ?, ?, ?, ?, ?,
                ?,
                0,
                'approved',
                ?,
                NOW(),
                NOW()
            )
        ");

        $stmt->bind_param(
            'ssiiisii',
            $name,
            $phone,
            $user_id,
            $society_id,
            $flat_id,
            $resident_type,
            $is_primary,
            $admin_id
        );

        $stmt->execute();
        $stmt->close();
        $conn->commit();
        echo json_encode(['success' => true]);
    } catch (Exception $e) {
        $conn->rollback();
        echo json_encode(['success' => false, 'message' => $e->getMessage()]);
    }
    exit;
}

// ─── 2. DATA GATHERING ───────────────────────────────────────
$today = date('Y-m-d');
$this_month = date('m');
$this_year = date('Y');

// Stats
$stmt = $conn->prepare("SELECT COUNT(*) as cnt FROM tbl_resident WHERE society_id = ? AND status = 'approved'");
$stmt->bind_param('i', $society_id); $stmt->execute(); $total_residents = $stmt->get_result()->fetch_assoc()['cnt']; $stmt->close();

$stmt = $conn->prepare("SELECT COUNT(*) as cnt FROM tbl_resident WHERE society_id = ? AND status = 'pending'");
$stmt->bind_param('i', $society_id); $stmt->execute(); $pending_approvals = $stmt->get_result()->fetch_assoc()['cnt']; $stmt->close();

$stmt = $conn->prepare("SELECT COUNT(*) as cnt FROM tbl_flat f JOIN tbl_tower t ON f.tower_id = t.id WHERE t.society_id = ?");
$stmt->bind_param('i', $society_id); $stmt->execute(); $total_flats = $stmt->get_result()->fetch_assoc()['cnt']; $stmt->close();

$stmt = $conn->prepare("SELECT COUNT(*) as cnt FROM tbl_flat f JOIN tbl_tower t ON f.tower_id = t.id WHERE t.society_id = ? AND f.status = 'occupied'");
$stmt->bind_param('i', $society_id); $stmt->execute(); $occupied_flats = $stmt->get_result()->fetch_assoc()['cnt']; $stmt->close();

$stmt = $conn->prepare("SELECT COUNT(*) as cnt FROM tbl_maintenance_bill WHERE society_id = ? AND status IN ('pending','overdue')");
$stmt->bind_param('i', $society_id); $stmt->execute(); $bills_pending = $stmt->get_result()->fetch_assoc()['cnt']; $stmt->close();

$stmt = $conn->prepare("SELECT COALESCE(SUM(total_amount),0) as total FROM tbl_maintenance_bill WHERE society_id = ? AND status = 'paid'");
$stmt->bind_param('i', $society_id); $stmt->execute(); $total_collected = $stmt->get_result()->fetch_assoc()['total']; $stmt->close();

$stmt = $conn->prepare("SELECT COALESCE(SUM(total_amount),0) as total FROM tbl_maintenance_bill WHERE society_id = ? AND status IN ('pending','overdue')");
$stmt->bind_param('i', $society_id); $stmt->execute(); $total_pending_amount = $stmt->get_result()->fetch_assoc()['total']; $stmt->close();

$stmt = $conn->prepare("SELECT COALESCE(SUM(total_amount),0) as total FROM tbl_maintenance_bill WHERE society_id = ? AND month = ? AND year = ? AND status = 'paid'");
$stmt->bind_param('iii', $society_id, $this_month, $this_year); $stmt->execute(); $this_month_collected = $stmt->get_result()->fetch_assoc()['total']; $stmt->close();

$stmt = $conn->prepare("SELECT COUNT(*) as cnt FROM tbl_complaint WHERE society_id = ? AND status IN ('open','in_progress','reopened')");
$stmt->bind_param('i', $society_id); $stmt->execute(); $open_complaints = $stmt->get_result()->fetch_assoc()['cnt']; $stmt->close();

$stmt = $conn->prepare("SELECT COUNT(*) as cnt FROM tbl_visitor WHERE society_id = ? AND DATE(created_at) = ?");
$stmt->bind_param('is', $society_id, $today); $stmt->execute(); $visitors_today = $stmt->get_result()->fetch_assoc()['cnt']; $stmt->close();

$stmt = $conn->prepare("SELECT COUNT(*) as cnt FROM tbl_visitor WHERE society_id = ? AND status = 'expected'");
$stmt->bind_param('i', $society_id); $stmt->execute(); $expected_visitors = $stmt->get_result()->fetch_assoc()['cnt']; $stmt->close();

$stmt = $conn->prepare("SELECT COUNT(*) as cnt FROM tbl_access_point WHERE society_id = ? AND tuya_device_id IS NOT NULL");
$stmt->bind_param('i', $society_id); $stmt->execute(); $smart_locks = $stmt->get_result()->fetch_assoc()['cnt']; $stmt->close();

$stmt = $conn->prepare("SELECT COUNT(*) as cnt FROM tbl_access_log al JOIN tbl_access_point ap ON al.access_point_id = ap.id WHERE ap.society_id = ? AND ap.is_common = 1 AND DATE(al.timestamp) = ?");
$stmt->bind_param('is', $society_id, $today); $stmt->execute(); $access_today = $stmt->get_result()->fetch_assoc()['cnt']; $stmt->close();

// Preview Lists (Modified: ORDER BY ASC to show OLDEST 3 entries)
$stmt = $conn->prepare("SELECT r.id, u.name, u.avatar, r.status, f.flat_number, tw.name as tower_name FROM tbl_resident r JOIN tbl_user u ON r.user_id = u.id JOIN tbl_flat f ON r.flat_id = f.id JOIN tbl_tower tw ON f.tower_id = tw.id WHERE r.society_id = ? ORDER BY r.created_at ASC LIMIT 3");
$stmt->bind_param('i', $society_id); $stmt->execute(); $recent_residents = $stmt->get_result()->fetch_all(MYSQLI_ASSOC); $stmt->close();

$stmt = $conn->prepare("SELECT c.id, c.title, c.priority, c.status, c.created_at, u.name as raised_by_name FROM tbl_complaint c JOIN tbl_user u ON c.raised_by = u.id WHERE c.society_id = ? ORDER BY c.created_at ASC LIMIT 3");
$stmt->bind_param('i', $society_id); $stmt->execute(); $recent_complaints = $stmt->get_result()->fetch_all(MYSQLI_ASSOC); $stmt->close();

$stmt = $conn->prepare("SELECT v.name, v.visitor_type, v.status, f.flat_number, tw.name as tower_name FROM tbl_visitor v LEFT JOIN tbl_flat f ON v.flat_id = f.id LEFT JOIN tbl_tower tw ON f.tower_id = tw.id WHERE v.society_id = ? ORDER BY v.created_at ASC LIMIT 3");
$stmt->bind_param('i', $society_id); $stmt->execute(); $recent_visitors = $stmt->get_result()->fetch_all(MYSQLI_ASSOC); $stmt->close();

$stmt = $conn->prepare("SELECT al.access_type, al.status, al.timestamp, u.name as user_name, ap.name as ap_name FROM tbl_access_log al JOIN tbl_access_point ap ON al.access_point_id = ap.id LEFT JOIN tbl_user u ON al.user_id = u.id WHERE ap.society_id = ? AND ap.is_common = 1 ORDER BY al.timestamp ASC LIMIT 3");
$stmt->bind_param('i', $society_id); $stmt->execute(); $recent_access = $stmt->get_result()->fetch_all(MYSQLI_ASSOC); $stmt->close();

$occupancy_rate = $total_flats > 0 ? round(($occupied_flats / $total_flats) * 100) : 0;

require_once 'includes/header.php';
require_once 'includes/sidebar.php';
?>

<div class="flex items-center justify-between mb-6">
    <div>
        <h1 class="text-xl font-bold text-slate-800">Dashboard</h1>
        <p class="text-sm text-slate-500 mt-0.5">Welcome back, <?php echo htmlspecialchars($admin_name); ?> · <?php echo date('l, d M Y'); ?></p>
    </div>
</div>

<div class="grid grid-cols-1 lg:grid-cols-3 gap-4 mb-6">
    <div class="relative rounded-2xl bg-gradient-to-br from-brand-500 to-brand-700 p-6 text-white shadow-lg overflow-hidden border border-white/10 hover:brightness-95 transition-all cursor-pointer">
        <div class="absolute -right-8 -top-8 w-40 h-40 rounded-full bg-white/10 pointer-events-none"></div>
        <div class="relative">
            <div class="text-xs font-medium text-white/60 uppercase tracking-wide">Total Collection</div>
            <div class="text-3xl font-extrabold tracking-tight mt-1">₹<?php echo number_format($total_collected); ?></div>
            <div class="text-xs text-white/50 mt-2"><?php echo date('F Y'); ?> · ₹<?php echo number_format($this_month_collected); ?> this month</div>
        </div>
    </div>

    <div class="relative rounded-2xl bg-gradient-to-br from-amber-500 to-orange-600 p-6 text-white shadow-lg overflow-hidden border border-white/10 hover:brightness-95 transition-all cursor-pointer">
        <div class="absolute -right-6 -top-6 w-32 h-32 rounded-full bg-white/10 pointer-events-none"></div>
        <div class="relative">
            <div class="text-xs font-medium text-white/60 uppercase tracking-wide">Pending Dues</div>
            <div class="text-3xl font-extrabold tracking-tight mt-1">₹<?php echo number_format($total_pending_amount); ?></div>
            <div class="text-xs text-white/50 mt-2"><?php echo $bills_pending; ?> unpaid bills</div>
        </div>
    </div>

    <a href="flats.php" class="relative rounded-2xl bg-gradient-to-br from-emerald-400 to-teal-600 p-6 text-white shadow-lg overflow-hidden border border-white/10 hover:brightness-90 transition-all cursor-pointer block no-underline">
        <div class="absolute -right-6 -bottom-6 w-32 h-32 rounded-full bg-white/10 pointer-events-none"></div>
        <div class="relative">
            <div class="flex items-center justify-between">
                <div class="text-xs font-medium text-white/80 uppercase tracking-wide">Occupancy Rate</div>
                <i class="fa-solid fa-arrow-right text-white/40 text-xs"></i>
            </div>
            <div class="text-3xl font-extrabold tracking-tight mt-1"><?php echo $occupancy_rate; ?>%</div>
            <div class="w-full bg-white/30 rounded-full h-2 mt-4">
                <div class="bg-white h-2 rounded-full transition-all" style="width: <?php echo $occupancy_rate; ?>%"></div>
            </div>
            <div class="text-xs text-white/70 mt-3"><?php echo $occupied_flats; ?> of <?php echo $total_flats; ?> flats</div>
        </div>
    </a>
</div>

<div class="grid grid-cols-2 md:grid-cols-4 gap-4 mb-6">
    <?php
    $stats = [
        ['Residents',         $total_residents,   'fa-users',                'text-indigo-600', 'bg-indigo-50',  'residents.php',               'border-indigo-200', 'hover:bg-indigo-50/60',  'hover:border-indigo-400', 'group-hover:bg-indigo-600 group-hover:text-white'],
        ['Pending Approvals',$pending_approvals, 'fa-user-clock',           'text-amber-600',  'bg-amber-50',   'residents.php?status=pending','border-amber-200',   'hover:bg-amber-50/60',    'hover:border-amber-400',  'group-hover:bg-amber-600 group-hover:text-white'],
        ['Visitors Today',    $visitors_today,    'fa-id-card',              'text-cyan-600',   'bg-cyan-50',    'visitors.php',                'border-cyan-200',   'hover:bg-cyan-50/60',     'hover:border-cyan-400',   'group-hover:bg-cyan-600 group-hover:text-white'],
        ['Open Complaints',   $open_complaints,   'fa-triangle-exclamation', 'text-rose-600',   'bg-rose-50',    'complaints.php',              'border-rose-200',   'hover:bg-rose-50/60',     'hover:border-rose-400',   'group-hover:bg-rose-600 group-hover:text-white'],
        ['Smart Locks',       $smart_locks,       'fa-lock',                  'text-emerald-600','bg-emerald-50', 'access_points.php',          'border-emerald-200','hover:bg-emerald-50/60', 'hover:border-emerald-400','group-hover:bg-emerald-600 group-hover:text-white'],
        ['Access Today',      $access_today,       'fa-door-open',            'text-violet-600', 'bg-violet-50',  'access_logs.php',             'border-violet-200', 'hover:bg-violet-50/60',  'hover:border-violet-400', 'group-hover:bg-violet-600 group-hover:text-white'],
        ['Expected Visitors',$expected_visitors, 'fa-clock',                'text-blue-600',   'bg-blue-50',    'visitors.php?status=expected','border-blue-200',   'hover:bg-blue-50/60',     'hover:border-blue-400',   'group-hover:bg-blue-600 group-hover:text-white'],
        ['Bills Pending',     $bills_pending,     'fa-file-invoice',         'text-orange-600', 'bg-orange-50',  'billing.php',                 'border-orange-200', 'hover:bg-orange-50/60',  'hover:border-orange-400', 'group-hover:bg-orange-600 group-hover:text-white'],
    ];

    foreach ($stats as $s): ?>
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

<div class="grid grid-cols-2 md:grid-cols-4 lg:grid-cols-6 gap-3 mb-6">
    <!-- <button onclick="document.getElementById('addResidentModal').classList.remove('hidden')"
        class="flex flex-col items-center gap-2 p-4 rounded-xl bg-brand-50 text-brand-600 hover:bg-brand-100 shadow-sm border border-slate-100 transition-all no-underline text-center cursor-pointer">
        <i class="fa-solid fa-user-plus text-lg"></i>
        <span class="text-xs font-semibold">Add Resident</span>
    </button> -->
    <?php
    $actions = [
        ['billing.php', 'Generate Bills', 'fa-receipt', 'bg-amber-50 text-amber-600 hover:bg-amber-100'],
        ['notices.php', 'Post Notice', 'fa-bullhorn', 'bg-cyan-50 text-cyan-600 hover:bg-cyan-100'],
        ['visitors.php', 'View Visitors', 'fa-id-card', 'bg-emerald-50 text-emerald-600 hover:bg-emerald-100'],
        ['complaints.php', 'Complaints', 'fa-triangle-exclamation', 'bg-red-50 text-red-600 hover:bg-red-100'],
        ['settings.php', 'Settings', 'fa-gear', 'bg-slate-100 text-slate-600 hover:bg-slate-200'],
    ];
    foreach ($actions as $a): ?>
    <a href="<?php echo $a[0]; ?>" class="flex flex-col items-center gap-2 p-4 rounded-xl <?php echo $a[3]; ?> shadow-sm border border-slate-100 transition-all no-underline text-center">
        <i class="fa-solid <?php echo $a[2]; ?> text-lg"></i>
        <span class="text-xs font-semibold"><?php echo $a[1]; ?></span>
    </a>
    <?php endforeach; ?>
</div>

<div class="grid grid-cols-1 lg:grid-cols-2 gap-4 mb-6">

    <div class="bg-white rounded-xl border border-slate-200 overflow-hidden shadow-md">
        <div class="flex items-center justify-between px-5 py-3.5 border-b border-slate-100 bg-slate-50/50">
            <h3 class="text-sm font-bold text-slate-700"><i class="fa-solid fa-user-plus mr-2 text-brand-400"></i>Recent Residents</h3>
            <a href="residents.php" class="text-xs font-bold text-brand-600 hover:underline no-underline">View All →</a>
        </div>
        <div class="divide-y divide-slate-50">
            <?php if (empty($recent_residents)): ?>
                <div class="p-8 text-center text-slate-400 text-sm italic">No residents found.</div>
            <?php else: ?>
                <?php foreach ($recent_residents as $r): ?>
                <div class="flex items-center gap-3 px-5 py-3 hover:bg-slate-50 transition-colors">
                   <?php if (!empty($r['avatar'])): ?>
    <img src="<?php echo htmlspecialchars($r['avatar']); ?>"
         class="w-8 h-8 rounded-full object-cover">
<?php else: ?>
    <div class="w-8 h-8 rounded-full bg-brand-50 flex items-center justify-center text-brand-600 font-bold text-xs">
        <?php echo strtoupper(substr($r['name'], 0, 1)); ?>
    </div>
<?php endif; ?>
                    <div class="flex-1">
                        <div class="text-sm font-semibold text-slate-700"><?php echo htmlspecialchars($r['name']); ?></div>
                        <div class="text-[11px] text-slate-400"><?php echo htmlspecialchars($r['tower_name'].'-'.$r['flat_number']); ?></div>
                    </div>
                    <span class="px-2 py-0.5 rounded-full text-[10px] font-bold bg-emerald-50 text-emerald-600">
                        <?php echo ucfirst($r['status']); ?>
                    </span>
                </div>
                <?php endforeach; ?>
            <?php endif; ?>
        </div>
    </div>

    <div class="bg-white rounded-xl border border-slate-200 overflow-hidden shadow-md">
        <div class="flex items-center justify-between px-5 py-3.5 border-b border-slate-100 bg-slate-50/50">
            <h3 class="text-sm font-bold text-slate-700"><i class="fa-solid fa-triangle-exclamation mr-2 text-amber-400"></i>Recent Complaints</h3>
            <a href="complaints.php" class="text-xs font-bold text-brand-600 hover:underline no-underline">View All →</a>
        </div>
        <div class="divide-y divide-slate-50">
            <?php if (empty($recent_complaints)): ?>
                <div class="p-8 text-center text-slate-400 text-sm italic">No complaints found.</div>
            <?php else: ?>
                <?php foreach ($recent_complaints as $c): ?>
                <div class="flex items-center gap-3 px-5 py-3 hover:bg-slate-50 transition-colors">
                    <div class="w-2 h-2 rounded-full <?php echo ($c['priority'] === 'high' || $c['priority'] === 'urgent') ? 'bg-red-500 animate-pulse' : 'bg-amber-400'; ?>"></div>
                    <div class="flex-1">
                        <div class="text-sm font-semibold text-slate-700"><?php echo htmlspecialchars($c['title']); ?></div>
                        <div class="text-[11px] text-slate-400">by <?php echo htmlspecialchars($c['raised_by_name']); ?></div>
                    </div>
                    <span class="px-2 py-0.5 rounded-full text-[10px] font-bold bg-blue-50 text-blue-600">
                        <?php echo ucfirst($c['status']); ?>
                    </span>
                </div>
                <?php endforeach; ?>
            <?php endif; ?>
        </div>
    </div>

    <div class="bg-white rounded-xl border border-slate-200 overflow-hidden shadow-md">
        <div class="flex items-center justify-between px-5 py-3.5 border-b border-slate-100 bg-slate-50/50">
            <h3 class="text-sm font-bold text-slate-700"><i class="fa-solid fa-id-card mr-2 text-cyan-400"></i>Recent Visitors</h3>
            <a href="visitors.php" class="text-xs font-bold text-brand-600 hover:underline no-underline">View All →</a>
        </div>
        <div class="divide-y divide-slate-50">
            <?php if (empty($recent_visitors)): ?>
                <div class="p-8 text-center text-slate-400 text-sm italic">No visitors found.</div>
            <?php else: ?>
                <?php foreach ($recent_visitors as $v): ?>
                <div class="flex items-center gap-3 px-5 py-3 hover:bg-slate-50 transition-colors">
                    <div class="w-8 h-8 rounded-full bg-cyan-50 flex items-center justify-center">
                        <i class="fa-solid fa-user text-cyan-500 text-[10px]"></i>
                    </div>
                    <div class="flex-1">
                        <div class="text-sm font-semibold text-slate-700"><?php echo htmlspecialchars($v['name']); ?></div>
                        <div class="text-[11px] text-slate-400"><?php echo ucfirst($v['visitor_type'] ?? 'Guest'); ?> · To: <?php echo htmlspecialchars($v['tower_name'].'-'.$v['flat_number']); ?></div>
                    </div>
                    <span class="px-2 py-0.5 rounded-full text-[10px] font-bold bg-slate-50 text-slate-600">
                        <?php echo ucfirst(str_replace('_',' ',$v['status'])); ?>
                    </span>
                </div>
                <?php endforeach; ?>
            <?php endif; ?>
        </div>
    </div>

    <div class="bg-white rounded-xl border border-slate-200 overflow-hidden shadow-md">
        <div class="flex items-center justify-between px-5 py-3.5 border-b border-slate-100 bg-slate-50/50">
            <h3 class="text-sm font-bold text-slate-700"><i class="fa-solid fa-door-open mr-2 text-violet-400"></i>Access Activity</h3>
            <a href="access_logs.php" class="text-xs font-bold text-brand-600 hover:underline no-underline">View All →</a>
        </div>
        <div class="divide-y divide-slate-50">
            <?php if (empty($recent_access)): ?>
                <div class="p-8 text-center text-slate-400 text-sm italic">No activity logged.</div>
            <?php else: ?>
                <?php foreach ($recent_access as $a): ?>
                <div class="flex items-center gap-3 px-5 py-3 hover:bg-slate-50 transition-colors">
                    <div class="w-8 h-8 rounded-full <?php echo $a['status'] === 'granted' ? 'bg-emerald-50' : 'bg-red-50'; ?> flex items-center justify-center">
                        <i class="fa-solid <?php echo $a['status'] === 'granted' ? 'fa-check text-emerald-500' : 'fa-xmark text-red-500'; ?> text-[10px]"></i>
                    </div>
                    <div class="flex-1">
                        <div class="text-sm font-semibold text-slate-700"><?php echo htmlspecialchars($a['user_name'] ?? 'Unknown'); ?></div>
                        <div class="text-[11px] text-slate-400"><?php echo htmlspecialchars($a['ap_name']); ?> · <?php echo date('H:i', strtotime($a['timestamp'])); ?></div>
                    </div>
                    <div class="text-[10px] font-bold text-slate-400 uppercase"><?php echo $a['access_type']; ?></div>
                </div>
                <?php endforeach; ?>
            <?php endif; ?>
        </div>
    </div>
</div>

<!-- ===================== ADD RESIDENT MODAL ===================== -->
<!-- <div id="addResidentModal" class="hidden fixed inset-0 z-50 flex items-center justify-center bg-black/50 backdrop-blur-sm p-4">
    <div class="bg-white rounded-2xl shadow-2xl w-full max-w-md border border-slate-200 overflow-hidden">
        <div class="flex items-center justify-between px-6 py-4 border-b border-slate-100">
            <h2 class="text-base font-bold text-slate-800">Add New Resident</h2>
            <button onclick="closeResidentModal()" class="w-8 h-8 rounded-lg bg-slate-100 flex items-center justify-center text-slate-500 cursor-pointer">
                <i class="fa-solid fa-xmark"></i>
            </button>
        </div> -->
        <!-- <div class="px-6 py-5 space-y-4">
            <input type="text"  id="res_name"  placeholder="Full Name"                class="w-full border rounded-xl px-4 py-3 text-sm focus:ring-2 focus:ring-brand-400 focus:outline-none" />
            <input type="text"  id="res_phone" placeholder="Phone Number"             class="w-full border rounded-xl px-4 py-3 text-sm focus:ring-2 focus:ring-brand-400 focus:outline-none" />
            <input type="email" id="res_email" placeholder="Email Address (optional)" class="w-full border rounded-xl px-4 py-3 text-sm focus:ring-2 focus:ring-brand-400 focus:outline-none" />
            <label class="block text-sm font-semibold text-slate-600 mb-1">Photo</label>
            <input type="file" id="res_avatar" name="avatar" accept="image/*"
            class="w-full border border-slate-200 rounded-xl px-3 py-2 text-sm">
            <input type="text"  id="res_tower" placeholder="Tower Name"               class="w-full border rounded-xl px-4 py-3 text-sm focus:ring-2 focus:ring-brand-400 focus:outline-none" />
            <input type="text"  id="res_flat"  placeholder="Flat Number"              class="w-full border rounded-xl px-4 py-3 text-sm focus:ring-2 focus:ring-brand-400 focus:outline-none" />
            <div class="flex gap-6 mt-1 ml-1">
                <label class="text-sm flex items-center gap-2 cursor-pointer"><input type="radio" name="res_type" value="owner" checked /> Owner</label>
                <label class="text-sm flex items-center gap-2 cursor-pointer"><input type="radio" name="res_type" value="tenant" /> Tenant</label>
            </div> -->
            <!-- <div id="res_alert" class="hidden rounded-xl px-4 py-3 text-xs font-medium border"></div>
        </div>
        <div class="flex gap-3 px-6 py-4 border-t border-slate-100">
            <button onclick="closeResidentModal()" class="flex-1 py-3 border rounded-xl text-sm font-bold text-slate-600 cursor-pointer">Cancel</button>
            <button onclick="saveResident()" id="res_save_btn" class="flex-[2] py-3 rounded-xl bg-brand-600 text-white text-sm font-bold shadow-lg shadow-brand-200 hover:bg-brand-700 transition-all cursor-pointer">Save Resident</button>
        </div> -->
    </div>
</div>

<script>
function closeResidentModal() {
    document.getElementById('addResidentModal').classList.add('hidden');
    document.getElementById('res_alert').classList.add('hidden');
    document.getElementById('res_name').value  = '';
    document.getElementById('res_phone').value = '';
    document.getElementById('res_email').value = '';
    document.getElementById('res_tower').value = '';
    document.getElementById('res_flat').value  = '';
    document.querySelector('input[name="res_type"][value="owner"]').checked = true;
}

function showResAlert(msg, type) {
    const el = document.getElementById('res_alert');
    el.className = 'rounded-xl px-4 py-3 text-xs font-medium border ' + (type === 'success' ? 'bg-emerald-50 text-emerald-700 border-emerald-100' : 'bg-red-50 text-red-700 border-red-100');
    el.textContent = msg;
    el.classList.remove('hidden');
}

function saveResident() {
    const name  = document.getElementById('res_name').value.trim();
    const phone = document.getElementById('res_phone').value.trim();
    const email = document.getElementById('res_email').value.trim();
    const tower = document.getElementById('res_tower').value.trim();
    const flat  = document.getElementById('res_flat').value.trim();
    const type  = document.querySelector('input[name="res_type"]:checked').value;

    if (!name || !phone || !tower || !flat) {
        showResAlert('Name, phone, tower and flat are required.', 'error');
        return;
    }

    const btn = document.getElementById('res_save_btn');
    btn.disabled = true;
    btn.innerHTML = '<i class="fa-solid fa-spinner fa-spin"></i> Saving...';

    const formData = new FormData();
formData.append('name', name);
formData.append('phone', phone);
formData.append('email', email);
formData.append('tower_name', tower);
formData.append('flat_number', flat);
formData.append('resident_type', type);

const avatar = document.getElementById('res_avatar').files[0];
if (avatar) {
    formData.append('avatar', avatar);
}

fetch('dashboard.php', {
    method: 'POST',
    body: formData
})
    .then(r => r.json())
    .then(data => {
        btn.disabled = false;
        btn.innerHTML = 'Save Resident';
        if (data.success) {
            showResAlert('Resident added successfully!', 'success');
            setTimeout(() => { location.reload(); }, 1000);
        } else {
            showResAlert(data.message, 'error');
        }
    })
    .catch(() => {
        btn.disabled = false;
        btn.innerHTML = 'Save Resident';
        showResAlert('Server connection error.', 'error');
    });
}
</script>

<?php require_once 'includes/footer.php'; ?>