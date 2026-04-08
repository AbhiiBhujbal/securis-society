<?php
require_once 'includes/auth_check.php';
require_once __DIR__ . '/../include/dbconfig.php';
require_once __DIR__ . '/../include/helpers.php';

// Handle POST actions
if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $action = $_POST['action'] ?? '';

    if ($action === 'add_tower') {
        $name = trim($_POST['tower_name'] ?? '');
        $total_floors = intval($_POST['total_floors'] ?? 0);
        if ($name !== '') {
            $stmt = $conn->prepare("INSERT INTO tbl_tower (society_id, name, total_floors) VALUES (?, ?, ?)");
            $stmt->bind_param('isi', $society_id, $name, $total_floors);
            $stmt->execute();
            $stmt->close();
            $_SESSION['flash_success'] = 'Tower added successfully.';
        } else {
            $_SESSION['flash_error'] = 'Tower name is required.';
        }
    } elseif ($action === 'edit_tower') {
        $tower_id = intval($_POST['tower_id'] ?? 0);
        $name = trim($_POST['tower_name'] ?? '');
        $total_floors = intval($_POST['total_floors'] ?? 0);
        if ($tower_id > 0 && $name !== '') {
            $stmt = $conn->prepare("UPDATE tbl_tower SET name = ?, total_floors = ? WHERE id = ? AND society_id = ?");
            $stmt->bind_param('siii', $name, $total_floors, $tower_id, $society_id);
            $stmt->execute();
            $stmt->close();
            $_SESSION['flash_success'] = 'Tower updated successfully.';
        }
    } elseif ($action === 'delete_tower') {
        $tower_id = intval($_POST['tower_id'] ?? 0);
        if ($tower_id > 0) {
            $stmt = $conn->prepare("DELETE FROM tbl_tower WHERE id = ? AND society_id = ?");
            $stmt->bind_param('ii', $tower_id, $society_id);
            $stmt->execute();
            $stmt->close();
            $_SESSION['flash_success'] = 'Tower deleted successfully.';
        }
    } elseif ($action === 'add_flat') {
        $tower_id = intval($_POST['tower_id'] ?? 0);
        $flat_number = trim($_POST['flat_number'] ?? '');
        $floor = intval($_POST['floor'] ?? 0);
        $type = trim($_POST['flat_type'] ?? '');
        $area = floatval($_POST['area_sqft'] ?? 0);
        if ($tower_id > 0 && $flat_number !== '') {
            $stmt = $conn->prepare("INSERT INTO tbl_flat (tower_id, flat_number, floor, type, area_sqft) VALUES (?, ?, ?, ?, ?)");
            $stmt->bind_param('isisd', $tower_id, $flat_number, $floor, $type, $area);
            $stmt->execute();
            $stmt->close();
            // Update tower flat count
            $stmt = $conn->prepare("UPDATE tbl_tower SET total_flats = (SELECT COUNT(*) FROM tbl_flat WHERE tower_id = ?) WHERE id = ?");
            $stmt->bind_param('ii', $tower_id, $tower_id);
            $stmt->execute();
            $stmt->close();
            $_SESSION['flash_success'] = 'Flat added successfully.';
        }
    } elseif ($action === 'edit_flat') {
        $flat_id = intval($_POST['flat_id'] ?? 0);
        $flat_number = trim($_POST['flat_number'] ?? '');
        $floor = intval($_POST['floor'] ?? 0);
        $type = trim($_POST['flat_type'] ?? '');
        $area = floatval($_POST['area_sqft'] ?? 0);
        $status = $_POST['flat_status'] ?? 'vacant';
        if ($flat_id > 0 && $flat_number !== '') {
            $stmt = $conn->prepare("UPDATE tbl_flat SET flat_number = ?, floor = ?, type = ?, area_sqft = ?, status = ? WHERE id = ?");
            $stmt->bind_param('sisds' . 'i', $flat_number, $floor, $type, $area, $status, $flat_id);
            $stmt->execute();
            $stmt->close();
            $_SESSION['flash_success'] = 'Flat updated successfully.';
        }
    } elseif ($action === 'delete_flat') {
        $flat_id = intval($_POST['flat_id'] ?? 0);
        $tower_id_for_update = intval($_POST['tower_id'] ?? 0);
        if ($flat_id > 0) {
            $stmt = $conn->prepare(
                "DELETE f FROM tbl_flat f JOIN tbl_tower t ON f.tower_id = t.id WHERE f.id = ? AND t.society_id = ?"
            );
            $stmt->bind_param('ii', $flat_id, $society_id);
            $stmt->execute();
            $stmt->close();
            if ($tower_id_for_update > 0) {
                $stmt = $conn->prepare("UPDATE tbl_tower SET total_flats = (SELECT COUNT(*) FROM tbl_flat WHERE tower_id = ?) WHERE id = ?");
                $stmt->bind_param('ii', $tower_id_for_update, $tower_id_for_update);
                $stmt->execute();
                $stmt->close();
            }
            $_SESSION['flash_success'] = 'Flat deleted successfully.';
        }
    }

    $redirect = 'towers';
    if (isset($_POST['tower_id']) && in_array($action, ['add_flat', 'edit_flat', 'delete_flat'])) {
        $redirect .= '?tower_id=' . intval($_POST['tower_id'] ?? 0);
    }
    header('Location: ' . $redirect);
    exit;
}

// Get towers
$stmt = $conn->prepare(
    "SELECT t.*, (SELECT COUNT(*) FROM tbl_flat WHERE tower_id = t.id) as flat_count
     FROM tbl_tower t WHERE t.society_id = ? ORDER BY t.name"
);
$stmt->bind_param('i', $society_id);
$stmt->execute();
$towers = $stmt->get_result()->fetch_all(MYSQLI_ASSOC);
$stmt->close();

// If viewing a specific tower's flats
$selected_tower = null;
$flats = [];
$view_tower_id = intval($_GET['tower_id'] ?? 0);
if ($view_tower_id > 0) {
    $stmt = $conn->prepare("SELECT * FROM tbl_tower WHERE id = ? AND society_id = ?");
    $stmt->bind_param('ii', $view_tower_id, $society_id);
    $stmt->execute();
    $selected_tower = $stmt->get_result()->fetch_assoc();
    $stmt->close();

    if ($selected_tower) {
        $stmt = $conn->prepare("SELECT * FROM tbl_flat WHERE tower_id = ? ORDER BY floor, flat_number");
        $stmt->bind_param('i', $view_tower_id);
        $stmt->execute();
        $flats = $stmt->get_result()->fetch_all(MYSQLI_ASSOC);
        $stmt->close();
    }
}

// Stats for towers page
$stmt = $conn->prepare("SELECT COUNT(*) as cnt FROM tbl_tower WHERE society_id = ?");
$stmt->bind_param('i', $society_id); $stmt->execute(); $stat_towers = $stmt->get_result()->fetch_assoc()['cnt']; $stmt->close();

$stmt = $conn->prepare("SELECT COUNT(*) as cnt FROM tbl_flat f JOIN tbl_tower t ON f.tower_id = t.id WHERE t.society_id = ?");
$stmt->bind_param('i', $society_id); $stmt->execute(); $stat_total_flats = $stmt->get_result()->fetch_assoc()['cnt']; $stmt->close();

$stmt = $conn->prepare("SELECT COUNT(*) as cnt FROM tbl_flat f JOIN tbl_tower t ON f.tower_id = t.id WHERE t.society_id = ? AND f.status = 'occupied'");
$stmt->bind_param('i', $society_id); $stmt->execute(); $stat_occupied = $stmt->get_result()->fetch_assoc()['cnt']; $stmt->close();

$stat_vacant = $stat_total_flats - $stat_occupied;

require_once 'includes/header.php';
require_once 'includes/sidebar.php';
?>

<div class="flex items-center justify-between mb-6">
    <div>
        <h1 class="text-xl font-bold text-slate-800">Towers & Flats</h1>
        <p class="text-sm text-slate-500 mt-0.5">Manage buildings and units</p>
    </div>
    <button onclick="document.getElementById('addTowerModal').classList.remove('hidden')" class="px-4 py-2 rounded-xl bg-indigo-500 text-white text-sm font-semibold hover:bg-indigo-600">
        <i class="fa-solid fa-plus mr-1.5"></i>Add Tower
    </button>
</div>

<!-- Stats -->
<div class="grid grid-cols-2 md:grid-cols-4 gap-4 mb-6">
    <div class="bg-white rounded-xl border border-slate-100 p-4">
        <div class="flex items-center justify-between">
            <div>
                <div class="text-[10px] font-semibold text-slate-400 uppercase tracking-wide">Towers</div>
                <div class="text-2xl font-extrabold text-slate-800 mt-1"><?php echo $stat_towers; ?></div>
            </div>
            <div class="w-9 h-9 rounded-xl bg-indigo-50 flex items-center justify-center">
                <i class="fa-solid fa-building text-sm text-indigo-600"></i>
            </div>
        </div>
    </div>
    <div class="bg-white rounded-xl border border-slate-100 p-4">
        <div class="flex items-center justify-between">
            <div>
                <div class="text-[10px] font-semibold text-slate-400 uppercase tracking-wide">Total Flats</div>
                <div class="text-2xl font-extrabold text-slate-800 mt-1"><?php echo $stat_total_flats; ?></div>
            </div>
            <div class="w-9 h-9 rounded-xl bg-blue-50 flex items-center justify-center">
                <i class="fa-solid fa-door-closed text-sm text-blue-600"></i>
            </div>
        </div>
    </div>
    <div class="bg-white rounded-xl border border-slate-100 p-4">
        <div class="flex items-center justify-between">
            <div>
                <div class="text-[10px] font-semibold text-slate-400 uppercase tracking-wide">Occupied</div>
                <div class="text-2xl font-extrabold text-slate-800 mt-1"><?php echo $stat_occupied; ?></div>
            </div>
            <div class="w-9 h-9 rounded-xl bg-emerald-50 flex items-center justify-center">
                <i class="fa-solid fa-house-user text-sm text-emerald-600"></i>
            </div>
        </div>
    </div>
    <div class="bg-white rounded-xl border border-slate-100 p-4">
        <div class="flex items-center justify-between">
            <div>
                <div class="text-[10px] font-semibold text-slate-400 uppercase tracking-wide">Vacant</div>
                <div class="text-2xl font-extrabold text-slate-800 mt-1"><?php echo $stat_vacant; ?></div>
            </div>
            <div class="w-9 h-9 rounded-xl bg-amber-50 flex items-center justify-center">
                <i class="fa-solid fa-door-open text-sm text-amber-600"></i>
            </div>
        </div>
    </div>
</div>

<div class="grid grid-cols-1 md:grid-cols-3 lg:grid-cols-4 gap-4 mb-6">
    <?php foreach ($towers as $t): ?>
        <div class="bg-white rounded-xl border border-slate-100 overflow-hidden">
            <div class="p-4">
                <div class="flex items-start justify-between mb-2">
                    <h3 class="text-sm font-semibold text-slate-800"><?php echo htmlspecialchars($t['name']); ?></h3>
                    <div class="flex items-center gap-1">
                        <button class="w-7 h-7 rounded-lg flex items-center justify-center text-slate-400 hover:bg-indigo-50 hover:text-indigo-600 transition-colors edit-tower"
                                data-id="<?php echo $t['id']; ?>"
                                data-name="<?php echo htmlspecialchars($t['name']); ?>"
                                data-floors="<?php echo $t['total_floors']; ?>" title="Edit">
                            <i class="fa-solid fa-pen text-[10px]"></i>
                        </button>
                        <form method="POST" class="inline">
                            <input type="hidden" name="action" value="delete_tower">
                            <input type="hidden" name="tower_id" value="<?php echo $t['id']; ?>">
                            <button type="submit" class="w-7 h-7 rounded-lg flex items-center justify-center text-slate-300 hover:bg-red-50 hover:text-red-500 transition-colors"
                                    onclick="return confirm('Delete this tower and all its flats?')" title="Delete">
                                <i class="fa-solid fa-trash text-[10px]"></i>
                            </button>
                        </form>
                    </div>
                </div>
                <p class="text-slate-400 text-xs mb-3">Floors: <?php echo $t['total_floors']; ?></p>
                <div class="flex items-center justify-between">
                    <span class="inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-semibold bg-slate-100 text-slate-500"><?php echo $t['flat_count']; ?> Flats</span>
                    <a href="?tower_id=<?php echo $t['id']; ?>" class="px-3 py-1.5 rounded-lg border border-indigo-200 text-indigo-600 text-xs font-semibold hover:bg-indigo-50 no-underline">View Flats</a>
                </div>
            </div>
        </div>
    <?php endforeach; ?>
    <?php if (empty($towers)): ?>
        <div class="col-span-full text-center text-slate-400 py-10">No towers added yet. Click "Add Tower" to get started.</div>
    <?php endif; ?>
</div>

<?php if ($selected_tower): ?>
<div class="bg-white rounded-xl border border-slate-100 overflow-hidden">
    <div class="flex items-center justify-between px-5 py-3.5 border-b border-slate-100">
        <h3 class="text-sm font-semibold text-slate-800">
            <a href="towers" class="no-underline mr-2 text-slate-400 hover:text-slate-600"><i class="fas fa-arrow-left"></i></a>
            Flats in <?php echo htmlspecialchars($selected_tower['name']); ?>
        </h3>
        <button onclick="document.getElementById('addFlatModal').classList.remove('hidden')" class="px-3 py-1.5 rounded-lg bg-indigo-500 text-white text-xs font-semibold hover:bg-indigo-600">
            <i class="fa-solid fa-plus mr-1"></i>Add Flat
        </button>
    </div>
    <div class="overflow-x-auto">
        <table class="w-full">
            <thead>
                <tr class="border-b border-slate-100">
                    <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Flat No</th>
                    <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Floor</th>
                    <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Type</th>
                    <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Area (sqft)</th>
                    <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Status</th>
                    <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Actions</th>
                </tr>
            </thead>
            <tbody>
                <?php if (empty($flats)): ?>
                    <tr><td colspan="6" class="text-center text-slate-400 py-6 text-sm">No flats added</td></tr>
                <?php else: ?>
                    <?php foreach ($flats as $f): ?>
                        <tr class="border-b border-slate-50 hover:bg-slate-50/50">
                            <td class="px-5 py-2.5 text-sm text-slate-700 font-medium"><?php echo htmlspecialchars($f['flat_number']); ?></td>
                            <td class="px-5 py-2.5 text-sm text-slate-600"><?php echo $f['floor']; ?></td>
                            <td class="px-5 py-2.5 text-sm text-slate-600"><?php echo htmlspecialchars($f['type'] ?: '-'); ?></td>
                            <td class="px-5 py-2.5 text-sm text-slate-600"><?php echo $f['area_sqft'] > 0 ? number_format($f['area_sqft'], 0) : '-'; ?></td>
                            <td class="px-5 py-2.5 text-sm">
                                <?php
                                $flat_status_colors = ['vacant' => 'bg-amber-50 text-amber-700', 'occupied' => 'bg-emerald-50 text-emerald-700', 'locked' => 'bg-slate-100 text-slate-500'];
                                $fc = $flat_status_colors[$f['status']] ?? 'bg-slate-100 text-slate-500';
                                ?>
                                <span class="inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-semibold <?php echo $fc; ?>"><?php echo ucfirst($f['status']); ?></span>
                            </td>
                            <td class="px-5 py-2.5 text-sm">
                                <div class="flex items-center gap-1">
                                    <button class="px-2 py-1 rounded-lg border border-indigo-200 text-indigo-600 text-xs hover:bg-indigo-50 edit-flat"
                                            data-id="<?php echo $f['id']; ?>"
                                            data-number="<?php echo htmlspecialchars($f['flat_number']); ?>"
                                            data-floor="<?php echo $f['floor']; ?>"
                                            data-type="<?php echo htmlspecialchars($f['type']); ?>"
                                            data-area="<?php echo $f['area_sqft']; ?>"
                                            data-status="<?php echo $f['status']; ?>">
                                        <i class="fas fa-edit"></i>
                                    </button>
                                    <form method="POST" class="inline">
                                        <input type="hidden" name="action" value="delete_flat">
                                        <input type="hidden" name="flat_id" value="<?php echo $f['id']; ?>">
                                        <input type="hidden" name="tower_id" value="<?php echo $view_tower_id; ?>">
                                        <button type="submit" class="px-2 py-1 rounded-lg border border-red-200 text-red-500 text-xs hover:bg-red-50"
                                                onclick="return confirm('Delete this flat?')">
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

<!-- Add Flat Modal -->
<div id="addFlatModal" class="fixed inset-0 z-[9999] flex items-center justify-center hidden">
    <div class="absolute inset-0 bg-slate-900/50 backdrop-blur-sm" onclick="this.parentElement.classList.add('hidden')"></div>
    <div class="relative bg-white rounded-2xl shadow-2xl w-full max-w-md mx-4">
        <form method="POST">
            <input type="hidden" name="action" value="add_flat">
            <input type="hidden" name="tower_id" value="<?php echo $view_tower_id; ?>">
            <div class="px-6 py-4 border-b border-slate-100 flex items-center justify-between">
                <h3 class="text-sm font-bold text-slate-800">Add Flat</h3>
                <button type="button" onclick="this.closest('[id]').classList.add('hidden')" class="text-slate-400 hover:text-slate-600"><i class="fa-solid fa-xmark"></i></button>
            </div>
            <div class="p-6 space-y-4">
                <div><label class="block text-xs font-semibold text-slate-600 mb-1">Flat Number</label><input type="text" name="flat_number" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 focus:ring-2 focus:ring-indigo-500/10" required></div>
                <div><label class="block text-xs font-semibold text-slate-600 mb-1">Floor</label><input type="number" name="floor" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 focus:ring-2 focus:ring-indigo-500/10" value="0"></div>
                <div><label class="block text-xs font-semibold text-slate-600 mb-1">Type</label><input type="text" name="flat_type" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 focus:ring-2 focus:ring-indigo-500/10" placeholder="e.g., 2BHK"></div>
                <div><label class="block text-xs font-semibold text-slate-600 mb-1">Area (sqft)</label><input type="number" name="area_sqft" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 focus:ring-2 focus:ring-indigo-500/10" step="0.01" value="0"></div>
            </div>
            <div class="px-6 py-4 border-t border-slate-100 flex justify-end gap-2">
                <button type="button" onclick="this.closest('[id]').classList.add('hidden')" class="px-4 py-2 rounded-xl border border-slate-200 text-slate-600 text-sm font-semibold hover:bg-slate-50">Cancel</button>
                <button type="submit" class="px-4 py-2 rounded-xl bg-indigo-500 text-white text-sm font-semibold hover:bg-indigo-600">Add Flat</button>
            </div>
        </form>
    </div>
</div>

<!-- Edit Flat Modal -->
<div id="editFlatModal" class="fixed inset-0 z-[9999] flex items-center justify-center hidden">
    <div class="absolute inset-0 bg-slate-900/50 backdrop-blur-sm" onclick="this.parentElement.classList.add('hidden')"></div>
    <div class="relative bg-white rounded-2xl shadow-2xl w-full max-w-md mx-4">
        <form method="POST">
            <input type="hidden" name="action" value="edit_flat">
            <input type="hidden" name="flat_id" id="edit_flat_id">
            <input type="hidden" name="tower_id" value="<?php echo $view_tower_id; ?>">
            <div class="px-6 py-4 border-b border-slate-100 flex items-center justify-between">
                <h3 class="text-sm font-bold text-slate-800">Edit Flat</h3>
                <button type="button" onclick="this.closest('[id]').classList.add('hidden')" class="text-slate-400 hover:text-slate-600"><i class="fa-solid fa-xmark"></i></button>
            </div>
            <div class="p-6 space-y-4">
                <div><label class="block text-xs font-semibold text-slate-600 mb-1">Flat Number</label><input type="text" name="flat_number" id="edit_flat_number" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 focus:ring-2 focus:ring-indigo-500/10" required></div>
                <div><label class="block text-xs font-semibold text-slate-600 mb-1">Floor</label><input type="number" name="floor" id="edit_flat_floor" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 focus:ring-2 focus:ring-indigo-500/10"></div>
                <div><label class="block text-xs font-semibold text-slate-600 mb-1">Type</label><input type="text" name="flat_type" id="edit_flat_type" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 focus:ring-2 focus:ring-indigo-500/10"></div>
                <div><label class="block text-xs font-semibold text-slate-600 mb-1">Area (sqft)</label><input type="number" name="area_sqft" id="edit_flat_area" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 focus:ring-2 focus:ring-indigo-500/10" step="0.01"></div>
                <div><label class="block text-xs font-semibold text-slate-600 mb-1">Status</label><select name="flat_status" id="edit_flat_status" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 focus:ring-2 focus:ring-indigo-500/10"><option value="vacant">Vacant</option><option value="occupied">Occupied</option><option value="locked">Locked</option></select></div>
            </div>
            <div class="px-6 py-4 border-t border-slate-100 flex justify-end gap-2">
                <button type="button" onclick="this.closest('[id]').classList.add('hidden')" class="px-4 py-2 rounded-xl border border-slate-200 text-slate-600 text-sm font-semibold hover:bg-slate-50">Cancel</button>
                <button type="submit" class="px-4 py-2 rounded-xl bg-indigo-500 text-white text-sm font-semibold hover:bg-indigo-600">Save Changes</button>
            </div>
        </form>
    </div>
</div>
<?php endif; ?>

<!-- Add Tower Modal -->
<div id="addTowerModal" class="fixed inset-0 z-[9999] flex items-center justify-center hidden">
    <div class="absolute inset-0 bg-slate-900/50 backdrop-blur-sm" onclick="this.parentElement.classList.add('hidden')"></div>
    <div class="relative bg-white rounded-2xl shadow-2xl w-full max-w-md mx-4">
        <form method="POST">
            <input type="hidden" name="action" value="add_tower">
            <div class="px-6 py-4 border-b border-slate-100 flex items-center justify-between">
                <h3 class="text-sm font-bold text-slate-800">Add Tower</h3>
                <button type="button" onclick="this.closest('[id]').classList.add('hidden')" class="text-slate-400 hover:text-slate-600"><i class="fa-solid fa-xmark"></i></button>
            </div>
            <div class="p-6 space-y-4">
                <div><label class="block text-xs font-semibold text-slate-600 mb-1">Tower Name</label><input type="text" name="tower_name" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 focus:ring-2 focus:ring-indigo-500/10" required></div>
                <div><label class="block text-xs font-semibold text-slate-600 mb-1">Total Floors</label><input type="number" name="total_floors" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 focus:ring-2 focus:ring-indigo-500/10" value="0"></div>
            </div>
            <div class="px-6 py-4 border-t border-slate-100 flex justify-end gap-2">
                <button type="button" onclick="this.closest('[id]').classList.add('hidden')" class="px-4 py-2 rounded-xl border border-slate-200 text-slate-600 text-sm font-semibold hover:bg-slate-50">Cancel</button>
                <button type="submit" class="px-4 py-2 rounded-xl bg-indigo-500 text-white text-sm font-semibold hover:bg-indigo-600">Add Tower</button>
            </div>
        </form>
    </div>
</div>

<!-- Edit Tower Modal -->
<div id="editTowerModal" class="fixed inset-0 z-[9999] flex items-center justify-center hidden">
    <div class="absolute inset-0 bg-slate-900/50 backdrop-blur-sm" onclick="this.parentElement.classList.add('hidden')"></div>
    <div class="relative bg-white rounded-2xl shadow-2xl w-full max-w-md mx-4">
        <form method="POST">
            <input type="hidden" name="action" value="edit_tower">
            <input type="hidden" name="tower_id" id="edit_tower_id">
            <div class="px-6 py-4 border-b border-slate-100 flex items-center justify-between">
                <h3 class="text-sm font-bold text-slate-800">Edit Tower</h3>
                <button type="button" onclick="this.closest('[id]').classList.add('hidden')" class="text-slate-400 hover:text-slate-600"><i class="fa-solid fa-xmark"></i></button>
            </div>
            <div class="p-6 space-y-4">
                <div><label class="block text-xs font-semibold text-slate-600 mb-1">Tower Name</label><input type="text" name="tower_name" id="edit_tower_name" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 focus:ring-2 focus:ring-indigo-500/10" required></div>
                <div><label class="block text-xs font-semibold text-slate-600 mb-1">Total Floors</label><input type="number" name="total_floors" id="edit_tower_floors" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 focus:ring-2 focus:ring-indigo-500/10"></div>
            </div>
            <div class="px-6 py-4 border-t border-slate-100 flex justify-end gap-2">
                <button type="button" onclick="this.closest('[id]').classList.add('hidden')" class="px-4 py-2 rounded-xl border border-slate-200 text-slate-600 text-sm font-semibold hover:bg-slate-50">Cancel</button>
                <button type="submit" class="px-4 py-2 rounded-xl bg-indigo-500 text-white text-sm font-semibold hover:bg-indigo-600">Save Changes</button>
            </div>
        </form>
    </div>
</div>

<?php require_once 'includes/footer.php'; ?>
<script>
$(document).ready(function() {
    $('.edit-tower').on('click', function(e) {
        e.preventDefault();
        $('#edit_tower_id').val($(this).data('id'));
        $('#edit_tower_name').val($(this).data('name'));
        $('#edit_tower_floors').val($(this).data('floors'));
        $('#editTowerModal').removeClass('hidden');
    });

    $('.edit-flat').on('click', function() {
        $('#edit_flat_id').val($(this).data('id'));
        $('#edit_flat_number').val($(this).data('number'));
        $('#edit_flat_floor').val($(this).data('floor'));
        $('#edit_flat_type').val($(this).data('type'));
        $('#edit_flat_area').val($(this).data('area'));
        $('#edit_flat_status').val($(this).data('status'));
        $('#editFlatModal').removeClass('hidden');
    });
});
</script>
