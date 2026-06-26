<?php
$current_page = basename($_SERVER['PHP_SELF'], '.php');

$nav = [
     ['type' => 'section', 'label' => 'Overview'],
    ['type' => 'item',    'page' => 'dashboard',        'icon' => 'fa-house',           'label' => 'Dashboard'],
    ['type' => 'section', 'label' => 'Platform'],
    ['type' => 'item',    'page' => 'societies',        'icon' => 'fa-building',        'label' => 'Societies'],
    ['type' => 'item',    'page' => 'subscriptions',    'icon' => 'fa-credit-card',     'label' => 'Subscriptions'],
    ['type' => 'item',    'page' => 'admins',           'icon' => 'fa-users-gear',      'label' => 'Admin Users'],
    ['type' => 'section', 'label' => 'System'],
    ['type' => 'item',    'page' => 'feature_toggles',  'icon' => 'fa-toggle-on',       'label' => 'Feature Toggles'],
    ['type' => 'item',    'page' => 'audit_logs',       'icon' => 'fa-clipboard-list',  'label' => 'Audit Logs'],
];
?>


<style>
  :root {
    --sidebar-w: 260px;  
    --header-h: 90px;
}
  
</style>

<aside id="sc-sidebar"
       class="sidebar sc-sidebar fixed top-0 left-0 z-40
              w-[var(--sidebar-w)] h-screen
              bg-slate-900 border-r border-slate-800 flex flex-col
              transition-transform duration-300 -translate-x-full lg:translate-x-0">

    <div class="flex-1 overflow-y-auto sc-sidebar">

<!-- Brand -->
<!-- Brand -->
<div class="px-4 pt-5 pb-3">
    <div class="flex items-center gap-3">
        <div class="w-9 h-9 rounded-xl bg-brand-500/20 flex items-center justify-center flex-shrink-0">
            <i class="fa-solid fa-shield-halved text-brand-400 text-sm"></i>
        </div>
        <div class="min-w-0 leading-tight">
            <div class="text-sm font-bold text-white truncate">XRDA3 Technologies</div>
            <div class="text-xs text-slate-400 truncate">Super Admin Panel</div>
        </div>
    </div>
</div>

        <!-- Nav -->
        <nav class="px-3 pb-6">
            <?php foreach ($nav as $item): ?>

                <?php if ($item['type'] === 'section'): ?>

<div class="<?php echo $item['label'] === 'Overview' ? 'mt-4 mb-2 px-3 text-[11px] font-bold uppercase tracking-[1.5px] text-slate-500' : 'mt-6 mb-2 px-3 text-[11px] font-bold uppercase tracking-[1.5px] text-slate-500'; ?>">
    <?php echo htmlspecialchars($item['label']); ?>
</div>

                <?php else: ?>

                    <?php
                        $active      = ($current_page === $item['page']);
                        $activeClass = $active
                            ? 'bg-brand-500/15 text-white border-l-[3px] border-brand-400'
                            : 'text-slate-400 border-l-[3px] border-transparent hover:bg-slate-800 hover:text-slate-200';
                        $iconClass   = $active
                            ? 'text-brand-400'
                            : 'text-slate-500 group-hover:text-slate-300';
                    ?>

                    <a href="<?php echo $item['page']; ?>.php"
                       aria-current="<?php echo $active ? 'page' : 'false'; ?>"
                       class="group flex items-center gap-3 pl-3 pr-3 py-2.5 rounded-lg mb-0.5
                              text-[14px] font-medium leading-none transition-all
                              focus-visible:outline focus-visible:outline-2 focus-visible:outline-brand-400
                              <?php echo $activeClass; ?>">

                        <span class="flex items-center justify-center w-5 h-5 flex-shrink-0">
                            <i class="fa-solid <?php echo $item['icon']; ?> text-[15px] <?php echo $iconClass; ?>"></i>
                        </span>

                        <span class="truncate"><?php echo htmlspecialchars($item['label']); ?></span>
                    </a>

                <?php endif; ?>

            <?php endforeach; ?>
        </nav>

    </div>

    <div class="flex-shrink-0 p-4 border-t border-slate-800">
        
         <a href="logout.php" class="flex items-center justify-center gap-2 w-full py-2 rounded-lg bg-red-500/10 hover:bg-red-500 text-red-400 hover:text-white text-xs font-semibold transition-all group"> 
            <i class="fa-solid fa-arrow-right-from-bracket text-xs group-hover:translate-x-0.5 transition-transform"></i>
            <span>Logout</span>
        </a>
    </div>

</aside>

<main class="flex-1 lg:ml-[var(--sidebar-w)] pt-[60px] min-h-screen">
    <div class="max-w-[1400px] mx-auto px-4 sm:px-6 lg:px-8 pt-6 pb-6">
        <?php if (isset($_SESSION['flash_success'])): ?>
            <div id="sc-flash" class="mb-4 flex items-center gap-3 p-3.5 rounded-xl bg-emerald-50 text-emerald-800 text-sm font-medium border border-emerald-100">
                <i class="fa-solid fa-circle-check text-emerald-500"></i>
                <?php echo htmlspecialchars($_SESSION['flash_success']); unset($_SESSION['flash_success']); ?>
                <button onclick="this.parentElement.remove()" class="ml-auto text-emerald-400 hover:text-emerald-600">
                    <i class="fa-solid fa-xmark"></i>
                </button>
            </div>
        <?php endif; ?>

        <?php if (isset($_SESSION['flash_error'])): ?>
            <div id="sc-flash" class="mb-4 flex items-center gap-3 p-3.5 rounded-xl bg-red-50 text-red-800 text-sm font-medium border border-red-100">
                <i class="fa-solid fa-circle-exclamation text-red-500"></i>
                <?php echo htmlspecialchars($_SESSION['flash_error']); unset($_SESSION['flash_error']); ?>
                <button onclick="this.parentElement.remove()" class="ml-auto text-red-400 hover:text-red-600">
                    <i class="fa-solid fa-xmark"></i>
                </button>
            </div>
        <?php endif; 
        
        ?>