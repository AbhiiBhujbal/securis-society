<?php
$current_page = basename($_SERVER['PHP_SELF'], '.php');
$nav = [
    ['type' => 'item', 'page' => 'dashboard', 'icon' => 'fa-house', 'label' => 'Dashboard'],
    ['type' => 'section', 'label' => 'Platform'],
    ['type' => 'item', 'page' => 'societies', 'icon' => 'fa-building', 'label' => 'Societies'],
    ['type' => 'item', 'page' => 'subscriptions', 'icon' => 'fa-credit-card', 'label' => 'Subscriptions'],
    ['type' => 'item', 'page' => 'admins', 'icon' => 'fa-users-gear', 'label' => 'Admin Users'],
    ['type' => 'section', 'label' => 'System'],
    ['type' => 'item', 'page' => 'feature_toggles', 'icon' => 'fa-toggle-on', 'label' => 'Feature Toggles'],
    ['type' => 'item', 'page' => 'audit_logs', 'icon' => 'fa-clipboard-list', 'label' => 'Audit Logs'],
];
?>

<aside id="sc-sidebar" class="sc-sidebar fixed top-[60px] left-0 z-40 w-[260px] h-[calc(100vh-60px)] bg-slate-900 border-r border-slate-800 flex flex-col transition-transform duration-300 -translate-x-full lg:translate-x-0">

    <div class="flex-1 overflow-y-auto sc-sidebar">

    <div class="mx-4 mt-4 mb-3 p-3 rounded-xl bg-gradient-to-br from-brand-600/20 to-brand-800/10 border border-brand-500/10">
        <div class="flex items-center gap-2.5">
            <div class="w-9 h-9 rounded-lg bg-brand-500/20 flex items-center justify-center flex-shrink-0">
                <i class="fa-solid fa-shield-halved text-brand-400 text-sm"></i>
            </div>
            <div class="min-w-0">
                <div class="text-xs font-bold text-white">XRDA3 Technologies</div>
                <div class="text-[10px] text-slate-400">Super Admin Panel</div>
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
                </a>
            <?php endif; ?>
        <?php endforeach; ?>
    </nav>

    </div><!-- /scrollable -->

    <div class="flex-shrink-0 p-4 border-t border-slate-800">
        <div class="flex items-center gap-2">
            <div class="w-8 h-8 rounded-full bg-slate-700 flex items-center justify-center text-xs font-bold text-slate-300">
                <?php echo strtoupper(substr($_SESSION['admin_name'] ?? 'A', 0, 1)); ?>
            </div>
            <div class="min-w-0">
                <div class="text-xs font-semibold text-slate-300 truncate"><?php echo htmlspecialchars($_SESSION['admin_name'] ?? 'Admin'); ?></div>
                <div class="text-[10px] text-slate-500">Super Admin</div>
            </div>
        </div>
    </div>
</aside>

<main class="flex-1 lg:ml-[260px] min-h-[calc(100vh-60px)]">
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
