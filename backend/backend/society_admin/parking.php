<?php
require_once 'includes/auth_check.php';
require_once __DIR__ . '/../include/dbconfig.php';
require_once __DIR__ . '/../include/helpers.php';

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $action = $_POST['action'] ?? '';

    if ($action === 'add_slot') {
        $slot_number = trim($_POST['slot_number'] ?? '');
        $slot_type = $_POST['slot_type'] ?? 'covered';
        $floor = trim($_POST['floor'] ?? '');
        $location = trim($_POST['location'] ?? '');
        if ($slot_number !== '') {
            $stmt = $conn->prepare(
                "INSERT INTO tbl_parking_slot (society_id, slot_number, slot_type, floor, location, status)
                 VALUES (?, ?, ?, ?, ?, 'available')"
            );
            $stmt->bind_param('issss', $society_id, $slot_number, $slot_type, $floor, $location);
            if ($stmt->execute()) {
                $_SESSION['flash_success'] = "Parking slot $slot_number added.";
            } else {
                $_SESSION['flash_error'] = 'Failed to add slot. Number may already exist.';
            }
            $stmt->close();
        }
    } elseif ($action === 'assign') {
        $slot_id = intval($_POST['slot_id'] ?? 0);
        $flat_id = intval($_POST['flat_id'] ?? 0);
        if ($slot_id > 0 && $flat_id > 0) {
            $stmt = $conn->prepare(
                "UPDATE tbl_parking_slot SET assigned_flat_id = ?, status = 'assigned'
                 WHERE id = ? AND society_id = ?"
            );
            $stmt->bind_param('iii', $flat_id, $slot_id, $society_id);
            $stmt->execute();
            $stmt->close();
            $_SESSION['flash_success'] = 'Slot assigned to flat.';
        }
    } elseif ($action === 'unassign') {
        $slot_id = intval($_POST['slot_id'] ?? 0);
        if ($slot_id > 0) {
            $stmt = $conn->prepare(
                "UPDATE tbl_parking_slot SET assigned_flat_id = NULL, status = 'available'
                 WHERE id = ? AND society_id = ?"
            );
            $stmt->bind_param('ii', $slot_id, $society_id);
            $stmt->execute();
            $stmt->close();
            $_SESSION['flash_success'] = 'Slot unassigned.';
        }
    } elseif ($action === 'delete_slot') {
        $slot_id = intval($_POST['slot_id'] ?? 0);
        if ($slot_id > 0) {
            $stmt = $conn->prepare(
                "DELETE FROM tbl_parking_slot WHERE id = ? AND society_id = ? AND assigned_flat_id IS NULL"
            );
            $stmt->bind_param('ii', $slot_id, $society_id);
            $stmt->execute();
            if ($stmt->affected_rows > 0) {
                $_SESSION['flash_success'] = 'Slot deleted.';
            } else {
                $_SESSION['flash_error'] = 'Cannot delete assigned slot. Unassign first.';
            }
            $stmt->close();
        }
    }

    header('Location: parking');
    exit;
}

// Get all parking slots with assigned flat info
$stmt = $conn->prepare(
    "SELECT ps.*, f.flat_number, t.name AS tower_name
     FROM tbl_parking_slot ps
     LEFT JOIN tbl_flat f ON ps.assigned_flat_id = f.id
     LEFT JOIN tbl_tower t ON f.tower_id = t.id
     WHERE ps.society_id = ?
     ORDER BY ps.slot_number"
);
$stmt->bind_param('i', $society_id);
$stmt->execute();
$slots = $stmt->get_result()->fetch_all(MYSQLI_ASSOC);
$stmt->close();

// Get all flats for assignment dropdown
$stmt = $conn->prepare(
    "SELECT f.id, f.flat_number, t.name AS tower_name
     FROM tbl_flat f
     JOIN tbl_tower t ON f.tower_id = t.id
     WHERE t.society_id = ?
     ORDER BY t.name, f.flat_number"
);
$stmt->bind_param('i', $society_id);
$stmt->execute();
$flats = $stmt->get_result()->fetch_all(MYSQLI_ASSOC);
$stmt->close();

// Get recent violations
$stmt = $conn->prepare(
    "SELECT pv.*, ps.slot_number, u.name AS reported_by_name
     FROM tbl_parking_violation pv
     LEFT JOIN tbl_parking_slot ps ON pv.slot_id = ps.id
     LEFT JOIN tbl_user u ON pv.reported_by = u.id
     WHERE pv.society_id = ?
     ORDER BY pv.created_at DESC
     LIMIT 20"
);
$stmt->bind_param('i', $society_id);
$stmt->execute();
$violations = $stmt->get_result()->fetch_all(MYSQLI_ASSOC);
$stmt->close();

// Stats
$total_slots = count($slots);
$assigned_count = count(array_filter($slots, fn($s) => $s['assigned_flat_id'] !== null));
$available_count = $total_slots - $assigned_count;

// Violation count
$stmt = $conn->prepare("SELECT COUNT(*) as cnt FROM tbl_parking_violation WHERE society_id = ? AND status IN ('open','pending')");
$stmt->bind_param('i', $society_id); $stmt->execute(); $stat_violations = $stmt->get_result()->fetch_assoc()['cnt']; $stmt->close();

require_once 'includes/header.php';
require_once 'includes/sidebar.php';
?>

<div class="flex items-center justify-between mb-6">
    <div>
        <h1 class="text-xl font-bold text-slate-800">Parking Management</h1>
        <p class="text-sm text-slate-500 mt-0.5">Manage parking slots and violations</p>
    </div>
    <button class="px-4 py-2 rounded-xl bg-indigo-500 text-white text-sm font-semibold hover:bg-indigo-600" onclick="document.getElementById('addSlotModal').classList.remove('hidden')">
        <i class="fa-solid fa-plus mr-1.5"></i>Add Slot
    </button>
</div>

<!-- Stats -->
<div class="grid grid-cols-2 md:grid-cols-4 gap-4 mb-6">
    <div class="bg-white rounded-xl border border-slate-100 p-4">
        <div class="flex items-center justify-between">
            <div>
                <div class="text-[10px] font-semibold text-slate-400 uppercase tracking-wide">Total Slots</div>
                <div class="text-2xl font-extrabold text-slate-800 mt-1"><?php echo $total_slots; ?></div>
            </div>
            <div class="w-9 h-9 rounded-xl bg-indigo-50 flex items-center justify-center">
                <i class="fa-solid fa-square-parking text-sm text-indigo-600"></i>
            </div>
        </div>
    </div>
    <div class="bg-white rounded-xl border border-slate-100 p-4">
        <div class="flex items-center justify-between">
            <div>
                <div class="text-[10px] font-semibold text-slate-400 uppercase tracking-wide">Assigned</div>
                <div class="text-2xl font-extrabold text-slate-800 mt-1"><?php echo $assigned_count; ?></div>
            </div>
            <div class="w-9 h-9 rounded-xl bg-emerald-50 flex items-center justify-center">
                <i class="fa-solid fa-car text-sm text-emerald-600"></i>
            </div>
        </div>
    </div>
    <div class="bg-white rounded-xl border border-slate-100 p-4">
        <div class="flex items-center justify-between">
            <div>
                <div class="text-[10px] font-semibold text-slate-400 uppercase tracking-wide">Available</div>
                <div class="text-2xl font-extrabold text-slate-800 mt-1"><?php echo $available_count; ?></div>
            </div>
            <div class="w-9 h-9 rounded-xl bg-blue-50 flex items-center justify-center">
                <i class="fa-solid fa-car-side text-sm text-blue-600"></i>
            </div>
        </div>
    </div>
    <div class="bg-white rounded-xl border border-slate-100 p-4">
        <div class="flex items-center justify-between">
            <div>
                <div class="text-[10px] font-semibold text-slate-400 uppercase tracking-wide">Violations</div>
                <div class="text-2xl font-extrabold text-slate-800 mt-1"><?php echo $stat_violations; ?></div>
            </div>
            <div class="w-9 h-9 rounded-xl bg-red-50 flex items-center justify-center">
                <i class="fa-solid fa-triangle-exclamation text-sm text-red-600"></i>
            </div>
        </div>
    </div>
</div>

<!-- Content -->
<div class="space-y-4">
<style>.hide-scrollbar::-webkit-scrollbar{display:none;}.hide-scrollbar{-ms-overflow-style:none;scrollbar-width:none;}</style>

<!-- Slots Table -->
<div class="bg-white rounded-xl border border-slate-100 overflow-hidden">
    <div class="px-5 py-3.5 border-b border-slate-100 flex items-center justify-between">
        <h3 class="text-sm font-semibold text-slate-800"><i class="fa-solid fa-car mr-2 text-indigo-400"></i>Parking Slots</h3>
        <span class="text-xs text-slate-400"><?php echo $total_slots; ?> total</span>
    </div>
    <div class="overflow-x-auto hide-scrollbar">
        <table class="w-full">
            <thead>
                <tr class="border-b border-slate-100">
                    <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Slot #</th>
                    <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Type</th>
                    <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Floor</th>
                    <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Location</th>
                    <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Status</th>
                    <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Assigned To</th>
                    <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Actions</th>
                </tr>
            </thead>
            <tbody>
                <?php if (empty($slots)): ?>
                    <tr><td colspan="7" class="text-center text-slate-400 py-8 text-sm">No parking slots configured. Click "Add Slot" to create one.</td></tr>
                <?php else: ?>
                    <?php foreach ($slots as $slot): ?>
                        <tr class="border-b border-slate-50 hover:bg-slate-50/50">
                            <td class="px-5 py-2.5 text-sm text-slate-700 font-medium"><?php echo htmlspecialchars($slot['slot_number']); ?></td>
                            <td class="px-5 py-2.5 text-sm"><span class="inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-semibold bg-slate-100 text-slate-500"><?php echo ucfirst($slot['slot_type']); ?></span></td>
                            <td class="px-5 py-2.5 text-sm text-slate-500"><?php echo htmlspecialchars($slot['floor'] ?? '-'); ?></td>
                            <td class="px-5 py-2.5 text-sm text-slate-500"><?php echo htmlspecialchars($slot['location'] ?? '-'); ?></td>
                            <td class="px-5 py-2.5 text-sm">
                                <?php if ($slot['assigned_flat_id']): ?>
                                    <span class="inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-semibold bg-emerald-50 text-emerald-700">Assigned</span>
                                <?php else: ?>
                                    <span class="inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-semibold bg-amber-50 text-amber-700">Available</span>
                                <?php endif; ?>
                            </td>
                            <td class="px-5 py-2.5 text-sm">
                                <?php if ($slot['assigned_flat_id']): ?>
                                    <span class="text-slate-700 font-medium"><?php echo htmlspecialchars($slot['tower_name'] . ' - ' . $slot['flat_number']); ?></span>
                                    <form method="POST" class="inline ml-2">
                                        <input type="hidden" name="action" value="unassign">
                                        <input type="hidden" name="slot_id" value="<?php echo $slot['id']; ?>">
                                        <button type="submit" class="px-2 py-1 rounded-lg border border-red-200 text-red-500 text-xs hover:bg-red-50" onclick="return confirm('Unassign this slot?')">
                                            <i class="fas fa-times"></i>
                                        </button>
                                    </form>
                                <?php else: ?>
                                    <form method="POST" class="flex gap-1 items-center">
                                        <input type="hidden" name="action" value="assign">
                                        <input type="hidden" name="slot_id" value="<?php echo $slot['id']; ?>">
                                        <select name="flat_id" class="border border-slate-200 rounded-lg px-2 py-1 text-xs outline-none focus:border-indigo-400 max-w-[180px]" required>
                                            <option value="">Select Flat...</option>
                                            <?php foreach ($flats as $f): ?>
                                                <option value="<?php echo $f['id']; ?>"><?php echo htmlspecialchars($f['tower_name'] . ' - ' . $f['flat_number']); ?></option>
                                            <?php endforeach; ?>
                                        </select>
                                        <button type="submit" class="px-2 py-1 rounded-lg bg-indigo-500 text-white text-xs hover:bg-indigo-600"><i class="fas fa-link"></i></button>
                                    </form>
                                <?php endif; ?>
                            </td>
                            <td class="px-5 py-2.5 text-sm">
                                <?php if (!$slot['assigned_flat_id']): ?>
                                    <form method="POST" class="inline">
                                        <input type="hidden" name="action" value="delete_slot">
                                        <input type="hidden" name="slot_id" value="<?php echo $slot['id']; ?>">
                                        <button type="submit" class="px-2 py-1 rounded-lg border border-red-200 text-red-500 text-xs hover:bg-red-50" onclick="return confirm('Delete this slot?')">
                                            <i class="fas fa-trash"></i>
                                        </button>
                                    </form>
                                <?php else: ?>
                                    <span class="text-slate-300">-</span>
                                <?php endif; ?>
                            </td>
                        </tr>
                    <?php endforeach; ?>
                <?php endif; ?>
            </tbody>
        </table>
    </div>
</div>

<!-- Recent Violations (right column) -->
<div class="bg-white rounded-xl border border-slate-100 overflow-hidden">
    <div class="px-5 py-3.5 border-b border-slate-100">
        <h3 class="text-sm font-semibold text-slate-800"><i class="fas fa-exclamation-triangle mr-2 text-amber-500"></i>Recent Violations</h3>
    </div>
    <div class="overflow-x-auto hide-scrollbar">
        <table class="w-full">
            <thead>
                <tr class="border-b border-slate-100">
                    <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Vehicle</th>
                    <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Slot</th>
                    <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Type</th>
                    <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Description</th>
                    <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Reported By</th>
                    <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Status</th>
                    <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Date</th>
                </tr>
            </thead>
            <tbody>
                <?php if (empty($violations)): ?>
                    <tr><td colspan="7" class="text-center text-slate-400 py-8 text-sm">No violations reported</td></tr>
                <?php else: ?>
                    <?php foreach ($violations as $v): ?>
                        <tr class="border-b border-slate-50 hover:bg-slate-50/50">
                            <td class="px-5 py-2.5 text-sm text-slate-700 font-medium"><?php echo htmlspecialchars($v['vehicle_number']); ?></td>
                            <td class="px-5 py-2.5 text-sm text-slate-500"><?php echo htmlspecialchars($v['slot_number'] ?? '-'); ?></td>
                            <td class="px-5 py-2.5 text-sm"><span class="inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-semibold bg-red-50 text-red-700"><?php echo ucfirst(str_replace('_', ' ', $v['violation_type'])); ?></span></td>
                            <td class="px-5 py-2.5 text-sm text-slate-500"><?php echo htmlspecialchars(substr($v['description'] ?? '', 0, 60)); ?></td>
                            <td class="px-5 py-2.5 text-sm text-slate-600"><?php echo htmlspecialchars($v['reported_by_name'] ?? 'Unknown'); ?></td>
                            <td class="px-5 py-2.5 text-sm">
                                <?php
                                $vio_colors = ['open' => 'bg-blue-50 text-blue-700', 'resolved' => 'bg-emerald-50 text-emerald-700', 'pending' => 'bg-amber-50 text-amber-700'];
                                $vic = $vio_colors[$v['status']] ?? 'bg-slate-100 text-slate-500';
                                ?>
                                <span class="inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-semibold <?php echo $vic; ?>"><?php echo ucfirst($v['status']); ?></span>
                            </td>
                            <td class="px-5 py-2.5 text-sm text-slate-500"><?php echo formatDate($v['created_at']); ?></td>
                        </tr>
                    <?php endforeach; ?>
                <?php endif; ?>
            </tbody>
        </table>
    </div>
</div>
</div><!-- /content -->

<!-- Add Slot Modal -->
<div class="fixed inset-0 z-[9999] flex items-center justify-center hidden" id="addSlotModal">
    <div class="absolute inset-0 bg-slate-900/50 backdrop-blur-sm" onclick="this.parentElement.classList.add('hidden')"></div>
    <div class="relative bg-white rounded-2xl shadow-2xl w-full max-w-md mx-4">
            <form method="POST">
                <input type="hidden" name="action" value="add_slot">
                <div class="modal-header border-b border-slate-100 px-5 py-3.5">
                    <h5 class="text-sm font-semibold text-slate-800">Add Parking Slot</h5>
                    <button type="button" onclick="this.closest('[id]').classList.add('hidden')" class="text-slate-400 hover:text-slate-600"><i class="fa-solid fa-xmark"></i></button>
                </div>
                <div class="modal-body p-5 space-y-4">
                    <div>
                        <label class="block text-xs font-semibold text-slate-600 mb-1">Slot Number</label>
                        <input type="text" name="slot_number" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 focus:ring-2 focus:ring-indigo-500/10" placeholder="e.g. A-01, B-12" required>
                    </div>
                    <div>
                        <label class="block text-xs font-semibold text-slate-600 mb-1">Type</label>
                        <select name="slot_type" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 focus:ring-2 focus:ring-indigo-500/10">
                            <option value="covered">Covered</option>
                            <option value="open">Open</option>
                            <option value="basement">Basement</option>
                            <option value="visitor">Visitor</option>
                        </select>
                    </div>
                    <div>
                        <label class="block text-xs font-semibold text-slate-600 mb-1">Floor / Level</label>
                        <input type="text" name="floor" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 focus:ring-2 focus:ring-indigo-500/10" placeholder="e.g. B1, G, 1">
                    </div>
                    <div>
                        <label class="block text-xs font-semibold text-slate-600 mb-1">Location</label>
                        <input type="text" name="location" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 focus:ring-2 focus:ring-indigo-500/10" placeholder="e.g. Near Tower A entrance">
                    </div>
                </div>
                <div class="modal-footer border-t border-slate-100 px-5 py-3">
                    <button type="button" class="px-4 py-2 rounded-xl border border-slate-200 text-slate-600 text-sm font-semibold hover:bg-slate-50" onclick="this.closest('[id]').classList.add('hidden')">Cancel</button>
                    <button type="submit" class="px-4 py-2 rounded-xl bg-indigo-500 text-white text-sm font-semibold hover:bg-indigo-600">Add Slot</button>
                </div>
            </form>
    </div>
</div>

<?php require_once 'includes/footer.php'; ?>
