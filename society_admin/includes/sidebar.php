<?php
function getSidebarCount($conn, $sql, $society_id) {
    $stmt = $conn->prepare($sql);

    if (!$stmt) {
        return 0;
    }

    $stmt->bind_param('i', $society_id);
    $stmt->execute();

    $result = $stmt->get_result()->fetch_assoc();
    $count = $result['cnt'] ?? 0;

    $stmt->close();

    return (int)$count;
}

$pending_count = getSidebarCount($conn, "SELECT COUNT(*) as cnt FROM tbl_resident WHERE society_id = ? AND status = 'pending'", $society_id);

$domestic_count = getSidebarCount($conn, "SELECT COUNT(*) as cnt FROM tbl_domestic_staff WHERE society_id = ? AND status = 'active'", $society_id);

$visitor_count = getSidebarCount($conn, "SELECT COUNT(*) as cnt FROM tbl_visitor WHERE society_id = ? AND status = 'expected'", $society_id);

$notice_count = getSidebarCount($conn, "SELECT COUNT(*) as cnt FROM tbl_notice WHERE society_id = ? AND is_active = 1", $society_id);

$complaint_count = getSidebarCount($conn, "SELECT COUNT(*) as cnt FROM tbl_complaint WHERE society_id = ? AND status = 'open'", $society_id);

$facility_count = getSidebarCount(
    $conn,
    "SELECT COUNT(*) as cnt 
     FROM tbl_facility_booking fb
     INNER JOIN tbl_resident r ON fb.resident_id = r.id
     WHERE r.society_id = ? AND fb.status = 'pending'",
    $society_id
);

$nav = [
    ['type' => 'section', 'label' => 'Overview'],
    ['type' => 'item', 'page' => 'dashboard.php', 'icon' => 'fa-house', 'label' => 'Dashboard'],
    ['type' => 'section', 'label' => 'Management'],
    ['type' => 'item', 'page' => 'residents.php', 'icon' => 'fa-users', 'label' => 'Residents', 'badge' => $pending_count],
    ['type' => 'item', 'page' => 'towers.php', 'icon' => 'fa-building', 'label' => 'Towers & Flats'],
    ['type' => 'item', 'page' => 'billing.php', 'icon' => 'fa-file-invoice-dollar', 'label' => 'Billing'],
    ['type' => 'section', 'label' => 'Operations'],
    ['type' => 'item', 'page' => 'domestic.php', 'icon' => 'fa-user-tie', 'label' => 'Domestic Staff', 'badge' => $domestic_count],
    ['type' => 'item', 'page' => 'visitors.php', 'icon' => 'fa-id-card', 'label' => 'Visitors', 'badge' => $visitor_count],
    ['type' => 'item', 'page' => 'access_points.php', 'icon' => 'fa-door-open', 'label' => 'Access Points'],
    ['type' => 'item', 'page' => 'parking.php', 'icon' => 'fa-car', 'label' => 'Parking'],
    ['type' => 'section', 'label' => 'Communication'],
    ['type' => 'item', 'page' => 'notices.php', 'icon' => 'fa-bullhorn', 'label' => 'Notices', 'badge' => $notice_count],
    ['type' => 'item', 'page' => 'complaints.php', 'icon' => 'fa-triangle-exclamation', 'label' => 'Complaints', 'badge' => $complaint_count],
    ['type' => 'item', 'page' => 'facilities.php', 'icon' => 'fa-dumbbell', 'label' => 'Facilities', 'badge' => $facility_count],
    ['type' => 'item', 'page' => 'chat.php', 'icon' => 'fa-solid fa-comments', 'label' => 'Group chat'],
    ['type' => 'section', 'label' => 'System'],
    ['type' => 'item', 'page' => 'settings.php', 'icon' => 'fa-gear', 'label' => 'Settings'],
];
?>

<aside id="sc-sidebar" class="sc-sidebar fixed top-0 left-0 z-40 w-[260px] h-screen bg-slate-900 border-r border-slate-800 flex flex-col transition-transform duration-300 -translate-x-full lg:translate-x-0">

    <div class="flex-1 overflow-y-auto sc-sidebar">

        <div class="mx-6 mt-6 mb-2">
            <div class="flex items-center gap-3">
                <div class="w-9 h-9 rounded-lg bg-brand-500/10 flex items-center justify-center flex-shrink-0">
                    <i class="fa-solid fa-building text-brand-400 text-sm"></i>
                </div>
                <div class="min-w-0">
                    <div class="text-xs font-bold text-white truncate"><?php echo htmlspecialchars($society_name ?? 'Society Name'); ?></div>
                    <div class="text-[10px] text-slate-500 uppercase tracking-wider">Society Admin Panel</div>
                </div>
            </div>
        </div>

        <nav class="px-3 pb-6">
            <?php foreach ($nav as $item): ?>
                <?php if ($item['type'] === 'section'): ?>
                    <div class="mt-5 mb-2 px-3 text-[10px] font-bold uppercase tracking-widest text-slate-500"><?php echo $item['label']; ?></div>
                <?php else:
                    $active = ($current_page === basename($item['page'], '.php'));
                    $activeClass = $active
    ? 'bg-brand-500/15 text-white border-l-[3px] border-brand-400'
    : 'text-slate-400 border-l-[3px] border-transparent hover:bg-slate-800 hover:text-white hover:border-brand-400';
                ?>
                    <a href="<?php echo $item['page']; ?>" class="flex items-center gap-3 px-3 py-2.5 rounded-lg mb-0.5 text-[13px] font-medium transition-all <?php echo $activeClass; ?>">
                        <i class="fa-solid <?php echo $item['icon']; ?> w-4 text-center text-xs <?php echo $active ? 'text-brand-400' : 'opacity-50'; ?>"></i>
                        <span><?php echo $item['label']; ?></span>
                        <?php if (!empty($item['badge']) && $item['badge'] > 0): ?>
    <span class="ml-auto flex items-center justify-center min-w-[24px] h-6 px-2 rounded-lg bg-red-500/10 text-red-400 text-[11px] font-semibold transition-all group-hover:bg-red-500 group-hover:text-white">
        <?php echo $item['badge']; ?>
    </span>
<?php endif; ?>
                    </a>
                <?php endif; ?>
            <?php endforeach; ?>
        </nav>

    </div>

    <!-- Bottom: Admin info + Logout -->
    <div class="flex-shrink-0 p-4 border-t border-slate-800">
        
         <a href="logout.php" class="flex items-center justify-center gap-2 w-full py-2 rounded-lg bg-red-500/10 hover:bg-red-500 text-red-400 hover:text-white text-xs font-semibold transition-all group"> 
            <i class="fa-solid fa-arrow-right-from-bracket text-xs group-hover:translate-x-0.5 transition-transform"></i>
            <span>Logout</span>
        </a>
    </div>
</aside>

<main class="flex-1 lg:ml-[260px] min-h-screen">
    
    <!-- Top bar -->
    <div class="hidden lg:flex items-center px-8 py-3 border-b border-slate-100 bg-white/60 backdrop-blur-sm sticky top-0 z-30 shadow-md">
        
        <!-- moved to right -->
        <div class="flex items-center gap-3 ml-auto">

            <div class="flex items-center gap-2 text-xs text-slate-500">
                <div class="w-8 h-8 rounded-full bg-brand-50 flex items-center justify-center">
                    <span class="text-brand-600 font-bold text-xs"><?php echo strtoupper(substr($admin_name ?? 'A', 0, 1)); ?></span>
                </div>
                <div>
                    <div class="font-semibold text-slate-700"><?php echo htmlspecialchars($admin_name ?? 'Admin'); ?></div>
                    <div class="text-[10px] text-slate-400"><?php echo ucfirst(str_replace('_', ' ', $admin_role ?? 'role')); ?></div>
                </div>
            </div>

        </div>
    </div>

    <div class="max-w-[1400px] mx-auto px-4 sm:px-6 lg:px-8 py-6">

        <?php if (isset($_SESSION['flash_success'])): ?>
            <div id="sc-flash" class="mb-4 flex items-center gap-3 p-3.5 rounded-xl bg-emerald-50 text-emerald-800 text-sm font-medium border border-emerald-100">
                <i class="fa-solid fa-circle-check text-emerald-500"></i>
                <?php echo htmlspecialchars($_SESSION['flash_success']); unset($_SESSION['flash_success']); ?>
                <button onclick="this.parentElement.remove()" class="ml-auto text-emerald-400 hover:text-emerald-600"><i class="fa-solid fa-xmark"></i></button>
            </div>
        <?php endif; ?>

        <?php if (isset($_SESSION['flash_error'])): ?>
            <div id="sc-flash" class="mb-4 flex items-center gap-3 p-3.5 rounded-xl bg-red-50 text-red-800 text-sm font-medium border border-red-100">
                <i class="fa-solid fa-circle-exclamation text-red-500"></i>
                <?php echo htmlspecialchars($_SESSION['flash_error']); unset($_SESSION['flash_error']); ?>
                <button onclick="this.parentElement.remove()" class="ml-auto text-red-400 hover:text-red-600"><i class="fa-solid fa-xmark"></i></button>
            </div>
        <?php endif; ?>