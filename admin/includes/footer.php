    </div><!-- /max-w container -->
</main>
</div><!-- /flex wrapper -->

<script src="https://code.jquery.com/jquery-3.7.1.min.js"></script>
<script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.2/dist/js/bootstrap.bundle.min.js"></script>
<script>
// ─── Sidebar Toggle ───────────────────────────
document.getElementById('sc-sidebar-toggle')?.addEventListener('click', function() {
    const sidebar = document.getElementById('sc-sidebar');
    const overlay = document.getElementById('sc-sidebar-overlay');
    sidebar.classList.toggle('translate-x-0');
    sidebar.classList.toggle('-translate-x-full');
    overlay.classList.toggle('hidden');
});

// ─── Auto-dismiss flash messages ──────────────
setTimeout(function() {
    const flash = document.getElementById('sc-flash');
    if (flash) {
        flash.style.transition = 'opacity 0.3s, transform 0.3s';
        flash.style.opacity = '0';
        flash.style.transform = 'translateY(-8px)';
        setTimeout(function() { flash.remove(); }, 300);
    }
}, 4000);

// ─── Toast System ─────────────────────────────
window.scToast = function(type, message) {
    var container = document.getElementById('sc-toast-container');
    if (!container) {
        container = document.createElement('div');
        container.id = 'sc-toast-container';
        container.className = 'fixed top-20 right-4 z-[9999] flex flex-col gap-2 max-w-sm';
        document.body.appendChild(container);
    }
    var colors = {
        success: 'bg-emerald-500', error: 'bg-red-500',
        warning: 'bg-amber-500', info: 'bg-slate-700'
    };
    var icons = {
        success: 'fa-circle-check', error: 'fa-circle-xmark',
        warning: 'fa-triangle-exclamation', info: 'fa-circle-info'
    };
    var toast = document.createElement('div');
    toast.className = colors[type] + ' text-white px-4 py-3 rounded-xl shadow-lg flex items-center gap-3 text-sm font-medium transform translate-x-full transition-transform duration-300';
    var icon = document.createElement('i');
    icon.className = 'fa-solid ' + icons[type];
    toast.appendChild(icon);
    var span = document.createElement('span');
    span.textContent = message;
    toast.appendChild(span);
    container.appendChild(toast);
    requestAnimationFrame(function() { toast.classList.remove('translate-x-full'); });
    setTimeout(function() {
        toast.classList.add('translate-x-full');
        setTimeout(function() { toast.remove(); }, 300);
    }, 4000);
};

// ─── AJAX Helper ──────────────────────────────
window.scFetch = function(url, options) {
    options = options || {};
    options.headers = options.headers || {};
    options.headers['X-Requested-With'] = 'XMLHttpRequest';
    return fetch(url, options).then(function(r) { return r.json(); });
};

// ─── Confirm Dialog ───────────────────────────
window.scConfirm = function(message, callback) {
    if (confirm(message)) callback();
};
</script>
</body>
</html>
