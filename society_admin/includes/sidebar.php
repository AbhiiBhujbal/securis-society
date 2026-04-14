<?php
$pending_count = 0;
// Ensure table name matches 'tbl_resident' from your Workbench
$stmt_pending = $conn->prepare("SELECT COUNT(*) as cnt FROM tbl_resident WHERE society_id = ? AND status = 'pending'");
$stmt_pending->bind_param('i', $society_id);
$stmt_pending->execute();
$pending_result = $stmt_pending->get_result()->fetch_assoc();
$pending_count = $pending_result['cnt'] ?? 0;
$stmt_pending->close();

$nav = [
    ['type' => 'item', 'page' => 'dashboard.php', 'icon' => 'fa-house', 'label' => 'Dashboard'],
    ['type' => 'section', 'label' => 'Management'],
    ['type' => 'item', 'page' => 'residents.php', 'icon' => 'fa-users', 'label' => 'Residents', 'badge' => $pending_count],
    ['type' => 'item', 'page' => 'towers.php', 'icon' => 'fa-building', 'label' => 'Towers & Flats'],
    ['type' => 'item', 'page' => 'billing.php', 'icon' => 'fa-file-invoice-dollar', 'label' => 'Billing'],
    ['type' => 'section', 'label' => 'Operations'],
    ['type' => 'item', 'page' => 'visitors.php', 'icon' => 'fa-id-card', 'label' => 'Visitors'],
    ['type' => 'item', 'page' => 'access_points.php', 'icon' => 'fa-door-open', 'label' => 'Access Points'],
    ['type' => 'item', 'page' => 'parking.php', 'icon' => 'fa-car', 'label' => 'Parking'],
    ['type' => 'section', 'label' => 'Communication'],
    ['type' => 'item', 'page' => 'notices.php', 'icon' => 'fa-bullhorn', 'label' => 'Notices'],
    ['type' => 'item', 'page' => 'complaints.php', 'icon' => 'fa-triangle-exclamation', 'label' => 'Complaints'],
    ['type' => 'item', 'page' => 'facilities.php', 'icon' => 'fa-dumbbell', 'label' => 'Facilities'],
    ['type' => 'section', 'label' => 'System'],
    ['type' => 'item', 'page' => 'settings.php', 'icon' => 'fa-gear', 'label' => 'Settings'],
    ['type' => 'item', 'page' => 'logout.php', 'icon' => 'fa-arrow-right-from-bracket', 'label' => 'Logout'],
];
?>

<aside id="sc-sidebar" class="sc-sidebar fixed top-0 left-0 z-40 w-[260px] h-screen bg-slate-900 border-r border-slate-800 flex flex-col transition-transform duration-300 -translate-x-full lg:translate-x-0">

    <div class="flex-1 overflow-y-auto sc-sidebar">

    <div class="mx-4 mt-4 mb-3 p-3 rounded-xl bg-gradient-to-br from-brand-600/20 to-brand-800/10 border border-brand-500/10">
        <div class="flex items-center gap-2.5">
            <div class="w-9 h-9 rounded-lg bg-brand-500/20 flex items-center justify-center flex-shrink-0">
                <i class="fa-solid fa-building text-brand-400 text-sm"></i>
            </div>
            <div class="min-w-0">
                <div class="text-xs font-bold text-white truncate"><?php echo htmlspecialchars($society_name ?? 'Society Name'); ?></div>
                <div class="text-[10px] text-slate-400">Society Admin Panel</div>
            </div>
        </div>
    </div>

    <nav class="px-3 pb-6">
        <?php foreach ($nav as $item): ?>
            <?php if ($item['type'] === 'section'): ?>
                <div class="mt-5 mb-2 px-3 text-[10px] font-bold uppercase tracking-widest text-slate-500"><?php echo $item['label']; ?></div>
            <?php else:
                $active = ($current_page === $item['page']);
                $activeClass = $active
                    ? 'bg-brand-500/15 text-white border-l-[3px] border-brand-400'
                    : 'text-slate-400 border-l-[3px] border-transparent hover:bg-slate-800 hover:text-slate-200';
            ?>
                <a href="<?php echo $item['page']; ?>" class="flex items-center gap-3 px-3 py-2.5 rounded-lg mb-0.5 text-[13px] font-medium transition-all <?php echo $activeClass; ?>">
                    <i class="fa-solid <?php echo $item['icon']; ?> w-4 text-center text-xs <?php echo $active ? 'text-brand-400' : 'opacity-50'; ?>"></i>
                    <span><?php echo $item['label']; ?></span>
                    <?php if (!empty($item['badge']) && $item['badge'] > 0): ?>
                        <span class="ml-auto bg-red-500 text-white text-[10px] font-bold px-1.5 py-0.5 rounded-md"><?php echo $item['badge']; ?></span>
                    <?php endif; ?>
                </a>
            <?php endif; ?>
        <?php endforeach; ?>
    </nav>

    </div><div class="flex-shrink-0 p-4 border-t border-slate-800">
        <div class="flex items-center gap-2">
            <div class="w-8 h-8 rounded-full bg-slate-700 flex items-center justify-center text-xs font-bold text-slate-300">
                <?php echo strtoupper(substr($admin_name ?? 'A', 0, 1)); ?>
            </div>
            <div class="min-w-0">
                <div class="text-xs font-semibold text-slate-300 truncate"><?php echo htmlspecialchars($admin_name ?? 'Admin'); ?></div>
                <div class="text-[10px] text-slate-500"><?php echo ucfirst(str_replace('_', ' ', $admin_role ?? 'role')); ?></div>
            </div>
        </div>
    </div>
</aside>

<main class="flex-1 lg:ml-[260px] min-h-screen">
    <div class="hidden lg:flex items-center justify-end px-8 py-3 border-b border-slate-100 bg-white/60 backdrop-blur-sm sticky top-0 z-30">
        <div class="flex items-center gap-3">
            <div class="flex items-center gap-2 text-xs text-slate-500">
                <div class="w-8 h-8 rounded-full bg-brand-50 flex items-center justify-center">
                    <span class="text-brand-600 font-bold text-xs"><?php echo strtoupper(substr($admin_name ?? 'A', 0, 1)); ?></span>
                </div>
                <div>
                    <div class="font-semibold text-slate-700"><?php echo htmlspecialchars($admin_name ?? 'Admin'); ?></div>
                    <div class="text-[10px] text-slate-400"><?php echo ucfirst(str_replace('_', ' ', $admin_role ?? 'role')); ?></div>
                </div>
            </div>
            <a href="logout.php" class="w-8 h-8 rounded-lg flex items-center justify-center text-slate-400 hover:bg-red-50 hover:text-red-500 transition-colors" title="Logout">
                <i class="fa-solid fa-arrow-right-from-bracket text-sm"></i>
            </a>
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