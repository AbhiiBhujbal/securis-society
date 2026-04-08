<?php
require_once 'includes/auth_check.php';
require_once __DIR__ . '/../include/dbconfig.php';
require_once __DIR__ . '/../include/helpers.php';

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $action = $_POST['action'] ?? '';

    if ($action === 'add_facility') {
        $name = trim($_POST['fac_name'] ?? '');
        $description = trim($_POST['fac_description'] ?? '');
        $capacity = intval($_POST['fac_capacity'] ?? 0);
        if ($name !== '') {
            $stmt = $conn->prepare(
                "INSERT INTO tbl_facility (society_id, name, description, capacity)
                 VALUES (?, ?, ?, ?)"
            );
            $stmt->bind_param('issi', $society_id, $name, $description, $capacity);
            $stmt->execute();
            $stmt->close();
            $_SESSION['flash_success'] = 'Facility added.';
        }
    } elseif ($action === 'edit_facility') {
        $fac_id = intval($_POST['fac_id'] ?? 0);
        $name = trim($_POST['fac_name'] ?? '');
        $description = trim($_POST['fac_description'] ?? '');
        $capacity = intval($_POST['fac_capacity'] ?? 0);
        $is_active = isset($_POST['is_active']) ? 1 : 0;
        if ($fac_id > 0 && $name !== '') {
            $stmt = $conn->prepare(
                "UPDATE tbl_facility SET name = ?, description = ?, capacity = ?, is_active = ? WHERE id = ? AND society_id = ?"
            );
            $stmt->bind_param('ssiiii', $name, $description, $capacity, $is_active, $fac_id, $society_id);
            $stmt->execute();
            $stmt->close();
            $_SESSION['flash_success'] = 'Facility updated.';
        }
    } elseif ($action === 'delete_facility') {
        $fac_id = intval($_POST['fac_id'] ?? 0);
        if ($fac_id > 0) {
            $stmt = $conn->prepare("DELETE FROM tbl_facility WHERE id = ? AND society_id = ?");
            $stmt->bind_param('ii', $fac_id, $society_id);
            $stmt->execute();
            $stmt->close();
            $_SESSION['flash_success'] = 'Facility deleted.';
        }
    } elseif ($action === 'approve_booking' || $action === 'reject_booking') {
        $booking_id = intval($_POST['booking_id'] ?? 0);
        $new_status = ($action === 'approve_booking') ? 'approved' : 'rejected';
        if ($booking_id > 0) {
            $stmt = $conn->prepare(
                "UPDATE tbl_facility_booking SET status = ?, approved_by = ?
                 WHERE id = ? AND facility_id IN (SELECT id FROM tbl_facility WHERE society_id = ?)"
            );
            $stmt->bind_param('siii', $new_status, $admin_id, $booking_id, $society_id);
            $stmt->execute();
            $stmt->close();
            $_SESSION['flash_success'] = 'Booking ' . $new_status . '.';
        }
    }

    header('Location: facilities');
    exit;
}

// Get facilities
$stmt = $conn->prepare("SELECT * FROM tbl_facility WHERE society_id = ? ORDER BY name");
$stmt->bind_param('i', $society_id);
$stmt->execute();
$facilities = $stmt->get_result()->fetch_all(MYSQLI_ASSOC);
$stmt->close();

// Get bookings
$page = max(1, intval($_GET['page'] ?? 1));
$per_page = 15;
$offset = ($page - 1) * $per_page;

$stmt = $conn->prepare(
    "SELECT fb.*, fac.name as facility_name, u.name as resident_name, f.flat_number, tw.name as tower_name
     FROM tbl_facility_booking fb
     JOIN tbl_facility fac ON fb.facility_id = fac.id
     JOIN tbl_resident r ON fb.resident_id = r.id
     JOIN tbl_user u ON r.user_id = u.id
     JOIN tbl_flat f ON r.flat_id = f.id
     JOIN tbl_tower tw ON f.tower_id = tw.id
     WHERE fac.society_id = ?
     ORDER BY fb.booking_date DESC, fb.start_time DESC
     LIMIT ? OFFSET ?"
);
$stmt->bind_param('iii', $society_id, $per_page, $offset);
$stmt->execute();
$bookings = $stmt->get_result()->fetch_all(MYSQLI_ASSOC);
$stmt->close();

$stmt = $conn->prepare(
    "SELECT COUNT(*) as cnt FROM tbl_facility_booking fb
     JOIN tbl_facility fac ON fb.facility_id = fac.id
     WHERE fac.society_id = ?"
);
$stmt->bind_param('i', $society_id);
$stmt->execute();
$total_bookings = $stmt->get_result()->fetch_assoc()['cnt'];
$stmt->close();
$total_pages = max(1, ceil($total_bookings / $per_page));

// Stats for facilities page
$stmt = $conn->prepare("SELECT COUNT(*) as cnt FROM tbl_facility WHERE society_id = ?");
$stmt->bind_param('i', $society_id); $stmt->execute(); $stat_facilities = $stmt->get_result()->fetch_assoc()['cnt']; $stmt->close();

$stmt = $conn->prepare("SELECT COUNT(*) as cnt FROM tbl_facility_booking fb JOIN tbl_facility fac ON fb.facility_id = fac.id WHERE fac.society_id = ? AND fb.status = 'pending'");
$stmt->bind_param('i', $society_id); $stmt->execute(); $stat_pending_bookings = $stmt->get_result()->fetch_assoc()['cnt']; $stmt->close();

$stmt = $conn->prepare("SELECT COUNT(*) as cnt FROM tbl_facility_booking fb JOIN tbl_facility fac ON fb.facility_id = fac.id WHERE fac.society_id = ? AND fb.status = 'approved'");
$stmt->bind_param('i', $society_id); $stmt->execute(); $stat_approved_bookings = $stmt->get_result()->fetch_assoc()['cnt']; $stmt->close();

$stmt = $conn->prepare("SELECT COUNT(*) as cnt FROM tbl_facility_booking fb JOIN tbl_facility fac ON fb.facility_id = fac.id WHERE fac.society_id = ? AND DATE(fb.booking_date) = CURDATE()");
$stmt->bind_param('i', $society_id); $stmt->execute(); $stat_today_bookings = $stmt->get_result()->fetch_assoc()['cnt']; $stmt->close();

require_once 'includes/header.php';
require_once 'includes/sidebar.php';
?>

<div class="flex items-center justify-between mb-6">
    <div>
        <h1 class="text-xl font-bold text-slate-800">Facilities</h1>
        <p class="text-sm text-slate-500 mt-0.5">Manage amenities and bookings</p>
    </div>
    <button class="px-4 py-2 rounded-xl bg-indigo-500 text-white text-sm font-semibold hover:bg-indigo-600" onclick="document.getElementById('addFacilityModal').classList.remove('hidden')">
        <i class="fa-solid fa-plus mr-1.5"></i>Add Facility
    </button>
</div>

<!-- Stats -->
<div class="grid grid-cols-2 md:grid-cols-4 gap-4 mb-6">
    <div class="bg-white rounded-xl border border-slate-100 p-4">
        <div class="flex items-center justify-between">
            <div>
                <div class="text-[10px] font-semibold text-slate-400 uppercase tracking-wide">Total Facilities</div>
                <div class="text-2xl font-extrabold text-slate-800 mt-1"><?php echo $stat_facilities; ?></div>
            </div>
            <div class="w-9 h-9 rounded-xl bg-indigo-50 flex items-center justify-center">
                <i class="fa-solid fa-building-columns text-sm text-indigo-600"></i>
            </div>
        </div>
    </div>
    <div class="bg-white rounded-xl border border-slate-100 p-4">
        <div class="flex items-center justify-between">
            <div>
                <div class="text-[10px] font-semibold text-slate-400 uppercase tracking-wide">Pending Bookings</div>
                <div class="text-2xl font-extrabold text-slate-800 mt-1"><?php echo $stat_pending_bookings; ?></div>
            </div>
            <div class="w-9 h-9 rounded-xl bg-amber-50 flex items-center justify-center">
                <i class="fa-solid fa-clock text-sm text-amber-600"></i>
            </div>
        </div>
    </div>
    <div class="bg-white rounded-xl border border-slate-100 p-4">
        <div class="flex items-center justify-between">
            <div>
                <div class="text-[10px] font-semibold text-slate-400 uppercase tracking-wide">Approved</div>
                <div class="text-2xl font-extrabold text-slate-800 mt-1"><?php echo $stat_approved_bookings; ?></div>
            </div>
            <div class="w-9 h-9 rounded-xl bg-emerald-50 flex items-center justify-center">
                <i class="fa-solid fa-circle-check text-sm text-emerald-600"></i>
            </div>
        </div>
    </div>
    <div class="bg-white rounded-xl border border-slate-100 p-4">
        <div class="flex items-center justify-between">
            <div>
                <div class="text-[10px] font-semibold text-slate-400 uppercase tracking-wide">Today's Bookings</div>
                <div class="text-2xl font-extrabold text-slate-800 mt-1"><?php echo $stat_today_bookings; ?></div>
            </div>
            <div class="w-9 h-9 rounded-xl bg-blue-50 flex items-center justify-center">
                <i class="fa-solid fa-calendar-day text-sm text-blue-600"></i>
            </div>
        </div>
    </div>
</div>

<div class="grid grid-cols-1 md:grid-cols-3 lg:grid-cols-4 gap-4 mb-6">
    <?php foreach ($facilities as $fac): ?>
        <div class="bg-white rounded-xl border border-slate-100 overflow-hidden <?php echo !$fac['is_active'] ? 'opacity-60' : ''; ?>">
            <div class="p-4">
                <div class="flex items-start justify-between mb-2">
                    <h3 class="text-sm font-semibold text-slate-800"><?php echo htmlspecialchars($fac['name']); ?></h3>
                    <?php if (!$fac['is_active']): ?>
                        <span class="inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-semibold bg-slate-100 text-slate-500">Inactive</span>
                    <?php endif; ?>
                </div>
                <?php if ($fac['description']): ?>
                    <p class="text-xs text-slate-400 mb-2 line-clamp-2"><?php echo htmlspecialchars($fac['description']); ?></p>
                <?php endif; ?>
                <?php if ($fac['capacity'] > 0): ?>
                    <p class="text-xs text-slate-400 mb-2"><i class="fas fa-users mr-1"></i>Capacity: <?php echo $fac['capacity']; ?></p>
                <?php endif; ?>
                <div class="flex gap-1 mt-2">
                    <button class="px-2 py-1 rounded-lg border border-indigo-200 text-indigo-600 text-xs hover:bg-indigo-50 edit-facility"
                            data-id="<?php echo $fac['id']; ?>"
                            data-name="<?php echo htmlspecialchars($fac['name']); ?>"
                            data-description="<?php echo htmlspecialchars($fac['description'] ?? ''); ?>"
                            data-capacity="<?php echo $fac['capacity']; ?>"
                            data-active="<?php echo $fac['is_active']; ?>">
                        <i class="fas fa-edit"></i>
                    </button>
                    <form method="POST" class="inline">
                        <input type="hidden" name="action" value="delete_facility">
                        <input type="hidden" name="fac_id" value="<?php echo $fac['id']; ?>">
                        <button type="submit" class="px-2 py-1 rounded-lg border border-red-200 text-red-500 text-xs hover:bg-red-50"
                                onclick="return confirm('Delete this facility?')">
                            <i class="fas fa-trash"></i>
                        </button>
                    </form>
                </div>
            </div>
        </div>
    <?php endforeach; ?>
    <?php if (empty($facilities)): ?>
        <div class="col-span-full text-center text-slate-400 py-8 text-sm">No facilities added yet.</div>
    <?php endif; ?>
</div>

<div class="bg-white rounded-xl border border-slate-100 overflow-hidden">
    <div class="px-5 py-3.5 border-b border-slate-100">
        <h3 class="text-sm font-semibold text-slate-800">Bookings</h3>
    </div>
    <div class="overflow-x-auto">
        <table class="w-full">
            <thead>
                <tr class="border-b border-slate-100">
                    <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Facility</th>
                    <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Resident</th>
                    <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Flat</th>
                    <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Date</th>
                    <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Time</th>
                    <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Purpose</th>
                    <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Status</th>
                    <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Actions</th>
                </tr>
            </thead>
            <tbody>
                <?php if (empty($bookings)): ?>
                    <tr><td colspan="8" class="text-center text-slate-400 py-8 text-sm">No bookings</td></tr>
                <?php else: ?>
                    <?php foreach ($bookings as $b): ?>
                        <tr class="border-b border-slate-50 hover:bg-slate-50/50">
                            <td class="px-5 py-2.5 text-sm text-slate-700 font-medium"><?php echo htmlspecialchars($b['facility_name']); ?></td>
                            <td class="px-5 py-2.5 text-sm text-slate-600"><?php echo htmlspecialchars($b['resident_name']); ?></td>
                            <td class="px-5 py-2.5 text-sm text-slate-600"><?php echo htmlspecialchars($b['tower_name'] . '-' . $b['flat_number']); ?></td>
                            <td class="px-5 py-2.5 text-sm text-slate-500"><?php echo formatDate($b['booking_date']); ?></td>
                            <td class="px-5 py-2.5 text-sm text-slate-500"><?php echo date('H:i', strtotime($b['start_time'])) . ' - ' . date('H:i', strtotime($b['end_time'])); ?></td>
                            <td class="px-5 py-2.5 text-sm text-slate-500 max-w-[120px] truncate"><?php echo htmlspecialchars($b['purpose'] ?? '-'); ?></td>
                            <td class="px-5 py-2.5 text-sm">
                                <?php
                                $bk_colors = ['pending' => 'bg-amber-50 text-amber-700', 'approved' => 'bg-emerald-50 text-emerald-700', 'rejected' => 'bg-red-50 text-red-700', 'cancelled' => 'bg-slate-100 text-slate-500'];
                                $bkc = $bk_colors[$b['status']] ?? 'bg-slate-100 text-slate-500';
                                ?>
                                <span class="inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-semibold <?php echo $bkc; ?>"><?php echo ucfirst($b['status']); ?></span>
                            </td>
                            <td class="px-5 py-2.5 text-sm">
                                <?php if ($b['status'] === 'pending'): ?>
                                    <div class="flex gap-1">
                                        <form method="POST" class="inline">
                                            <input type="hidden" name="action" value="approve_booking">
                                            <input type="hidden" name="booking_id" value="<?php echo $b['id']; ?>">
                                            <button type="submit" class="px-2 py-1 rounded-lg bg-emerald-500 text-white text-xs hover:bg-emerald-600"><i class="fas fa-check"></i></button>
                                        </form>
                                        <form method="POST" class="inline">
                                            <input type="hidden" name="action" value="reject_booking">
                                            <input type="hidden" name="booking_id" value="<?php echo $b['id']; ?>">
                                            <button type="submit" class="px-2 py-1 rounded-lg bg-red-500 text-white text-xs hover:bg-red-600"><i class="fas fa-times"></i></button>
                                        </form>
                                    </div>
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
    <?php if ($total_pages > 1): ?>
        <div class="px-5 py-3 border-t border-slate-100 flex justify-center gap-1">
            <a href="?page=<?php echo $page - 1; ?>" class="px-2.5 py-1 rounded-lg text-xs font-semibold no-underline <?php echo $page <= 1 ? 'text-slate-300 pointer-events-none' : 'text-slate-500 hover:bg-slate-100'; ?>">Prev</a>
            <?php for ($p = max(1, $page - 2); $p <= min($total_pages, $page + 2); $p++): ?>
                <a href="?page=<?php echo $p; ?>" class="px-2.5 py-1 rounded-lg text-xs font-semibold no-underline <?php echo $p === $page ? 'bg-indigo-500 text-white' : 'text-slate-500 hover:bg-slate-100'; ?>"><?php echo $p; ?></a>
            <?php endfor; ?>
            <a href="?page=<?php echo $page + 1; ?>" class="px-2.5 py-1 rounded-lg text-xs font-semibold no-underline <?php echo $page >= $total_pages ? 'text-slate-300 pointer-events-none' : 'text-slate-500 hover:bg-slate-100'; ?>">Next</a>
        </div>
    <?php endif; ?>
</div>

<!-- Add Facility Modal -->
<div class="fixed inset-0 z-[9999] flex items-center justify-center hidden" id="addFacilityModal">
    <div class="absolute inset-0 bg-slate-900/50 backdrop-blur-sm" onclick="this.parentElement.classList.add('hidden')"></div>
    <div class="relative bg-white rounded-2xl shadow-2xl w-full max-w-md mx-4">
            <form method="POST">
                <input type="hidden" name="action" value="add_facility">
                <div class="modal-header border-b border-slate-100 px-5 py-3.5">
                    <h5 class="text-sm font-semibold text-slate-800">Add Facility</h5>
                    <button type="button" onclick="this.closest('[id]').classList.add('hidden')" class="text-slate-400 hover:text-slate-600"><i class="fa-solid fa-xmark"></i></button>
                </div>
                <div class="modal-body p-5 space-y-4">
                    <div>
                        <label class="block text-xs font-semibold text-slate-600 mb-1">Name</label>
                        <input type="text" name="fac_name" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 focus:ring-2 focus:ring-indigo-500/10" required>
                    </div>
                    <div>
                        <label class="block text-xs font-semibold text-slate-600 mb-1">Description</label>
                        <textarea name="fac_description" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 focus:ring-2 focus:ring-indigo-500/10" rows="3"></textarea>
                    </div>
                    <div>
                        <label class="block text-xs font-semibold text-slate-600 mb-1">Capacity</label>
                        <input type="number" name="fac_capacity" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 focus:ring-2 focus:ring-indigo-500/10" value="0">
                    </div>
                </div>
                <div class="modal-footer border-t border-slate-100 px-5 py-3">
                    <button type="button" class="px-4 py-2 rounded-xl border border-slate-200 text-slate-600 text-sm font-semibold hover:bg-slate-50" onclick="this.closest('[id]').classList.add('hidden')">Cancel</button>
                    <button type="submit" class="px-4 py-2 rounded-xl bg-indigo-500 text-white text-sm font-semibold hover:bg-indigo-600">Add Facility</button>
                </div>
            </form>
    </div>
</div>

<!-- Edit Facility Modal -->
<div class="fixed inset-0 z-[9999] flex items-center justify-center hidden" id="editFacilityModal">
    <div class="absolute inset-0 bg-slate-900/50 backdrop-blur-sm" onclick="this.parentElement.classList.add('hidden')"></div>
    <div class="relative bg-white rounded-2xl shadow-2xl w-full max-w-md mx-4">
            <form method="POST">
                <input type="hidden" name="action" value="edit_facility">
                <input type="hidden" name="fac_id" id="edit_fac_id">
                <div class="modal-header border-b border-slate-100 px-5 py-3.5">
                    <h5 class="text-sm font-semibold text-slate-800">Edit Facility</h5>
                    <button type="button" onclick="this.closest('[id]').classList.add('hidden')" class="text-slate-400 hover:text-slate-600"><i class="fa-solid fa-xmark"></i></button>
                </div>
                <div class="modal-body p-5 space-y-4">
                    <div>
                        <label class="block text-xs font-semibold text-slate-600 mb-1">Name</label>
                        <input type="text" name="fac_name" id="edit_fac_name" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 focus:ring-2 focus:ring-indigo-500/10" required>
                    </div>
                    <div>
                        <label class="block text-xs font-semibold text-slate-600 mb-1">Description</label>
                        <textarea name="fac_description" id="edit_fac_description" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 focus:ring-2 focus:ring-indigo-500/10" rows="3"></textarea>
                    </div>
                    <div>
                        <label class="block text-xs font-semibold text-slate-600 mb-1">Capacity</label>
                        <input type="number" name="fac_capacity" id="edit_fac_capacity" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 focus:ring-2 focus:ring-indigo-500/10">
                    </div>
                    <div class="flex items-center gap-2">
                        <input type="checkbox" name="is_active" id="edit_fac_active" class="rounded border-slate-300 text-indigo-500 focus:ring-indigo-500" value="1">
                        <label for="edit_fac_active" class="text-sm text-slate-600">Active</label>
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
    $('.edit-facility').on('click', function() {
        $('#edit_fac_id').val($(this).data('id'));
        $('#edit_fac_name').val($(this).data('name'));
        $('#edit_fac_description').val($(this).data('description'));
        $('#edit_fac_capacity').val($(this).data('capacity'));
        $('#edit_fac_active').prop('checked', $(this).data('active') == 1);
        $('#editFacilityModal').removeClass('hidden');
    });
});
</script>
