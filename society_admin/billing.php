<?php
require_once 'includes/auth_check.php';
require_once __DIR__ . '/../include/dbconfig.php';
require_once __DIR__ . '/../include/helpers.php';
require_once __DIR__ . '/../include/security.php';

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $action = $_POST['action'] ?? '';

    if ($action === 'generate_bills') {
        $bill_month = intval($_POST['bill_month'] ?? 0);
        $bill_year = intval($_POST['bill_year'] ?? 0);
      $due_date = date('Y-m-t', strtotime($bill_year . '-' . $bill_month . '-01'));

        if ($bill_month >= 1 && $bill_month <= 12 && $bill_year >= 2020 && $due_date !== '') {
            // Get active maintenance heads
            $stmt = $conn->prepare("SELECT id, amount FROM tbl_maintenance_head WHERE society_id = ? AND is_active = 1 AND frequency = 'monthly'");
            $stmt->bind_param('i', $society_id);
            $stmt->execute();
            $heads = $stmt->get_result()->fetch_all(MYSQLI_ASSOC);
            $stmt->close();

            $total_amount = 0;
            foreach ($heads as $h) {
                $total_amount += $h['amount'];
            }

            if ($total_amount > 0) {
                // Get all flats in this society
                $stmt = $conn->prepare(
                    "SELECT f.id as flat_id FROM tbl_flat f
                     JOIN tbl_tower t ON f.tower_id = t.id
                     WHERE t.society_id = ? AND f.status != 'locked'"
                );
                $stmt->bind_param('i', $society_id);
                $stmt->execute();
                $flats_result = $stmt->get_result()->fetch_all(MYSQLI_ASSOC);
                $stmt->close();

                $generated = 0;
                foreach ($flats_result as $flat) {
                    // Check if bill already exists
                    $stmt = $conn->prepare("SELECT id FROM tbl_maintenance_bill WHERE flat_id = ? AND month = ? AND year = ?");
                    $stmt->bind_param('iii', $flat['flat_id'], $bill_month, $bill_year);
                    $stmt->execute();
                    $existing = $stmt->get_result()->fetch_assoc();
                    $stmt->close();

                    if (!$existing) {
                        $stmt = $conn->prepare(
                            "INSERT INTO tbl_maintenance_bill (society_id, flat_id, month, year, total_amount, due_date)
                             VALUES (?, ?, ?, ?, ?, ?)"
                        );
                        $stmt->bind_param('iiiids', $society_id, $flat['flat_id'], $bill_month, $bill_year, $total_amount, $due_date);
                        $stmt->execute();
                        $bill_id = $stmt->insert_id;
                        $stmt->close();

                        // Add bill items
                        foreach ($heads as $h) {
                            $stmt = $conn->prepare("INSERT INTO tbl_bill_item (bill_id, head_id, amount) VALUES (?, ?, ?)");
                            $stmt->bind_param('iid', $bill_id, $h['id'], $h['amount']);
                            $stmt->execute();
                            $stmt->close();
                        }
                        $generated++;
                    }
                }
                $_SESSION['flash_success'] = "$generated bills generated for " . date('F', mktime(0, 0, 0, $bill_month)) . " $bill_year.";
            } else {
                $_SESSION['flash_error'] = 'No active maintenance heads found. Add maintenance heads first.';
            }
        } else {
            $_SESSION['flash_error'] = 'Please provide valid month, year, and due date.';
        }
    } elseif ($action === 'add_head') {
        $name = trim($_POST['head_name'] ?? '');
        $amount = floatval($_POST['head_amount'] ?? 0);
        $frequency = $_POST['frequency'] ?? 'monthly';
        if ($name !== '' && $amount > 0) {
            $stmt = $conn->prepare("INSERT INTO tbl_maintenance_head (society_id, name, amount, frequency) VALUES (?, ?, ?, ?)");
            $stmt->bind_param('isds', $society_id, $name, $amount, $frequency);
            $stmt->execute();
            $new_head_id = $stmt->insert_id;
            $stmt->close();

            // ── NEW: if the head is monthly, update all existing unpaid bills for
            //         this society by adding the new head's amount ──────────────────
            if ($frequency === 'monthly' && $amount > 0) {
                // Find all unpaid/pending/overdue bills for this society
                $stmt = $conn->prepare(
                    "SELECT id FROM tbl_maintenance_bill
                     WHERE society_id = ? AND status IN ('pending','overdue')"
                );
                $stmt->bind_param('i', $society_id);
                $stmt->execute();
                $existing_bills = $stmt->get_result()->fetch_all(MYSQLI_ASSOC);
                $stmt->close();

                foreach ($existing_bills as $eb) {
                    $bill_id = $eb['id'];

                    // Check head not already added to this bill
                    $stmt = $conn->prepare("SELECT id FROM tbl_bill_item WHERE bill_id = ? AND head_id = ?");
                    $stmt->bind_param('ii', $bill_id, $new_head_id);
                    $stmt->execute();
                    $already = $stmt->get_result()->fetch_assoc();
                    $stmt->close();

                    if (!$already) {
                        // Insert bill item
                        $stmt = $conn->prepare("INSERT INTO tbl_bill_item (bill_id, head_id, amount) VALUES (?, ?, ?)");
                        $stmt->bind_param('iid', $bill_id, $new_head_id, $amount);
                        $stmt->execute();
                        $stmt->close();

                        // Update bill total_amount
                        $stmt = $conn->prepare("UPDATE tbl_maintenance_bill SET total_amount = total_amount + ? WHERE id = ?");
                        $stmt->bind_param('di', $amount, $bill_id);
                        $stmt->execute();
                        $stmt->close();
                    }
                }
            }
            // ─────────────────────────────────────────────────────────────────────

            $_SESSION['flash_success'] = 'Maintenance head added.';
        }
    } elseif ($action === 'edit_head') {
        $head_id = intval($_POST['head_id'] ?? 0);
        $name = trim($_POST['head_name'] ?? '');
        $amount = floatval($_POST['head_amount'] ?? 0);
        $frequency = $_POST['frequency'] ?? 'monthly';
        $is_active = isset($_POST['is_active']) ? 1 : 0;
        if ($head_id > 0 && $name !== '') {
            $stmt = $conn->prepare("UPDATE tbl_maintenance_head SET name = ?, amount = ?, frequency = ?, is_active = ? WHERE id = ? AND society_id = ?");
            $stmt->bind_param('sdsiii', $name, $amount, $frequency, $is_active, $head_id, $society_id);
            $stmt->execute();
            $stmt->close();
            $_SESSION['flash_success'] = 'Maintenance head updated.';
        }
    } elseif ($action === 'delete_head') {
        $head_id = intval($_POST['head_id'] ?? 0);
        if ($head_id > 0) {
            $stmt = $conn->prepare("DELETE FROM tbl_maintenance_head WHERE id = ? AND society_id = ?");
            $stmt->bind_param('ii', $head_id, $society_id);
            $stmt->execute();
            $stmt->close();
            $_SESSION['flash_success'] = 'Maintenance head deleted.';
        }
    }

   if ($action === 'generate_bills') {
    header('Location: billing.php?month=' . $bill_month . '&year=' . $bill_year);
} else {
    header('Location: billing.php?month=' . ($_GET['month'] ?? date('n')) . '&year=' . ($_GET['year'] ?? date('Y')));
}
exit;
}

// Filters
$filter_month = intval($_GET['month'] ?? date('n'));
$filter_year = intval($_GET['year'] ?? date('Y'));
$page = max(1, intval($_GET['page'] ?? 1));
$per_page = 20;
$offset = ($page - 1) * $per_page;

// Get bills
$stmt = $conn->prepare(
    "SELECT b.*, f.flat_number, tw.name as tower_name
     FROM tbl_maintenance_bill b
     JOIN tbl_flat f ON b.flat_id = f.id
     JOIN tbl_tower tw ON f.tower_id = tw.id
     WHERE b.society_id = ? AND b.month = ? AND b.year = ?
     ORDER BY tw.name, f.flat_number
     LIMIT ? OFFSET ?"
);
$stmt->bind_param('iiiii', $society_id, $filter_month, $filter_year, $per_page, $offset);
$stmt->execute();
$bills = $stmt->get_result()->fetch_all(MYSQLI_ASSOC);
$stmt->close();

$stmt = $conn->prepare("SELECT COUNT(*) as cnt FROM tbl_maintenance_bill WHERE society_id = ? AND month = ? AND year = ?");
$stmt->bind_param('iii', $society_id, $filter_month, $filter_year);
$stmt->execute();
$total_bills = $stmt->get_result()->fetch_assoc()['cnt'];
$stmt->close();
$total_pages = max(1, ceil($total_bills / $per_page));

// Get maintenance heads
$stmt = $conn->prepare("SELECT * FROM tbl_maintenance_head WHERE society_id = ? ORDER BY name");
$stmt->bind_param('i', $society_id);
$stmt->execute();
$heads = $stmt->get_result()->fetch_all(MYSQLI_ASSOC);
$stmt->close();

// Stats for billing page
$stmt = $conn->prepare("SELECT COUNT(*) as cnt FROM tbl_maintenance_bill WHERE society_id = ? AND status = 'paid'");
$stmt->bind_param('i', $society_id); $stmt->execute(); $stat_paid = $stmt->get_result()->fetch_assoc()['cnt']; $stmt->close();

$stmt = $conn->prepare("SELECT COUNT(*) as cnt FROM tbl_maintenance_bill WHERE society_id = ? AND status IN ('pending','overdue')");
$stmt->bind_param('i', $society_id); $stmt->execute(); $stat_unpaid = $stmt->get_result()->fetch_assoc()['cnt']; $stmt->close();

$stmt = $conn->prepare("SELECT COALESCE(SUM(total_amount),0) as total FROM tbl_maintenance_bill WHERE society_id = ? AND status = 'paid'");
$stmt->bind_param('i', $society_id); $stmt->execute(); $stat_collected = $stmt->get_result()->fetch_assoc()['total']; $stmt->close();

$stmt = $conn->prepare("SELECT COALESCE(SUM(total_amount),0) as total FROM tbl_maintenance_bill WHERE society_id = ? AND status IN ('pending','overdue')");
$stmt->bind_param('i', $society_id); $stmt->execute(); $stat_due = $stmt->get_result()->fetch_assoc()['total']; $stmt->close();

require_once 'includes/header.php';
require_once 'includes/sidebar.php';
?>

<div class="flex items-center justify-between mb-6">
    <div>
        <h1 class="text-xl font-bold text-slate-800">Maintenance Billing</h1>
        <p class="text-sm text-slate-500 mt-0.5">Generate and track maintenance bills</p>
    </div>
    <button class="px-4 py-2 rounded-xl bg-indigo-500 text-white text-sm font-semibold hover:bg-indigo-600 shadow-lg shadow-indigo-200" onclick="document.getElementById('generateBillModal').classList.remove('hidden')">
        <i class="fa-solid fa-receipt mr-1.5"></i>Generate Bills
    </button>
</div>

<div class="grid grid-cols-2 md:grid-cols-4 gap-4 mb-6">
    <?php
    $billing_stats = [
        ['Paid Bills',    $stat_paid,                          'fa-circle-check',         'text-emerald-600', 'bg-emerald-50', 'border-emerald-200', 'hover:bg-emerald-50/60', 'hover:border-emerald-400', 'group-hover:bg-emerald-600 group-hover:text-white'],
        ['Unpaid Bills',  $stat_unpaid,                        'fa-clock',                'text-amber-600',   'bg-amber-50',   'border-amber-200',   'hover:bg-amber-50/60',   'hover:border-amber-400',   'group-hover:bg-amber-600 group-hover:text-white'],
        ['Collected',     '₹' . number_format($stat_collected),'fa-indian-rupee-sign',    'text-brand-600',   'bg-brand-50',   'border-brand-200',   'hover:bg-brand-50/60',   'hover:border-brand-400',   'group-hover:bg-brand-600 group-hover:text-white'],
        ['Pending Dues',  '₹' . number_format($stat_due),      'fa-exclamation-circle',   'text-red-600',     'bg-red-50',     'border-red-200',     'hover:bg-red-50/60',     'hover:border-red-400',     'group-hover:bg-red-600 group-hover:text-white'],
    ];
    foreach ($billing_stats as $s): ?>
    <div class="bg-white rounded-xl border <?php echo $s[5]; ?> p-4 shadow-md hover:shadow-lg hover:-translate-y-0.5 <?php echo $s[6]; ?> <?php echo $s[7]; ?> transition-all cursor-pointer block group">
        <div class="flex items-center justify-between">
            <div class="flex-1">
                <div class="text-[10px] font-bold <?php echo $s[3]; ?> uppercase tracking-wider mb-1"><?php echo $s[0]; ?></div>
                <div class="text-2xl font-black text-slate-800 tracking-tight"><?php echo $s[1]; ?></div>
            </div>
            <div class="w-10 h-10 rounded-xl <?php echo $s[4]; ?> <?php echo $s[8]; ?> flex items-center justify-center transition-all group-hover:scale-110">
                <i class="fa-solid <?php echo $s[2]; ?> text-sm <?php echo $s[3]; ?> group-hover:text-white"></i>
            </div>
        </div>
    </div>
    <?php endforeach; ?>
</div>

<div class="pb-10">
    <div class="grid grid-cols-1 lg:grid-cols-3 gap-4">
    <div class="lg:col-span-2">
        <div class="bg-white rounded-2xl border border-slate-100 overflow-hidden shadow-2xl shadow-slate-300/40 transition-all duration-300">
            <div class="flex items-center justify-between px-5 py-3.5 border-b border-slate-100 bg-slate-50/30">
                <h3 class="text-sm font-semibold text-slate-800">Bills</h3>
                <form method="GET" class="flex items-center gap-2">
                    <select name="month" class="border border-slate-200 rounded-lg px-2.5 py-1.5 text-xs outline-none focus:border-indigo-400 shadow-inner">
                        <?php for ($m = 1; $m <= 12; $m++): ?>
                            <option value="<?php echo $m; ?>" <?php echo $m == $filter_month ? 'selected' : ''; ?>>
                                <?php echo date('F', mktime(0, 0, 0, $m)); ?>
                            </option>
                        <?php endfor; ?>
                    </select>
                    <select name="year" class="border border-slate-200 rounded-lg px-2.5 py-1.5 text-xs outline-none focus:border-indigo-400 shadow-inner">
                        <?php for ($y = date('Y') - 2; $y <= date('Y') + 1; $y++): ?>
                            <option value="<?php echo $y; ?>" <?php echo $y == $filter_year ? 'selected' : ''; ?>><?php echo $y; ?></option>
                        <?php endfor; ?>
                    </select>
                    <button type="submit" class="px-2.5 py-1.5 rounded-lg bg-indigo-500 text-white text-xs hover:bg-indigo-600 shadow-md transition-all hover:scale-105"><i class="fas fa-filter"></i></button>
                </form>
            </div>
            <div class="overflow-x-auto">
                <table class="w-full">
                    <thead>
                        <tr class="border-b border-slate-100 bg-slate-50/50">
                            <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-3 text-left">Tower</th>
                            <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-3 text-left">Flat</th>
                            <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-3 text-left">Amount</th>
                            <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-3 text-left">Due Date</th>
                            <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-3 text-left">Status</th>
                            <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-3 text-left">Paid At</th>
                        </tr>
                    </thead>
                    <tbody>
                        <?php if (empty($bills)): ?>
                            <tr><td colspan="6" class="text-center text-slate-400 py-8 text-sm">No bills for this period</td></tr>
                        <?php else: ?>
                            <?php foreach ($bills as $b): ?>
                                <tr class="border-b border-slate-50 hover:bg-slate-50/50 transition-colors">
                                    <td class="px-5 py-2.5 text-sm text-slate-600"><?php echo htmlspecialchars($b['tower_name']); ?></td>
                                    <td class="px-5 py-2.5 text-sm text-slate-700 font-medium"><?php echo htmlspecialchars($b['flat_number']); ?></td>
                                    <td class="px-5 py-2.5 text-sm text-slate-700 font-medium"><?php echo formatCurrency($b['total_amount']); ?></td>
                                    <td class="px-5 py-2.5 text-sm text-slate-600"><?php echo formatDate($b['due_date']); ?></td>
                                    <td class="px-5 py-2.5 text-sm">
                                        <?php
                                        $bill_colors = ['pending' => 'bg-amber-50 text-amber-700', 'paid' => 'bg-emerald-50 text-emerald-700', 'overdue' => 'bg-red-50 text-red-700', 'partial' => 'bg-cyan-50 text-cyan-700'];
                                        $bc = $bill_colors[$b['status']] ?? 'bg-slate-100 text-slate-500';
                                        ?>
                                        <span class="inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-semibold shadow-inner <?php echo $bc; ?>"><?php echo ucfirst(str_replace('_', ' ', $b['status'])); ?></span>
                                    </td>
                                    <td class="px-5 py-2.5 text-sm text-slate-500"><?php echo $b['paid_at'] ? formatDate($b['paid_at'], 'd M Y H:i') : '-'; ?></td>
                                </tr>
                            <?php endforeach; ?>
                        <?php endif; ?>
                    </tbody>
                </table>
            </div>
            <?php if ($total_pages > 1): ?>
                <div class="px-5 py-3 border-t border-slate-100 flex justify-center gap-1 bg-slate-50/20 shadow-inner">
                    <a href="?month=<?php echo $filter_month; ?>&year=<?php echo $filter_year; ?>&page=<?php echo $page - 1; ?>" class="px-3 py-1 rounded-lg text-xs font-semibold no-underline shadow <?php echo $page <= 1 ? 'text-slate-300 bg-slate-100/50 pointer-events-none' : 'text-slate-500 bg-white hover:bg-slate-100'; ?>">Prev</a>
                    <?php for ($p = max(1, $page - 2); $p <= min($total_pages, $page + 2); $p++): ?>
                        <a href="?month=<?php echo $filter_month; ?>&year=<?php echo $filter_year; ?>&page=<?php echo $p; ?>" class="px-3 py-1 rounded-lg text-xs font-semibold no-underline shadow transition-all <?php echo $p === $page ? 'bg-indigo-500 text-white scale-105' : 'text-slate-500 bg-white hover:bg-slate-100'; ?>"><?php echo $p; ?></a>
                    <?php endfor; ?>
                    <a href="?month=<?php echo $filter_month; ?>&year=<?php echo $filter_year; ?>&page=<?php echo $page + 1; ?>" class="px-3 py-1 rounded-lg text-xs font-semibold no-underline shadow <?php echo $page >= $total_pages ? 'text-slate-300 bg-slate-100/50 pointer-events-none' : 'text-slate-500 bg-white hover:bg-slate-100'; ?>">Next</a>
                </div>
            <?php endif; ?>
        </div>
    </div>

    <div>
       <div class="bg-white rounded-2xl border border-slate-100 overflow-hidden shadow-2xl shadow-slate-300/40 transition-all duration-300">
            <div class="flex items-center justify-between px-5 py-3.5 border-b border-slate-100 bg-slate-50/30">
                <h3 class="text-sm font-semibold text-slate-800">Maintenance Heads</h3>
                <button class="px-2.5 py-1.5 rounded-lg bg-indigo-500 text-white text-xs hover:bg-indigo-600 shadow-md transition-transform hover:scale-105" onclick="document.getElementById('addHeadModal').classList.remove('hidden')">
                    <i class="fas fa-plus"></i>
                </button>
            </div>
            <div class="overflow-x-auto">
                <table class="w-full">
                    <thead>
                        <tr class="border-b border-slate-100 bg-slate-50/50">
                            <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-3 text-left">Name</th>
                            <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-3 text-left">Amount</th>
                            <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-3 text-left">Actions</th>
                        </tr>
                    </thead>
                    <tbody>
                        <?php if (empty($heads)): ?>
                            <tr><td colspan="3" class="text-center text-slate-400 py-6 text-sm">No heads</td></tr>
                        <?php else: ?>
                            <?php foreach ($heads as $h): ?>
                                <tr class="border-b border-slate-50 hover:bg-slate-50/50 transition-colors <?php echo !$h['is_active'] ? 'opacity-50' : ''; ?>">
                                    <td class="px-5 py-2.5 text-sm text-slate-700">
                                        <?php echo htmlspecialchars($h['name']); ?>
                                        <?php if (!$h['is_active']): ?><span class="text-red-500 text-xs">(Inactive)</span><?php endif; ?>
                                    </td>
                                    <td class="px-5 py-2.5 text-sm text-slate-700 font-medium"><?php echo formatCurrency($h['amount']); ?></td>
                                    <td class="px-5 py-2.5 text-sm">
                                        <div class="flex items-center gap-1">
                                            <button class="px-2 py-1 rounded-lg border border-indigo-200 text-indigo-600 text-xs hover:bg-indigo-50 hover:shadow edit-head"
                                                    data-id="<?php echo $h['id']; ?>"
                                                    data-name="<?php echo htmlspecialchars($h['name']); ?>"
                                                    data-amount="<?php echo $h['amount']; ?>"
                                                    data-frequency="<?php echo $h['frequency']; ?>"
                                                    data-active="<?php echo $h['is_active']; ?>">
                                                <i class="fas fa-edit text-[10px]"></i>
                                            </button>
                                            <form method="POST" class="inline">
                                                <input type="hidden" name="action" value="delete_head">
                                                <input type="hidden" name="head_id" value="<?php echo $h['id']; ?>">
                                                <button type="submit" class="px-2 py-1 rounded-lg border border-red-200 text-red-500 text-xs hover:bg-red-50 hover:shadow"
                                                        onclick="return confirm('Delete this head?')"><i class="fas fa-trash text-[10px]"></i></button>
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
</div>

<!-- ── Generate Bills Modal ───────────────────────────────────────────────── -->
<div class="fixed inset-0 z-[9999] flex items-center justify-center hidden modal-blur" id="generateBillModal">
    <div class="absolute inset-0 bg-slate-900/60 backdrop-blur-sm modal-overlay" onclick="this.parentElement.classList.add('hidden')"></div>
    <div class="relative bg-white rounded-3xl shadow-2xl shadow-slate-900/30 w-full max-w-md mx-4 overflow-hidden border border-white transition-all transform scale-90 modal-container">
            <form method="POST" id="generateBillForm">
                <input type="hidden" name="action" value="generate_bills">
                <div class="modal-header border-b border-slate-100 px-6 py-4 bg-slate-50/50">
                    <h5 class="text-sm font-semibold text-slate-800">Generate Monthly Bills</h5>
                    <button type="button" onclick="this.closest('[id]').classList.add('hidden')" class="text-slate-400 hover:text-slate-600 hover:rotate-90 transition-transform"><i class="fa-solid fa-xmark"></i></button>
                </div>
                <div class="modal-body p-6 space-y-4">
                    <div>
                        <label class="block text-xs font-semibold text-slate-600 mb-1.5">Month</label>
                        <select name="bill_month" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 focus:ring-2 focus:ring-indigo-500/10 shadow-inner" required>
                            <?php for ($m = 1; $m <= 12; $m++): ?>
                              <option value="<?php echo $m; ?>" <?php echo $m == $filter_month ? 'selected' : ''; ?>>
                                    <?php echo date('F', mktime(0, 0, 0, $m)); ?>
                                </option>
                            <?php endfor; ?>
                        </select>
                    </div>
                    <div>
                        <label class="block text-xs font-semibold text-slate-600 mb-1.5">Year</label>
                        <select name="bill_year" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 focus:ring-2 focus:ring-indigo-500/10 shadow-inner" required>
                            <?php for ($y = date('Y') - 1; $y <= date('Y') + 1; $y++): ?>
                             <option value="<?php echo $y; ?>" <?php echo $y == $filter_year ? 'selected' : ''; ?>><?php echo $y; ?></option>
                            <?php endfor; ?>
                        </select>
                    </div>
                    <div>
                        <label class="block text-xs font-semibold text-slate-600 mb-1.5">Due Date</label>
                        <input type="date" name="due_date" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 focus:ring-2 focus:ring-indigo-500/10 shadow-inner" required>
                    </div>
                    <div class="bg-blue-50 text-blue-700 text-xs rounded-xl p-4 border border-blue-100 shadow-inner">
                        <i class="fa-solid fa-circle-info mr-1.5"></i> Bills will be generated for all non-locked flats using active monthly maintenance heads.
                    </div>

                    <!-- ── Generating progress bar (hidden until submit) ── -->
                    <div id="generatingProgress" class="hidden">
                        <div class="flex items-center gap-2 text-indigo-600 text-xs font-semibold mb-2">
                            <svg class="animate-spin h-4 w-4 text-indigo-500" xmlns="http://www.w3.org/2000/svg" fill="none" viewBox="0 0 24 24">
                                <circle class="opacity-25" cx="12" cy="12" r="10" stroke="currentColor" stroke-width="4"></circle>
                                <path class="opacity-75" fill="currentColor" d="M4 12a8 8 0 018-8v8z"></path>
                            </svg>
                            Generating bills, please wait…
                        </div>
                        <div class="w-full bg-indigo-100 rounded-full h-1.5 overflow-hidden">
                            <div class="bg-indigo-500 h-1.5 rounded-full animate-progress-bar" style="width:0%" id="progressBarFill"></div>
                        </div>
                    </div>
                </div>
                <div class="modal-footer border-t border-slate-100 px-6 py-4 bg-slate-50/50 flex justify-end gap-3">
                    <button type="button" id="generateCancelBtn" class="px-5 py-2 rounded-xl border border-slate-200 text-slate-600 text-sm font-semibold hover:bg-slate-100 hover:shadow-inner" onclick="this.closest('[id]').classList.add('hidden')">Cancel</button>
                    <button type="submit" id="generateSubmitBtn" class="px-5 py-2 rounded-xl bg-indigo-500 text-white text-sm font-semibold hover:bg-indigo-600 shadow-lg shadow-indigo-100 hover:scale-105 transition-transform flex items-center gap-2">
                        <i class="fa-solid fa-receipt" id="generateBtnIcon"></i>
                        <span id="generateBtnText">Generate Bills</span>
                    </button>
                </div>
            </form>
    </div>
</div>

<div class="fixed inset-0 z-[9999] flex items-center justify-center hidden modal-blur" id="addHeadModal">
    <div class="absolute inset-0 bg-slate-900/60 backdrop-blur-sm modal-overlay" onclick="this.parentElement.classList.add('hidden')"></div>
    <div class="relative bg-white rounded-3xl shadow-2xl shadow-slate-900/30 w-full max-w-md mx-4 overflow-hidden border border-white transition-all transform scale-90 modal-container">
            <form method="POST">
                <input type="hidden" name="action" value="add_head">
                <div class="modal-header border-b border-slate-100 px-6 py-4 bg-slate-50/50">
                    <h5 class="text-sm font-semibold text-slate-800">Add Maintenance Head</h5>
                    <button type="button" onclick="this.closest('[id]').classList.add('hidden')" class="text-slate-400 hover:text-slate-600 hover:rotate-90 transition-transform"><i class="fa-solid fa-xmark"></i></button>
                </div>
                <div class="modal-body p-6 space-y-4">
                    <div>
                        <label class="block text-xs font-semibold text-slate-600 mb-1.5">Name</label>
                        <input type="text" name="head_name" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 focus:ring-2 focus:ring-indigo-500/10 shadow-inner" required>
                    </div>
                    <div>
                        <label class="block text-xs font-semibold text-slate-600 mb-1.5">Amount</label>
                        <input type="number" name="head_amount" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 focus:ring-2 focus:ring-indigo-500/10 shadow-inner" step="0.01" required>
                    </div>
                    <div>
                        <label class="block text-xs font-semibold text-slate-600 mb-1.5">Frequency</label>
                        <select name="frequency" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 focus:ring-2 focus:ring-indigo-500/10 shadow-inner">
                            <option value="monthly">Monthly</option>
                            <!-- <option value="quarterly">Quarterly</option> -->
                            <option value="yearly">Yearly</option>
                            <!-- <option value="one_time">One Time</option> -->
                        </select>
                    </div>
                </div>
                <div class="modal-footer border-t border-slate-100 px-6 py-4 bg-slate-50/50 flex justify-end gap-3">
                    <button type="button" class="px-5 py-2 rounded-xl border border-slate-200 text-slate-600 text-sm font-semibold hover:bg-slate-100 hover:shadow-inner" onclick="this.closest('[id]').classList.add('hidden')">Cancel</button>
                    <button type="submit" class="px-5 py-2 rounded-xl bg-indigo-500 text-white text-sm font-semibold hover:bg-indigo-600 shadow-lg shadow-indigo-100 hover:scale-105 transition-transform">Add</button>
                </div>
            </form>
    </div>
</div>

<div class="fixed inset-0 z-[9999] flex items-center justify-center hidden modal-blur" id="editHeadModal">
    <div class="absolute inset-0 bg-slate-900/60 backdrop-blur-sm modal-overlay" onclick="this.parentElement.classList.add('hidden')"></div>
    <div class="relative bg-white rounded-3xl shadow-2xl shadow-slate-900/30 w-full max-w-md mx-4 overflow-hidden border border-white transition-all transform scale-90 modal-container">
            <form method="POST">
                <input type="hidden" name="action" value="edit_head">
                <input type="hidden" name="head_id" id="edit_head_id">
                <div class="modal-header border-b border-slate-100 px-6 py-4 bg-slate-50/50">
                    <h5 class="text-sm font-semibold text-slate-800">Edit Maintenance Head</h5>
                    <button type="button" onclick="this.closest('[id]').classList.add('hidden')" class="text-slate-400 hover:text-slate-600 hover:rotate-90 transition-transform"><i class="fa-solid fa-xmark"></i></button>
                </div>
                <div class="modal-body p-6 space-y-4">
                    <div>
                        <label class="block text-xs font-semibold text-slate-600 mb-1.5">Name</label>
                        <input type="text" name="head_name" id="edit_head_name" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 focus:ring-2 focus:ring-indigo-500/10 shadow-inner" required>
                    </div>
                    <div>
                        <label class="block text-xs font-semibold text-slate-600 mb-1.5">Amount</label>
                        <input type="number" name="head_amount" id="edit_head_amount" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 focus:ring-2 focus:ring-indigo-500/10 shadow-inner" step="0.01" required>
                    </div>
                    <div>
                        <label class="block text-xs font-semibold text-slate-600 mb-1.5">Frequency</label>
                        <select name="frequency" id="edit_head_frequency" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 focus:ring-2 focus:ring-indigo-500/10 shadow-inner">
                            <option value="monthly">Monthly</option>
                            <option value="quarterly">Quarterly</option>
                            <option value="yearly">Yearly</option>
                            <option value="one_time">One Time</option>
                        </select>
                    </div>
                    <div class="flex items-center gap-2.5 bg-slate-50 p-3 rounded-xl border border-slate-100 shadow-inner">
                        <input type="checkbox" name="is_active" id="edit_head_active" class="h-4 w-4 rounded border-slate-300 text-indigo-500 focus:ring-indigo-500" value="1">
                        <label for="edit_head_active" class="text-sm font-medium text-slate-700">Active (Include this head in bill generation)</label>
                    </div>
                </div>
                <div class="modal-footer border-t border-slate-100 px-6 py-4 bg-slate-50/50 flex justify-end gap-3">
                    <button type="button" class="px-5 py-2 rounded-xl border border-slate-200 text-slate-600 text-sm font-semibold hover:bg-slate-100 hover:shadow-inner" onclick="this.closest('[id]').classList.add('hidden')">Cancel</button>
                    <button type="submit" class="px-5 py-2 rounded-xl bg-indigo-500 text-white text-sm font-semibold hover:bg-indigo-600 shadow-lg shadow-indigo-100 hover:scale-105 transition-transform">Save Changes</button>
                </div>
            </form>
    </div>
</div>
<div class="fixed bottom-0 left-0 w-full h-6 bg-gradient-to-t from-slate-300/40 to-transparent pointer-events-none z-40"></div>

<style>
/* Smooth animated progress bar */
@keyframes progressFill {
    0%   { width: 0%; }
    20%  { width: 30%; }
    50%  { width: 60%; }
    80%  { width: 85%; }
    95%  { width: 92%; }
}
.animate-progress-bar {
    animation: progressFill 8s ease-in-out forwards;
}
</style>

<?php require_once 'includes/footer.php'; ?>
<script>
$(document).ready(function() {
    // ── Edit head modal population ────────────────────────────────────────
    $('.edit-head').on('click', function() {
        $('#edit_head_id').val($(this).data('id'));
        $('#edit_head_name').val($(this).data('name'));
        $('#edit_head_amount').val($(this).data('amount'));
        $('#edit_head_frequency').val($(this).data('frequency'));
        if ($(this).data('active') == 1) {
            $('#edit_head_active').prop('checked', true);
        } else {
            $('#edit_head_active').prop('checked', false);
        }
        $('#editHeadModal').removeClass('hidden');
    });

    // ── Generate Bills: show loading state on submit ──────────────────────
    $('#generateBillForm').on('submit', function() {
        var $btn     = $('#generateSubmitBtn');
        var $cancel  = $('#generateCancelBtn');
        var $icon    = $('#generateBtnIcon');
        var $text    = $('#generateBtnText');
        var $prog    = $('#generatingProgress');

        // Disable button & show spinner icon
        $btn.prop('disabled', true)
            .removeClass('hover:bg-indigo-600 hover:scale-105')
            .addClass('opacity-80 cursor-not-allowed');

        $icon.removeClass('fa-receipt').addClass('fa-spinner fa-spin');
        $text.text('Generating…');

        // Disable cancel so user cannot close mid-flight
        $cancel.prop('disabled', true).addClass('opacity-50 cursor-not-allowed');

        // Show animated progress bar
        $prog.removeClass('hidden');

        // Allow form to submit normally (page will redirect when done)
        return true;
    });
});
</script>