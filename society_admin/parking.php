<?php
require_once 'includes/auth_check.php';
require_once __DIR__ . '/../include/dbconfig.php';
require_once __DIR__ . '/../include/helpers.php';

$current_page = 'parking.php';

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $action = $_POST['action'] ?? '';

    if ($action === 'add_slot') {
        $slot_number = '#' . ltrim(trim($_POST['slot_number'] ?? ''), '#');
        $slot_type = $_POST['slot_type'] ?? 'covered';
        $location = trim($_POST['location'] ?? '');
        $assigned_flat_id = !empty($_POST['assigned_flat_id']) ? intval($_POST['assigned_flat_id']) : null;

        if ($slot_number !== '#') {
            $check_slot = $conn->prepare("SELECT id FROM tbl_parking_slot WHERE slot_number = ? AND society_id = ?");
            $check_slot->bind_param('si', $slot_number, $society_id);
            $check_slot->execute();
            if ($check_slot->get_result()->num_rows > 0) {
                $_SESSION['flash_error'] = "Slot number $slot_number already exists.";
            } else {
                if ($assigned_flat_id) {
                    $check_flat = $conn->prepare("SELECT slot_number FROM tbl_parking_slot WHERE assigned_flat_id = ? AND society_id = ?");
                    $check_flat->bind_param('ii', $assigned_flat_id, $society_id);
                    $check_flat->execute();
                    $flat_res = $check_flat->get_result();
                    if ($flat_res->num_rows > 0) {
                        $existing = $flat_res->fetch_assoc();
                        $_SESSION['flash_error'] = "This flat already has Slot: " . $existing['slot_number'];
                        header("Location: $current_page");
                        exit;
                    }
                    $check_flat->close();
                }

                $status = $assigned_flat_id ? 'assigned' : 'available';
                $stmt = $conn->prepare(
                    "INSERT INTO tbl_parking_slot (society_id, slot_number, slot_type, location, status, assigned_flat_id)
                     VALUES (?, ?, ?, ?, ?, ?)"
                );
                $stmt->bind_param('issssi', $society_id, $slot_number, $slot_type, $location, $status, $assigned_flat_id);
                if ($stmt->execute()) {
                    $_SESSION['flash_success'] = "Parking slot $slot_number added.";
                } else {
                    $_SESSION['flash_error'] = 'Failed to add slot.';
                }
                $stmt->close();
            }
            $check_slot->close();
        }
    } elseif ($action === 'edit_slot') {
        $slot_id = intval($_POST['slot_id'] ?? 0);
        $slot_number = '#' . ltrim(trim($_POST['slot_number'] ?? ''), '#');
        $slot_type = $_POST['slot_type'] ?? 'covered';
        $location = trim($_POST['location'] ?? '');

        if ($slot_id > 0) {
            $stmt = $conn->prepare(
                "UPDATE tbl_parking_slot SET slot_number = ?, slot_type = ?, location = ? 
                 WHERE id = ? AND society_id = ?"
            );
            $stmt->bind_param('sssii', $slot_number, $slot_type, $location, $slot_id, $society_id);
            if ($stmt->execute()) {
                $_SESSION['flash_success'] = "Slot updated.";
            }
            $stmt->close();
        }
    } elseif ($action === 'assign') {
        $slot_id = intval($_POST['slot_id'] ?? 0);
        $flat_id = intval($_POST['flat_id'] ?? 0);
        if ($slot_id > 0 && $flat_id > 0) {
            $check_stmt = $conn->prepare("SELECT slot_number FROM tbl_parking_slot WHERE assigned_flat_id = ? AND society_id = ?");
            $check_stmt->bind_param('ii', $flat_id, $society_id);
            $check_stmt->execute();
            $res = $check_stmt->get_result();
            if ($res->num_rows > 0) {
                $row = $res->fetch_assoc();
                $_SESSION['flash_error'] = "This flat is already assigned to Slot: " . $row['slot_number'];
            } else {
                $stmt = $conn->prepare("UPDATE tbl_parking_slot SET assigned_flat_id = ?, status = 'assigned' WHERE id = ? AND society_id = ?");
                $stmt->bind_param('iii', $flat_id, $slot_id, $society_id);
                $stmt->execute();
                $_SESSION['flash_success'] = 'Slot assigned successfully.';
                $stmt->close();
            }
            $check_stmt->close();
        }
    } elseif ($action === 'delete_slot') {
        $slot_id = intval($_POST['slot_id'] ?? 0);
        if ($slot_id > 0) {
            $stmt = $conn->prepare("DELETE FROM tbl_parking_slot WHERE id = ? AND society_id = ?");
            $stmt->bind_param('ii', $slot_id, $society_id);
            $stmt->execute();
            if ($stmt->affected_rows > 0) {
                $_SESSION['flash_success'] = 'Slot deleted.';
            }
            $stmt->close();
        }
    }
    header("Location: $current_page");
    exit;
}

// Queries ordered ASC
$stmt = $conn->prepare("SELECT ps.*, f.flat_number, t.name AS tower_name FROM tbl_parking_slot ps LEFT JOIN tbl_flat f ON ps.assigned_flat_id = f.id LEFT JOIN tbl_tower t ON f.tower_id = t.id WHERE ps.society_id = ? ORDER BY CAST(ps.slot_number AS UNSIGNED) ASC");
$stmt->bind_param('i', $society_id); $stmt->execute(); $slots = $stmt->get_result()->fetch_all(MYSQLI_ASSOC); $stmt->close();

$stmt = $conn->prepare("
    SELECT f.id, f.flat_number, t.name AS tower_name
    FROM tbl_flat f
    JOIN tbl_tower t ON f.tower_id = t.id
    LEFT JOIN tbl_parking_slot ps 
        ON ps.assigned_flat_id = f.id 
        AND ps.society_id = t.society_id
    WHERE t.society_id = ?
      AND ps.id IS NULL
    ORDER BY t.name ASC, f.flat_number ASC
");
$stmt->bind_param('i', $society_id); $stmt->execute(); $flats = $stmt->get_result()->fetch_all(MYSQLI_ASSOC); $stmt->close();

// Fetch towers for the dropdown
$stmt = $conn->prepare("SELECT id, name FROM tbl_tower WHERE society_id = ? ORDER BY name ASC");
$stmt->bind_param('i', $society_id); $stmt->execute(); $towers = $stmt->get_result()->fetch_all(MYSQLI_ASSOC); $stmt->close();

// Group flats by tower_id for JS
$stmt = $conn->prepare("
    SELECT f.id, f.flat_number, f.tower_id, t.name AS tower_name
    FROM tbl_flat f
    JOIN tbl_tower t ON f.tower_id = t.id
    LEFT JOIN tbl_parking_slot ps 
        ON ps.assigned_flat_id = f.id 
        AND ps.society_id = t.society_id
    WHERE t.society_id = ?
      AND ps.id IS NULL
    ORDER BY f.flat_number ASC
");
$stmt->bind_param('i', $society_id); $stmt->execute(); $flats_grouped_raw = $stmt->get_result()->fetch_all(MYSQLI_ASSOC); $stmt->close();

$flats_by_tower = [];
foreach ($flats_grouped_raw as $f) {
    $flats_by_tower[$f['tower_id']][] = ['id' => $f['id'], 'flat_number' => $f['flat_number']];
}

$total_slots = count($slots);
$assigned_count = count(array_filter($slots, fn($s) => $s['assigned_flat_id'] !== null));
$available_count = $total_slots - $assigned_count;

$stmt = $conn->prepare("SELECT COUNT(*) as cnt FROM tbl_parking_violation WHERE society_id = ? AND status IN ('open','pending')");
$stmt->bind_param('i', $society_id); $stmt->execute(); $stat_violations = $stmt->get_result()->fetch_assoc()['cnt']; $stmt->close();

require_once 'includes/header.php';
require_once 'includes/sidebar.php';
?>

<div class="flex items-center justify-between mb-6">
    <div>
        <h1 class="text-xl font-bold text-slate-800">Parking Management</h1>
        <p class="text-sm text-slate-500 mt-0.5">Manage parking slots and assignments</p>
    </div>
    <button class="px-4 py-2 rounded-xl bg-indigo-500 text-white text-sm font-semibold hover:bg-indigo-600 shadow-lg shadow-indigo-100" onclick="openAddModal()">
        <i class="fa-solid fa-plus mr-1.5"></i>Add Slot
    </button>
</div>

<div class="grid grid-cols-2 md:grid-cols-4 gap-4 mb-6">
    <?php
    $parking_stats = [
        ['Total Slots',  $total_slots,      'fa-square-parking',      'text-indigo-600',  'bg-indigo-50',  'all',        'border-indigo-200',  'hover:bg-indigo-50/60',  'hover:border-indigo-400',  'group-hover:bg-indigo-600 group-hover:text-white'],
        ['Assigned',     $assigned_count,   'fa-car',                  'text-emerald-600', 'bg-emerald-50', 'assigned',   'border-emerald-200', 'hover:bg-emerald-50/60', 'hover:border-emerald-400', 'group-hover:bg-emerald-600 group-hover:text-white'],
        ['Available',    $available_count,  'fa-car-side',            'text-blue-600',    'bg-blue-50',    'available',  'border-blue-200',    'hover:bg-blue-50/60',    'hover:border-blue-400',    'group-hover:bg-blue-600 group-hover:text-white'],
        ['Violations',   $stat_violations,  'fa-triangle-exclamation','text-red-600',     'bg-red-50',     'violations', 'border-red-200',      'hover:bg-red-50/60',      'hover:border-red-400',      'group-hover:bg-red-600 group-hover:text-white'],
    ];
    foreach ($parking_stats as $s): ?>
   <div data-filter-card="<?php echo $s[5]; ?>"
         class="bg-white rounded-xl border <?php echo $s[6]; ?> p-4 shadow-md hover:shadow-2xl hover:-translate-y-1 <?php echo $s[7]; ?> <?php echo $s[8]; ?> transition-all duration-300 cursor-pointer block group"
         style="box-shadow: 0 10px 15px -3px rgba(0, 0, 0, 0.1), 0 4px 6px -2px rgba(0, 0, 0, 0.05);">
        <div class="flex items-center justify-between">
            <div class="flex-1">
                <div class="text-[10px] font-bold <?php echo $s[3]; ?> uppercase tracking-wider mb-1"><?php echo $s[0]; ?></div>
                <div class="text-2xl font-black text-slate-800 tracking-tight"><?php echo $s[1]; ?></div>
            </div>
            <div class="w-10 h-10 rounded-xl <?php echo $s[4]; ?> <?php echo $s[9]; ?> flex items-center justify-center transition-all group-hover:scale-110">
                <i class="fa-solid <?php echo $s[2]; ?> text-sm <?php echo $s[3]; ?> group-hover:text-white"></i>
            </div>
        </div>
    </div>
    <?php endforeach; ?>
</div>

<div class="space-y-4">
<style>
    .hide-scrollbar::-webkit-scrollbar{display:none;}
    .hide-scrollbar{-ms-overflow-style:none;scrollbar-width:none;}
    .slot-row-hidden { display: none !important; }
    .screenshot-shadow {
        box-shadow: 0 25px 50px -12px rgba(0, 0, 0, 0.15), 0 15px 15px -10px rgba(0, 0, 0, 0.08) !important;
    }
</style>

<div id="slots-section" class="bg-white rounded-xl border border-slate-100 overflow-hidden screenshot-shadow">
    <div class="px-5 py-3.5 border-b border-slate-100 flex items-center justify-between">
      <h3 id="slotHeading" class="text-sm font-semibold text-slate-800 flex items-center gap-2">
        <button id="backBtn" onclick="resetFilter()" 
            class="hidden text-slate-600 hover:text-indigo-500">
            <i class="fa-solid fa-arrow-left"></i>
        </button>
        <span id="slotTitleText">Parking Slots</span>
      </h3>
    </div>
    <div class="overflow-x-auto hide-scrollbar">
        <table class="w-full">
            <thead>
                <tr class="border-b border-slate-100">
                    <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Slot</th>
                    <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Type</th>
                    <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Location</th>
                    <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Status</th>
                    <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Assigned To</th>
                    <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-center">Actions</th>
                </tr>
            </thead>
            <tbody id="slots-tbody">
                <?php if (empty($slots)): ?>
                    <tr><td colspan="6" class="text-center text-slate-400 py-8 text-sm">No parking slots configured.</td></tr>
                <?php else: ?>
                    <?php 
                    $row_index = 0;
                    foreach ($slots as $slot): 
                        $row_index++;
                        $initial_visibility_class = '';
                    ?>
                        <tr class="border-b border-slate-50 hover:bg-slate-50/50 slot-row <?php echo $initial_visibility_class; ?>"
                            data-slot-status="<?php echo $slot['assigned_flat_id'] ? 'assigned' : 'available'; ?>">
                            <td class="px-5 py-2.5 text-sm text-slate-700 font-medium"><?php echo htmlspecialchars($slot['slot_number']); ?></td>
                            <td class="px-5 py-2.5 text-sm"><span class="inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-semibold bg-slate-100 text-slate-500"><?php echo ucfirst($slot['slot_type']); ?></span></td>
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
                                <?php else: ?>
                                    <form method="POST" class="flex gap-1 items-center" id="assign_form_<?php echo $slot['id']; ?>">
                                        <input type="hidden" name="action" value="assign">
                                        <input type="hidden" name="slot_id" value="<?php echo $slot['id']; ?>">
                                        <select name="flat_id" class="border border-slate-200 rounded-lg px-2 py-1 text-xs outline-none focus:border-indigo-400 w-full" required>
                                            <option value="">Select Flat...</option>
                                            <?php foreach ($flats as $f): ?>
                                                <option value="<?php echo $f['id']; ?>"><?php echo htmlspecialchars($f['tower_name'] . ' - ' . $f['flat_number']); ?></option>
                                            <?php endforeach; ?>
                                        </select>
                                    </form>
                                <?php endif; ?>
                            </td>
                            <td class="px-5 py-2.5 text-sm">
                                <div class="flex justify-center items-center gap-2">
                                    <?php if ($slot['assigned_flat_id']): ?>
                                        <button type="button" onclick='openEditModal(<?php echo json_encode($slot); ?>)' class="px-2 py-1 rounded-lg border border-blue-200 text-blue-500 text-xs hover:bg-blue-50 transition-colors">
                                            <i class="fas fa-edit"></i>
                                        </button>
                                    <?php else: ?>
                                        <button type="submit" form="assign_form_<?php echo $slot['id']; ?>" class="px-2 py-1 rounded-lg bg-indigo-500 text-white text-xs hover:bg-indigo-600 shadow-sm transition-all">
                                            <i class="fas fa-link"></i>
                                        </button>
                                    <?php endif; ?>
                                    
                                    <form method="POST" class="inline">
                                        <input type="hidden" name="action" value="delete_slot">
                                        <input type="hidden" name="slot_id" value="<?php echo $slot['id']; ?>">
                                        <button type="submit" class="px-2 py-1 rounded-lg border border-red-200 text-red-500 text-xs hover:bg-red-50 transition-colors" onclick="return confirm('Delete this slot?')">
                                            <i class="fas fa-trash"></i>
                                        </button>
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

<!-- Add / Edit Slot Modal -->
<div class="fixed inset-0 z-[9999] flex items-center justify-center hidden" id="addSlotModal">
    <div class="absolute inset-0 bg-slate-900/50 backdrop-blur-sm" onclick="closeModal()"></div>
    <div class="relative bg-white rounded-2xl shadow-[0_35px_60px_-15px_rgba(0,0,0,0.3)] w-full max-w-md mx-4 border border-slate-100 overflow-hidden">
        <form method="POST" id="slotForm">
            <input type="hidden" name="action" id="formAction" value="add_slot">
            <input type="hidden" name="slot_id" id="editSlotId" value="">
            <div class="modal-header border-b border-slate-100 px-5 py-3.5 flex justify-between items-center bg-slate-50/50">
                <h5 class="text-sm font-semibold text-slate-800" id="modalTitle">Add Parking Slot</h5>
                <button type="button" onclick="closeModal()" class="text-slate-400 hover:text-slate-600 transition-colors"><i class="fa-solid fa-xmark"></i></button>
            </div>
            <div class="modal-body p-5 space-y-4">

                <!-- Slot Number with # prefix -->
                <div>
                    <label class="block text-xs font-semibold text-slate-600 mb-1">Slot Number</label>
                    <div class="flex items-center border border-slate-200 rounded-xl overflow-hidden focus-within:border-indigo-400 transition-all">
                        <span class="px-3 py-2.5 bg-slate-50 text-slate-400 text-sm font-semibold border-r border-slate-200">#</span>
                        <input type="text" name="slot_number" id="slot_number"
                               class="flex-1 px-3 py-2.5 text-sm outline-none bg-white"
                               placeholder="e.g. 101" required>
                    </div>
                </div>

                <!-- Tower + Flat selection (only shown when adding) -->
                <div id="assign_selection_div">
                    <div class="mb-3">
                        <label class="block text-xs font-semibold text-slate-600 mb-1">Select Tower <span class="text-slate-400 font-normal">(Optional)</span></label>
                        <select id="tower_select" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 transition-all" onchange="populateFlats(this.value)">
                            <option value="">-- Select Tower --</option>
                            <?php foreach ($towers as $tower): ?>
                                <option value="<?php echo $tower['id']; ?>"><?php echo htmlspecialchars($tower['name']); ?></option>
                            <?php endforeach; ?>
                        </select>
                    </div>
                    <div id="flat_select_wrapper" class="hidden">
                        <label class="block text-xs font-semibold text-slate-600 mb-1">Assign to Flat <span class="text-slate-400 font-normal">(Optional)</span></label>
                        <select name="assigned_flat_id" id="assigned_flat_id" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 transition-all">
                            <option value="">-- No Assignment --</option>
                        </select>
                    </div>
                </div>

                <div>
                    <label class="block text-xs font-semibold text-slate-600 mb-1">Type</label>
                    <select name="slot_type" id="slot_type" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 transition-all">
                        <option value="covered">Covered</option>
                        <option value="open">Open</option>
                        <option value="basement">Basement</option>
                        <option value="visitor">Visitor</option>
                    </select>
                </div>
                <div>
                    <label class="block text-xs font-semibold text-slate-600 mb-1">Location</label>
                    <input type="text" name="location" id="location" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400">
                </div>
            </div>
            <div class="modal-footer border-t border-slate-100 px-5 py-3 flex justify-end gap-2 bg-slate-50/50">
                <button type="button" class="px-4 py-2 rounded-xl border border-slate-200 text-slate-600 text-sm font-semibold hover:bg-white transition-colors" onclick="closeModal()">Cancel</button>
                <button type="submit" id="submitBtn" class="px-4 py-2 rounded-xl bg-indigo-500 text-white text-sm font-semibold hover:bg-indigo-600 shadow-md shadow-indigo-100 transition-all">Add Slot</button>
            </div>
        </form>
    </div>
</div>

<script>
// Flats grouped by tower — passed from PHP
const flatsByTower = <?php echo json_encode($flats_by_tower); ?>;

function populateFlats(towerId) {
    const flatSelectWrapper = document.getElementById('flat_select_wrapper');
    const flatSelect = document.getElementById('assigned_flat_id');

    flatSelect.innerHTML = '<option value="">-- No Assignment --</option>';

    if (!towerId || !flatsByTower[towerId]) {
        flatSelectWrapper.classList.add('hidden');
        return;
    }

    const flats = flatsByTower[towerId];
    if (flats.length === 0) {
        flatSelectWrapper.classList.add('hidden');
        return;
    }

    flats.forEach(function(flat) {
        const opt = document.createElement('option');
        opt.value = flat.id;
        opt.textContent = flat.flat_number;
        flatSelect.appendChild(opt);
    });

    flatSelectWrapper.classList.remove('hidden');
}

let currentFilter = 'all';

function filterView(filter) {
    currentFilter = filter;
    highlightCard(filter);

    const slotRows = document.querySelectorAll('.slot-row');
    const backBtn = document.getElementById('backBtn');

    let title = 'Parking Slots';
    if (filter === 'assigned') title = 'Assigned Slots';
    else if (filter === 'available') title = 'Available Slots';
    else if (filter === 'violations') title = 'Parking Violations';

    document.getElementById('slotTitleText').innerText = title;

    backBtn.classList.remove('hidden');

    if (filter === 'all') {
        slotRows.forEach(row => {
            row.style.display = '';
            row.classList.remove('slot-row-hidden');
        });
    } else {
        slotRows.forEach(row => {
            const status = row.dataset.slotStatus;
            row.style.display = (status === filter) ? '' : 'none';
        });
    }
}

function highlightCard(filter) {
    document.querySelectorAll('[data-filter-card]').forEach(card => {
        card.classList.remove('screenshot-shadow', 'bg-slate-50/80', 'scale-[1.02]');
        card.classList.add('shadow-md');
    });

    const active = document.querySelector(`[data-filter-card="${filter}"]`);
    if (active) {
        active.classList.remove('shadow-md');
        active.classList.add('screenshot-shadow', 'bg-slate-50/80', 'scale-[1.02]');
    }
}

function openAddModal() {
    document.getElementById('modalTitle').innerText = 'Add Parking Slot';
    document.getElementById('formAction').value = 'add_slot';
    document.getElementById('slotForm').reset();

    // Reset tower & flat dropdowns
    document.getElementById('tower_select').value = '';
    document.getElementById('assigned_flat_id').innerHTML = '<option value="">-- No Assignment --</option>';
    document.getElementById('flat_select_wrapper').classList.add('hidden');

    document.getElementById('assign_selection_div').style.display = 'block';
    document.getElementById('submitBtn').innerText = 'Add Slot';
    document.getElementById('addSlotModal').classList.remove('hidden');
}

function openEditModal(slot) {
    document.getElementById('modalTitle').innerText = 'Edit Parking Slot';
    document.getElementById('formAction').value = 'edit_slot';
    document.getElementById('editSlotId').value = slot.id;
    // Strip leading # so the prefix span handles it visually
    document.getElementById('slot_number').value = slot.slot_number.replace(/^#/, '');
    document.getElementById('slot_type').value = slot.slot_type;
    document.getElementById('location').value = slot.location;
    document.getElementById('assign_selection_div').style.display = 'none';
    document.getElementById('submitBtn').innerText = 'Update Slot';
    document.getElementById('addSlotModal').classList.remove('hidden');
}

function closeModal() {
    document.getElementById('addSlotModal').classList.add('hidden');
}

document.addEventListener('DOMContentLoaded', function () {
    const cards = document.querySelectorAll('[data-filter-card]');
    const slotRows = document.querySelectorAll('.slot-row');

    cards.forEach(card => {
        card.addEventListener('click', function () {
            const filter = this.getAttribute('data-filter-card');
            filterView(filter);
        });
    });

   slotRows.forEach(row => {
    row.style.display = '';
});
});

function resetFilter() {
    const slotRows = document.querySelectorAll('.slot-row');
    const backBtn = document.getElementById('backBtn');
    document.getElementById('slotTitleText').innerText = 'Parking Slots';
    backBtn.classList.add('hidden');

    document.querySelectorAll('[data-filter-card]').forEach(card => {
        card.classList.remove('screenshot-shadow', 'bg-slate-50/80', 'scale-[1.02]');
        card.classList.add('shadow-md');
    });

    slotRows.forEach(row => {
    row.style.display = '';
    row.classList.remove('slot-row-hidden');
});
}
document.addEventListener('submit', function(e) {
    const form = e.target;
    const actionInput = form.querySelector('input[name="action"]');
    if (!actionInput) return;

    const action = actionInput.value;

    if (action === 'add_slot' || action === 'edit_slot') {
        const btn = document.getElementById('submitBtn');
        if (btn) {
            btn.disabled = true;
            btn.innerText = action === 'add_slot' ? 'Adding...' : 'Updating...';
            btn.classList.add('opacity-70', 'cursor-not-allowed');
        }
    }

    if (action === 'assign') {
        const btn = document.querySelector(`button[form="${form.id}"]`);
        if (btn) {
            btn.disabled = true;
            btn.innerHTML = 'Assigning...';
            btn.classList.add('opacity-70', 'cursor-not-allowed');
        }
    }
});
</script>
