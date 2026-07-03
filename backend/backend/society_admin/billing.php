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
        $due_date = $_POST['due_date'] ?? '';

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
                        $stmt->bind_param('iiiisd', $society_id, $flat['flat_id'], $bill_month, $bill_year, $total_amount, $due_date);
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
            $stmt->close();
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

    header('Location: billing?' . http_build_query($_GET));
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
    <button class="px-4 py-2 rounded-xl bg-indigo-500 text-white text-sm font-semibold hover:bg-indigo-600" onclick="document.getElementById('generateBillModal').classList.remove('hidden')">
        <i class="fa-solid fa-receipt mr-1.5"></i>Generate Bills
    </button>
</div>

<!-- Stats -->
<div class="grid grid-cols-2 md:grid-cols-4 gap-4 mb-6">
    <div class="bg-white rounded-xl border border-slate-100 p-4">
        <div class="flex items-center justify-between">
            <div>
                <div class="text-[10px] font-semibold text-slate-400 uppercase tracking-wide">Paid Bills</div>
                <div class="text-2xl font-extrabold text-slate-800 mt-1"><?php echo $stat_paid; ?></div>
            </div>
            <div class="w-9 h-9 rounded-xl bg-emerald-50 flex items-center justify-center">
                <i class="fa-solid fa-circle-check text-sm text-emerald-600"></i>
            </div>
        </div>
    </div>
    <div class="bg-white rounded-xl border border-slate-100 p-4">
        <div class="flex items-center justify-between">
            <div>
                <div class="text-[10px] font-semibold text-slate-400 uppercase tracking-wide">Unpaid Bills</div>
                <div class="text-2xl font-extrabold text-slate-800 mt-1"><?php echo $stat_unpaid; ?></div>
            </div>
            <div class="w-9 h-9 rounded-xl bg-amber-50 flex items-center justify-center">
                <i class="fa-solid fa-clock text-sm text-amber-600"></i>
            </div>
        </div>
    </div>
    <div class="bg-white rounded-xl border border-slate-100 p-4">
        <div class="flex items-center justify-between">
            <div>
                <div class="text-[10px] font-semibold text-slate-400 uppercase tracking-wide">Collected</div>
                <div class="text-2xl font-extrabold text-slate-800 mt-1"><?php echo '₹' . number_format($stat_collected); ?></div>
            </div>
            <div class="w-9 h-9 rounded-xl bg-emerald-50 flex items-center justify-center">
                <i class="fa-solid fa-indian-rupee-sign text-sm text-emerald-600"></i>
            </div>
        </div>
    </div>
    <div class="bg-white rounded-xl border border-slate-100 p-4">
        <div class="flex items-center justify-between">
            <div>
                <div class="text-[10px] font-semibold text-slate-400 uppercase tracking-wide">Pending Dues</div>
                <div class="text-2xl font-extrabold text-slate-800 mt-1"><?php echo '₹' . number_format($stat_due); ?></div>
            </div>
            <div class="w-9 h-9 rounded-xl bg-red-50 flex items-center justify-center">
                <i class="fa-solid fa-exclamation-circle text-sm text-red-600"></i>
            </div>
        </div>
    </div>
</div>

<div class="grid grid-cols-1 lg:grid-cols-3 gap-4">
    <div class="lg:col-span-2">
        <div class="bg-white rounded-xl border border-slate-100 overflow-hidden">
            <div class="flex items-center justify-between px-5 py-3.5 border-b border-slate-100">
                <h3 class="text-sm font-semibold text-slate-800">Bills</h3>
                <form method="GET" class="flex items-center gap-2">
                    <select name="month" class="border border-slate-200 rounded-lg px-2.5 py-1.5 text-xs outline-none focus:border-indigo-400">
                        <?php for ($m = 1; $m <= 12; $m++): ?>
                            <option value="<?php echo $m; ?>" <?php echo $m == $filter_month ? 'selected' : ''; ?>>
                                <?php echo date('F', mktime(0, 0, 0, $m)); ?>
                            </option>
                        <?php endfor; ?>
                    </select>
                    <select name="year" class="border border-slate-200 rounded-lg px-2.5 py-1.5 text-xs outline-none focus:border-indigo-400">
                        <?php for ($y = date('Y') - 2; $y <= date('Y') + 1; $y++): ?>
                            <option value="<?php echo $y; ?>" <?php echo $y == $filter_year ? 'selected' : ''; ?>><?php echo $y; ?></option>
                        <?php endfor; ?>
                    </select>
                    <button type="submit" class="px-2.5 py-1.5 rounded-lg bg-indigo-500 text-white text-xs hover:bg-indigo-600"><i class="fas fa-filter"></i></button>
                </form>
            </div>
            <div class="overflow-x-auto">
                <table class="w-full">
                    <thead>
                        <tr class="border-b border-slate-100">
                            <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Tower</th>
                            <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Flat</th>
                            <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Amount</th>
                            <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Due Date</th>
                            <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Status</th>
                            <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Paid At</th>
                        </tr>
                    </thead>
                    <tbody>
                        <?php if (empty($bills)): ?>
                            <tr><td colspan="6" class="text-center text-slate-400 py-8 text-sm">No bills for this period</td></tr>
                        <?php else: ?>
                            <?php foreach ($bills as $b): ?>
                                <tr class="border-b border-slate-50 hover:bg-slate-50/50">
                                    <td class="px-5 py-2.5 text-sm text-slate-600"><?php echo htmlspecialchars($b['tower_name']); ?></td>
                                    <td class="px-5 py-2.5 text-sm text-slate-700 font-medium"><?php echo htmlspecialchars($b['flat_number']); ?></td>
                                    <td class="px-5 py-2.5 text-sm text-slate-700 font-medium"><?php echo formatCurrency($b['total_amount']); ?></td>
                                    <td class="px-5 py-2.5 text-sm text-slate-600"><?php echo formatDate($b['due_date']); ?></td>
                                    <td class="px-5 py-2.5 text-sm">
                                        <?php
                                        $bill_colors = ['pending' => 'bg-amber-50 text-amber-700', 'paid' => 'bg-emerald-50 text-emerald-700', 'overdue' => 'bg-red-50 text-red-700', 'partial' => 'bg-cyan-50 text-cyan-700'];
                                        $bc = $bill_colors[$b['status']] ?? 'bg-slate-100 text-slate-500';
                                        ?>
                                        <span class="inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-semibold <?php echo $bc; ?>"><?php echo ucfirst(str_replace('_', ' ', $b['status'])); ?></span>
                                    </td>
                                    <td class="px-5 py-2.5 text-sm text-slate-500"><?php echo $b['paid_at'] ? formatDate($b['paid_at'], 'd M Y H:i') : '-'; ?></td>
                                </tr>
                            <?php endforeach; ?>
                        <?php endif; ?>
                    </tbody>
                </table>
            </div>
            <?php if ($total_pages > 1): ?>
                <div class="px-5 py-3 border-t border-slate-100 flex justify-center gap-1">
                    <a href="?month=<?php echo $filter_month; ?>&year=<?php echo $filter_year; ?>&page=<?php echo $page - 1; ?>" class="px-2.5 py-1 rounded-lg text-xs font-semibold no-underline <?php echo $page <= 1 ? 'text-slate-300 pointer-events-none' : 'text-slate-500 hover:bg-slate-100'; ?>">Prev</a>
                    <?php for ($p = max(1, $page - 2); $p <= min($total_pages, $page + 2); $p++): ?>
                        <a href="?month=<?php echo $filter_month; ?>&year=<?php echo $filter_year; ?>&page=<?php echo $p; ?>" class="px-2.5 py-1 rounded-lg text-xs font-semibold no-underline <?php echo $p === $page ? 'bg-indigo-500 text-white' : 'text-slate-500 hover:bg-slate-100'; ?>"><?php echo $p; ?></a>
                    <?php endfor; ?>
                    <a href="?month=<?php echo $filter_month; ?>&year=<?php echo $filter_year; ?>&page=<?php echo $page + 1; ?>" class="px-2.5 py-1 rounded-lg text-xs font-semibold no-underline <?php echo $page >= $total_pages ? 'text-slate-300 pointer-events-none' : 'text-slate-500 hover:bg-slate-100'; ?>">Next</a>
                </div>
            <?php endif; ?>
        </div>
    </div>
    <div>
        <div class="bg-white rounded-xl border border-slate-100 overflow-hidden">
            <div class="flex items-center justify-between px-5 py-3.5 border-b border-slate-100">
                <h3 class="text-sm font-semibold text-slate-800">Maintenance Heads</h3>
                <button class="px-2.5 py-1.5 rounded-lg bg-indigo-500 text-white text-xs hover:bg-indigo-600" onclick="document.getElementById('addHeadModal').classList.remove('hidden')">
                    <i class="fas fa-plus"></i>
                </button>
            </div>
            <div class="overflow-x-auto">
                <table class="w-full">
                    <thead>
                        <tr class="border-b border-slate-100">
                            <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Name</th>
                            <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Amount</th>
                            <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Actions</th>
                        </tr>
                    </thead>
                    <tbody>
                        <?php if (empty($heads)): ?>
                            <tr><td colspan="3" class="text-center text-slate-400 py-6 text-sm">No heads</td></tr>
                        <?php else: ?>
                            <?php foreach ($heads as $h): ?>
                                <tr class="border-b border-slate-50 hover:bg-slate-50/50 <?php echo !$h['is_active'] ? 'opacity-50' : ''; ?>">
                                    <td class="px-5 py-2.5 text-sm text-slate-700">
                                        <?php echo htmlspecialchars($h['name']); ?>
                                        <?php if (!$h['is_active']): ?><span class="text-red-500 text-xs">(Inactive)</span><?php endif; ?>
                                    </td>
                                    <td class="px-5 py-2.5 text-sm text-slate-700 font-medium"><?php echo formatCurrency($h['amount']); ?></td>
                                    <td class="px-5 py-2.5 text-sm">
                                        <div class="flex items-center gap-1">
                                            <button class="px-2 py-1 rounded-lg border border-indigo-200 text-indigo-600 text-xs hover:bg-indigo-50 edit-head"
                                                    data-id="<?php echo $h['id']; ?>"
                                                    data-name="<?php echo htmlspecialchars($h['name']); ?>"
                                                    data-amount="<?php echo $h['amount']; ?>"
                                                    data-frequency="<?php echo $h['frequency']; ?>"
                                                    data-active="<?php echo $h['is_active']; ?>">
                                                <i class="fas fa-edit"></i>
                                            </button>
                                            <form method="POST" class="inline">
                                                <input type="hidden" name="action" value="delete_head">
                                                <input type="hidden" name="head_id" value="<?php echo $h['id']; ?>">
                                                <button type="submit" class="px-2 py-1 rounded-lg border border-red-200 text-red-500 text-xs hover:bg-red-50"
                                                        onclick="return confirm('Delete this head?')"><i class="fas fa-trash"></i></button>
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

<!-- Generate Bill Modal -->
<div class="fixed inset-0 z-[9999] flex items-center justify-center hidden" id="generateBillModal">
    <div class="absolute inset-0 bg-slate-900/50 backdrop-blur-sm" onclick="this.parentElement.classList.add('hidden')"></div>
    <div class="relative bg-white rounded-2xl shadow-2xl w-full max-w-md mx-4">
            <form method="POST">
                <input type="hidden" name="action" value="generate_bills">
                <div class="modal-header border-b border-slate-100 px-5 py-3.5">
                    <h5 class="text-sm font-semibold text-slate-800">Generate Monthly Bills</h5>
                    <button type="button" onclick="this.closest('[id]').classList.add('hidden')" class="text-slate-400 hover:text-slate-600"><i class="fa-solid fa-xmark"></i></button>
                </div>
                <div class="modal-body p-5 space-y-4">
                    <div>
                        <label class="block text-xs font-semibold text-slate-600 mb-1">Month</label>
                        <select name="bill_month" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 focus:ring-2 focus:ring-indigo-500/10" required>
                            <?php for ($m = 1; $m <= 12; $m++): ?>
                                <option value="<?php echo $m; ?>" <?php echo $m == date('n') ? 'selected' : ''; ?>>
                                    <?php echo date('F', mktime(0, 0, 0, $m)); ?>
                                </option>
                            <?php endfor; ?>
                        </select>
                    </div>
                    <div>
                        <label class="block text-xs font-semibold text-slate-600 mb-1">Year</label>
                        <select name="bill_year" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 focus:ring-2 focus:ring-indigo-500/10" required>
                            <?php for ($y = date('Y') - 1; $y <= date('Y') + 1; $y++): ?>
                                <option value="<?php echo $y; ?>" <?php echo $y == date('Y') ? 'selected' : ''; ?>><?php echo $y; ?></option>
                            <?php endfor; ?>
                        </select>
                    </div>
                    <div>
                        <label class="block text-xs font-semibold text-slate-600 mb-1">Due Date</label>
                        <input type="date" name="due_date" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 focus:ring-2 focus:ring-indigo-500/10" required>
                    </div>
                    <div class="bg-blue-50 text-blue-700 text-xs rounded-lg p-3">
                        Bills will be generated for all non-locked flats using active monthly maintenance heads.
                    </div>
                </div>
                <div class="modal-footer border-t border-slate-100 px-5 py-3">
                    <button type="button" class="px-4 py-2 rounded-xl border border-slate-200 text-slate-600 text-sm font-semibold hover:bg-slate-50" onclick="this.closest('[id]').classList.add('hidden')">Cancel</button>
                    <button type="submit" class="px-4 py-2 rounded-xl bg-indigo-500 text-white text-sm font-semibold hover:bg-indigo-600">Generate Bills</button>
                </div>
            </form>
    </div>
</div>

<!-- Add Head Modal -->
<div class="fixed inset-0 z-[9999] flex items-center justify-center hidden" id="addHeadModal">
    <div class="absolute inset-0 bg-slate-900/50 backdrop-blur-sm" onclick="this.parentElement.classList.add('hidden')"></div>
    <div class="relative bg-white rounded-2xl shadow-2xl w-full max-w-md mx-4">
            <form method="POST">
                <input type="hidden" name="action" value="add_head">
                <div class="modal-header border-b border-slate-100 px-5 py-3.5">
                    <h5 class="text-sm font-semibold text-slate-800">Add Maintenance Head</h5>
                    <button type="button" onclick="this.closest('[id]').classList.add('hidden')" class="text-slate-400 hover:text-slate-600"><i class="fa-solid fa-xmark"></i></button>
                </div>
                <div class="modal-body p-5 space-y-4">
                    <div>
                        <label class="block text-xs font-semibold text-slate-600 mb-1">Name</label>
                        <input type="text" name="head_name" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 focus:ring-2 focus:ring-indigo-500/10" required>
                    </div>
                    <div>
                        <label class="block text-xs font-semibold text-slate-600 mb-1">Amount</label>
                        <input type="number" name="head_amount" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 focus:ring-2 focus:ring-indigo-500/10" step="0.01" required>
                    </div>
                    <div>
                        <label class="block text-xs font-semibold text-slate-600 mb-1">Frequency</label>
                        <select name="frequency" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 focus:ring-2 focus:ring-indigo-500/10">
                            <option value="monthly">Monthly</option>
                            <option value="quarterly">Quarterly</option>
                            <option value="yearly">Yearly</option>
                            <option value="one_time">One Time</option>
                        </select>
                    </div>
                </div>
                <div class="modal-footer border-t border-slate-100 px-5 py-3">
                    <button type="button" class="px-4 py-2 rounded-xl border border-slate-200 text-slate-600 text-sm font-semibold hover:bg-slate-50" onclick="this.closest('[id]').classList.add('hidden')">Cancel</button>
                    <button type="submit" class="px-4 py-2 rounded-xl bg-indigo-500 text-white text-sm font-semibold hover:bg-indigo-600">Add</button>
                </div>
            </form>
    </div>
</div>

<!-- Edit Head Modal -->
<div class="fixed inset-0 z-[9999] flex items-center justify-center hidden" id="editHeadModal">
    <div class="absolute inset-0 bg-slate-900/50 backdrop-blur-sm" onclick="this.parentElement.classList.add('hidden')"></div>
    <div class="relative bg-white rounded-2xl shadow-2xl w-full max-w-md mx-4">
            <form method="POST">
                <input type="hidden" name="action" value="edit_head">
                <input type="hidden" name="head_id" id="edit_head_id">
                <div class="modal-header border-b border-slate-100 px-5 py-3.5">
                    <h5 class="text-sm font-semibold text-slate-800">Edit Maintenance Head</h5>
                    <button type="button" onclick="this.closest('[id]').classList.add('hidden')" class="text-slate-400 hover:text-slate-600"><i class="fa-solid fa-xmark"></i></button>
                </div>
                <div class="modal-body p-5 space-y-4">
                    <div>
                        <label class="block text-xs font-semibold text-slate-600 mb-1">Name</label>
                        <input type="text" name="head_name" id="edit_head_name" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 focus:ring-2 focus:ring-indigo-500/10" required>
                    </div>
                    <div>
                        <label class="block text-xs font-semibold text-slate-600 mb-1">Amount</label>
                        <input type="number" name="head_amount" id="edit_head_amount" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 focus:ring-2 focus:ring-indigo-500/10" step="0.01" required>
                    </div>
                    <div>
                        <label class="block text-xs font-semibold text-slate-600 mb-1">Frequency</label>
                        <select name="frequency" id="edit_head_frequency" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 focus:ring-2 focus:ring-indigo-500/10">
                            <option value="monthly">Monthly</option>
                            <option value="quarterly">Quarterly</option>
                            <option value="yearly">Yearly</option>
                            <option value="one_time">One Time</option>
                        </select>
                    </div>
                    <div class="flex items-center gap-2">
                        <input type="checkbox" name="is_active" id="edit_head_active" class="rounded border-slate-300 text-indigo-500 focus:ring-indigo-500" value="1">
                        <label for="edit_head_active" class="text-sm text-slate-600">Active</label>
                    </div>
                </div>
                <div class="modal-footer border-t border-slate-100 px-5 py-3">
                    <button type="button" class="px-4 py-2 rounded-xl border border-slate-200 text-slate-600 text-sm font-semibold hover:bg-slate-50" onclick="this.closest('[id]').classList.add('hidden')">Cancel</button>
                    <button type="submit" class="px-4 py-2 rounded-xl bg-indigo-500 text-white text-sm font-semibold hover:bg-indigo-600">Save Changes</button>
                </div>
            </form>
    </div>
</div>

<?php require_once 'includes/footer.php'; ?>
<script>
$(document).ready(function() {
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
});
</script>
