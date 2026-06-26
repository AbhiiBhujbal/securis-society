<?php
require_once 'includes/auth_check.php';
require_once __DIR__ . '/../include/dbconfig.php';
require_once __DIR__ . '/../include/helpers.php';

// Handle POST actions (NO CHANGES TO YOUR LOGIC)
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

        // Check tower floor limit
        $floorStmt = $conn->prepare("SELECT total_floors FROM tbl_tower WHERE id = ? AND society_id = ?");
        $floorStmt->bind_param('ii', $tower_id, $society_id);
        $floorStmt->execute();
        $towerData = $floorStmt->get_result()->fetch_assoc();
        $floorStmt->close();

        if (!$towerData) {
            $_SESSION['flash_error'] = "Invalid tower selected.";
        } elseif ($floor > intval($towerData['total_floors'])) {
            $_SESSION['flash_error'] = "This tower has only " . intval($towerData['total_floors']) . " floors. You cannot add a flat on floor " . $floor . ".";
        } else {

            $checkStmt = $conn->prepare("SELECT id FROM tbl_flat WHERE tower_id = ? AND LOWER(TRIM(flat_number)) = LOWER(?)");
            $checkStmt->bind_param('is', $tower_id, $flat_number);
            $checkStmt->execute();
            $checkResult = $checkStmt->get_result();

            if ($checkResult->num_rows > 0) {
                $_SESSION['flash_error'] = "Flat Number '$flat_number' already exists in this tower.";
            } else {

                $stmt = $conn->prepare("INSERT INTO tbl_flat (tower_id, flat_number, floor, type, area_sqft) VALUES (?, ?, ?, ?, ?)");
                $stmt->bind_param('isisd', $tower_id, $flat_number, $floor, $type, $area);
                $stmt->execute();
                $stmt->close();

                $stmt = $conn->prepare("UPDATE tbl_tower SET total_flats = (SELECT COUNT(*) FROM tbl_flat WHERE tower_id = ?) WHERE id = ?");
                $stmt->bind_param('ii', $tower_id, $tower_id);
                $stmt->execute();
                $stmt->close();

                $_SESSION['flash_success'] = 'Flat added successfully.';
            }

            $checkStmt->close();
        }
    }

    } elseif ($action === 'edit_flat') {
        $flat_id = intval($_POST['flat_id'] ?? 0);
        $flat_number = trim($_POST['flat_number'] ?? '');
        $floor = intval($_POST['floor'] ?? 0);
        $type = trim($_POST['flat_type'] ?? '');
        $area = floatval($_POST['area_sqft'] ?? 0);
        $status = $_POST['flat_status'] ?? 'vacant';

        if ($flat_id > 0 && $flat_number !== '') {
            $towerStmt = $conn->prepare("SELECT tower_id FROM tbl_flat WHERE id = ?");
            $towerStmt->bind_param('i', $flat_id);
            $towerStmt->execute();
            $towerRow = $towerStmt->get_result()->fetch_assoc();
            $towerStmt->close();

            if ($towerRow) {
                $current_tower_id = $towerRow['tower_id'];
                $checkStmt = $conn->prepare("SELECT id FROM tbl_flat WHERE tower_id = ? AND LOWER(TRIM(flat_number)) = LOWER(?) AND id != ?");
                $checkStmt->bind_param('isi', $current_tower_id, $flat_number, $flat_id);
                $checkStmt->execute();
                $checkResult = $checkStmt->get_result();

                if ($checkResult->num_rows > 0) {
                    $_SESSION['flash_error'] = "Flat Number '$flat_number' already exists in this tower.";
                } else {
                    $stmt = $conn->prepare("UPDATE tbl_flat SET flat_number = ?, floor = ?, type = ?, area_sqft = ?, status = ? WHERE id = ?");
                    $stmt->bind_param('sisdsi', $flat_number, $floor, $type, $area, $status, $flat_id);
                    $stmt->execute();
                    $stmt->close();
                    $_SESSION['flash_success'] = 'Flat updated successfully.';
                }
                $checkStmt->close();
            }
        }
    } elseif ($action === 'delete_flat') {
        $flat_id = intval($_POST['flat_id'] ?? 0);
        $tower_id_for_update = intval($_POST['tower_id'] ?? 0);
        if ($flat_id > 0) {
            $stmt = $conn->prepare("DELETE f FROM tbl_flat f JOIN tbl_tower t ON f.tower_id = t.id WHERE f.id = ? AND t.society_id = ?");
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

    $redirect = 'towers.php';
    if (isset($_POST['tower_id']) && in_array($action, ['add_flat', 'edit_flat', 'delete_flat'])) {
        $redirect .= '?tower_id=' . intval($_POST['tower_id']);
    }
    header('Location: ' . $redirect);
    exit;
}

// --- FILTER LOGIC ---
$filter = $_GET['filter'] ?? 'towers'; 
$view_tower_id = intval($_GET['tower_id'] ?? 0);

$stmt = $conn->prepare("SELECT t.*, (SELECT COUNT(*) FROM tbl_flat WHERE tower_id = t.id) as flat_count FROM tbl_tower t WHERE t.society_id = ? ORDER BY t.name");
$stmt->bind_param('i', $society_id);
$stmt->execute();
$towers = $stmt->get_result()->fetch_all(MYSQLI_ASSOC);
$stmt->close();

$selected_tower = null;
$flats = [];

if ($view_tower_id > 0) {
    $stmt = $conn->prepare("SELECT * FROM tbl_tower WHERE id = ? AND society_id = ?");
    $stmt->bind_param('ii', $view_tower_id, $society_id);
    $stmt->execute();
    $selected_tower = $stmt->get_result()->fetch_assoc();
    $stmt->close();

    $stmt = $conn->prepare("SELECT f.* FROM tbl_flat f INNER JOIN (SELECT MIN(id) as id FROM tbl_flat WHERE tower_id = ? GROUP BY LOWER(TRIM(flat_number))) unique_flats ON f.id = unique_flats.id ORDER BY f.floor, f.flat_number");
    $stmt->bind_param('i', $view_tower_id);
    $stmt->execute();
    $flats = $stmt->get_result()->fetch_all(MYSQLI_ASSOC);
    $stmt->close();
} elseif ($filter !== 'towers') {
    $query = "SELECT f.*, t.name as tower_name FROM tbl_flat f JOIN tbl_tower t ON f.tower_id = t.id WHERE t.society_id = ?";
    if ($filter === 'occupied') $query .= " AND f.status = 'occupied'";
    if ($filter === 'vacant') $query .= " AND f.status = 'vacant'";
    
    $query .= " ORDER BY t.name, f.floor, f.flat_number";
    $stmt = $conn->prepare($query);
    $stmt->bind_param('i', $society_id);
    $stmt->execute();
    $flats = $stmt->get_result()->fetch_all(MYSQLI_ASSOC);
    $stmt->close();
}

// Stats calculation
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

<div class="flex flex-col md:flex-row md:items-center justify-between gap-4 mb-6">
    <div>
        <h1 class="text-xl font-bold text-slate-800">Towers & Flats</h1>
        <p class="text-sm text-slate-500 mt-0.5">Manage buildings and units</p>
    </div>
    
    <div class="flex flex-wrap items-center gap-3">
        <button onclick="openGlobalAddFlatModal()" 
                style="display: inline-flex; align-items: center; gap: 8px; padding: 10px 24px; background: linear-gradient(135deg, #10b981 0%, #059669 100%); color: #ffffff; font-size: 14px; font-weight: 700; border-radius: 12px; border: none; cursor: pointer; transition: all 0.3s ease; box-shadow: 0 4px 12px rgba(16, 185, 129, 0.3);"
                onmouseover="this.style.transform='translateY(-2px)';" 
                onmouseout="this.style.transform='translateY(0)';"
                class="group">
            <i class="fa-solid fa-door-closed text-xs"></i>
            Add Flat
        </button>

        <button onclick="document.getElementById('addTowerModal').classList.remove('hidden')" 
                style="display: inline-flex; align-items: center; gap: 8px; padding: 10px 24px; background: linear-gradient(135deg, #6366f1 0%, #8b5cf6 100%); color: #ffffff; font-size: 14px; font-weight: 700; border-radius: 12px; border: none; cursor: pointer; transition: all 0.3s ease; box-shadow: 0 4px 12px rgba(99, 102, 241, 0.3);"
                onmouseover="this.style.transform='translateY(-2px)';" 
                onmouseout="this.style.transform='translateY(0)';"
                class="group">
            <i class="fa-solid fa-plus text-xs"></i>
            Add Tower
        </button>
    </div>
</div>

<div class="grid grid-cols-2 md:grid-cols-4 gap-4 mb-6">
    <?php
    $tower_stats = [
        ['Towers',      $stat_towers,      'fa-building',    'text-indigo-600',  'bg-indigo-50',  'border-indigo-200',  'hover:bg-indigo-50/60',  'hover:border-indigo-400',  'group-hover:bg-indigo-600 group-hover:text-white', 'towers.php?filter=towers'],
        ['Total Flats', $stat_total_flats, 'fa-door-closed', 'text-blue-600',    'bg-blue-50',    'border-blue-200',    'hover:bg-blue-50/60',    'hover:border-blue-400',    'group-hover:bg-blue-600 group-hover:text-white', 'towers.php?filter=total'],
        ['Occupied',    $stat_occupied,    'fa-house-user',  'text-emerald-600', 'bg-emerald-50', 'border-emerald-200', 'hover:bg-emerald-50/60', 'hover:border-emerald-400', 'group-hover:bg-emerald-600 group-hover:text-white', 'towers.php?filter=occupied'],
        ['Vacant', $stat_vacant, 'fa-user-clock', 'text-amber-600', 'bg-amber-50', 'border-amber-200', 'hover:bg-amber-50/60', 'hover:border-amber-400', 'group-hover:bg-amber-600 group-hover:text-white', 'towers.php?filter=vacant']
    ];
    foreach ($tower_stats as $s): ?>
    <a href="<?php echo $s[9]; ?>" class="bg-white rounded-xl border <?php echo $s[5]; ?> p-4 shadow-md hover:shadow-lg hover:-translate-y-0.5 <?php echo $s[6]; ?> <?php echo $s[7]; ?> transition-all cursor-pointer block group no-underline">
        <div class="flex items-center justify-between">
            <div class="flex-1">
                <div class="text-[10px] font-bold <?php echo $s[3]; ?> uppercase tracking-wider mb-1"><?php echo $s[0]; ?></div>
                <div class="text-2xl font-black text-slate-800 tracking-tight"><?php echo $s[1]; ?></div>
            </div>
            <div class="w-10 h-10 rounded-xl <?php echo $s[4]; ?> <?php echo $s[8]; ?> flex items-center justify-center transition-all group-hover:scale-110">
                <i class="fa-solid <?php echo $s[2]; ?> text-sm <?php echo $s[3]; ?> group-hover:text-white"></i>
            </div>
        </div>
    </a>
    <?php endforeach; ?>
</div>

<?php if ($filter === 'towers' && $view_tower_id == 0): ?>
<div class="flex items-center gap-4 mb-6 px-1">
    <div style="display: inline-flex; align-items: center; gap: 10px; padding: 10px 24px; background: linear-gradient(135deg, #6366f1 0%, #8b5cf6 100%); color: #ffffff; border-radius: 12px; box-shadow: 0 4px 12px rgba(99, 102, 241, 0.2);">
        <i class="fa-solid fa-layer-group text-xs opacity-80"></i>
        <h2 class="text-sm font-bold tracking-wide uppercase" style="margin: 0; color: #ffffff;">Available Towers</h2>
    </div>
    <div class="flex-1 h-px bg-slate-100"></div>
</div>

<div class="grid grid-cols-1 md:grid-cols-3 lg:grid-cols-4 gap-4 mb-6">
    <?php foreach ($towers as $t): ?>
        <div class="bg-white rounded-xl border border-slate-100 overflow-hidden shadow-md">
            <div class="p-4">
                <div class="flex items-start justify-between mb-2">
                    <h3 class="text-sm font-semibold text-slate-800"><?php echo htmlspecialchars($t['name']); ?></h3>
                    <div class="flex items-center gap-1">
                        <button class="w-7 h-7 rounded-lg flex items-center justify-center text-emerald-600 bg-emerald-50 hover:bg-emerald-100 transition-colors edit-tower"
                                data-id="<?php echo $t['id']; ?>"
                                data-name="<?php echo htmlspecialchars($t['name']); ?>"
                                data-floors="<?php echo $t['total_floors']; ?>" title="Edit">
                            <i class="fa-solid fa-pen text-[10px]"></i>
                        </button>
                        <form method="POST" class="inline">
                            <input type="hidden" name="action" value="delete_tower">
                            <input type="hidden" name="tower_id" value="<?php echo $t['id']; ?>">
                            <button type="submit" class="w-7 h-7 rounded-lg flex items-center justify-center text-red-600 bg-red-50 hover:bg-red-100 transition-colors"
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
</div>
<?php endif; ?>

<?php if ($view_tower_id > 0 || ($filter !== 'towers' && $filter !== '')): ?>
<div class="bg-white rounded-xl border border-slate-100 overflow-hidden shadow-md">
    <div class="flex items-center justify-between px-5 py-3.5 border-b border-slate-100">
        <h3 class="text-sm font-semibold text-slate-800 uppercase tracking-tight">
            <a href="towers.php" class="no-underline mr-2 text-slate-400 hover:text-slate-600"><i class="fas fa-arrow-left"></i></a>
            <?php 
                if($view_tower_id > 0) echo "Flats in " . htmlspecialchars($selected_tower['name']);
                else echo ucfirst($filter) . " Flats ";
            ?>
        </h3>
        </div>
    <div class="overflow-x-auto">
        <table class="w-full">
            <thead>
                <tr class="border-b border-slate-100">
                    <?php if($view_tower_id == 0): ?><th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Tower</th><?php endif; ?>
                    <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Flat No</th>
                    <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Floor</th>
                    <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Type</th>
                    <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Area (sqft)</th>
                    <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Status</th>
                    <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Actions</th>
                </tr>
            </thead>
            <tbody>
                <?php foreach ($flats as $f): ?>
                    <tr class="border-b border-slate-50 hover:bg-slate-50/50">
                        <?php if($view_tower_id == 0): ?><td class="px-5 py-2.5 text-sm text-indigo-600 font-bold"><?php echo htmlspecialchars($f['tower_name']); ?></td><?php endif; ?>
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
                                <button class="w-7 h-7 rounded-lg flex items-center justify-center text-emerald-600 bg-emerald-50 hover:bg-emerald-100 edit-flat"
                                        data-id="<?php echo $f['id']; ?>"
                                        data-number="<?php echo htmlspecialchars($f['flat_number']); ?>"
                                        data-floor="<?php echo $f['floor']; ?>"
                                        data-type="<?php echo htmlspecialchars($f['type']); ?>"
                                        data-area="<?php echo $f['area_sqft']; ?>"
                                        data-status="<?php echo $f['status']; ?>"><i class="fas fa-edit text-xs"></i></button>
                                <form method="POST" class="inline">
                                    <input type="hidden" name="action" value="delete_flat">
                                    <input type="hidden" name="flat_id" value="<?php echo $f['id']; ?>">
                                    <input type="hidden" name="tower_id" value="<?php echo $view_tower_id; ?>">
                                    <button type="submit" class="w-7 h-7 rounded-lg flex items-center justify-center text-red-600 bg-red-50" onclick="return confirm('Delete this flat?')"><i class="fas fa-trash text-xs"></i></button>
                                </form>
                            </div>
                        </td>
                    </tr>
                <?php endforeach; ?>
                <?php if(empty($flats)): ?>
                    <tr><td colspan="7" class="px-5 py-10 text-center text-slate-400 text-sm">No units found matching this filter.</td></tr>
                <?php endif; ?>
            </tbody>
        </table>
    </div>
</div>
<?php endif; ?>

<div id="addTowerModal" class="fixed inset-0 z-[9999] flex items-center justify-center hidden">
    <div class="absolute inset-0 bg-slate-900/50 backdrop-blur-sm" onclick="this.parentElement.classList.add('hidden')"></div>
    <div class="relative bg-white rounded-2xl shadow-2xl w-full max-w-md mx-4">
        <form method="POST">
            <input type="hidden" name="action" value="add_tower">
            <div class="px-6 py-4 border-b border-slate-100 flex items-center justify-between">
                <h3 class="text-sm font-bold text-slate-800">Add Tower</h3>
                <button type="button" onclick="this.closest('[id]').classList.add('hidden')" class="text-slate-400"><i class="fa-solid fa-xmark"></i></button>
            </div>
            <div class="p-6 space-y-4">
                <div><label class="block text-xs font-semibold text-slate-600 mb-1">Tower Name</label><input type="text" name="tower_name" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400" required></div>
                <div><label class="block text-xs font-semibold text-slate-600 mb-1">Total Floors</label><input type="number" name="total_floors" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400" value="0"></div>
            </div>
          <?php if (!empty($_SESSION['flash_error'])): ?>
<div class="mx-6 mb-3 p-3 rounded-xl bg-red-50 border border-red-200 text-red-700 text-sm font-medium">
    <?php
    echo $_SESSION['flash_error'];
    unset($_SESSION['flash_error']);
    ?>
</div>
<?php endif; ?>

<?php if (!empty($_SESSION['flash_success'])): ?>
<div class="mx-6 mb-3 p-3 rounded-xl bg-green-50 border border-green-200 text-green-700 text-sm font-medium">
    <?php
    echo $_SESSION['flash_success'];
    unset($_SESSION['flash_success']);
    ?>
</div>
<?php endif; ?>

<div class="px-6 py-4 border-t border-slate-100 flex justify-end gap-2">
    <button type="button" onclick="closeGlobalAddFlatModal()" class="px-4 py-2 rounded-xl border border-slate-200 text-sm font-semibold">
        Cancel
    </button>

    <button type="submit" id="gaf_submit_btn" class="px-4 py-2 rounded-xl bg-emerald-500 text-white text-sm font-semibold">
        Add Flat
    </button>
</div>
        </form>
    </div>
</div>

<div id="editTowerModal" class="fixed inset-0 z-[9999] flex items-center justify-center hidden">
    <div class="absolute inset-0 bg-slate-900/50 backdrop-blur-sm" onclick="this.parentElement.classList.add('hidden')"></div>
    <div class="relative bg-white rounded-2xl shadow-2xl w-full max-w-md mx-4">
        <form method="POST">
            <input type="hidden" name="action" value="edit_tower">
            <input type="hidden" name="tower_id" id="edit_tower_id">
            <div class="px-6 py-4 border-b border-slate-100 flex items-center justify-between">
                <h3 class="text-sm font-bold text-slate-800">Edit Tower</h3>
                <button type="button" onclick="this.closest('[id]').classList.add('hidden')" class="text-slate-400"><i class="fa-solid fa-xmark"></i></button>
            </div>
            <div class="p-6 space-y-4">
                <div><label class="block text-xs font-semibold text-slate-600 mb-1">Tower Name</label><input type="text" name="tower_name" id="edit_tower_name" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400" required></div>
                <div><label class="block text-xs font-semibold text-slate-600 mb-1">Total Floors</label><input type="number" name="total_floors" id="edit_tower_floors" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400"></div>
            </div>
            <div class="px-6 py-4 border-t border-slate-100 flex justify-end gap-2">
                <button type="button" onclick="this.closest('[id]').classList.add('hidden')" class="px-4 py-2 rounded-xl border border-slate-200 text-sm font-semibold">Cancel</button>
                <button type="submit" class="px-4 py-2 rounded-xl bg-indigo-500 text-white text-sm font-semibold">Update Tower</button>
            </div>
        </form>
    </div>
</div>

<div id="editFlatModal" class="fixed inset-0 z-[9999] flex items-center justify-center hidden">
    <div class="absolute inset-0 bg-slate-900/50 backdrop-blur-sm" onclick="this.parentElement.classList.add('hidden')"></div>
    <div class="relative bg-white rounded-2xl shadow-2xl w-full max-w-md mx-4">
        <form method="POST">
            <input type="hidden" name="action" value="edit_flat">
            <input type="hidden" name="flat_id" id="edit_flat_id">
            <input type="hidden" name="tower_id" value="<?php echo $view_tower_id; ?>">
            <div class="px-6 py-4 border-b border-slate-100 flex items-center justify-between">
                <h3 class="text-sm font-bold text-slate-800">Edit Flat</h3>
                <button type="button" onclick="this.closest('[id]').classList.add('hidden')" class="text-slate-400"><i class="fa-solid fa-xmark"></i></button>
            </div>
            <div class="p-6 space-y-4">
                <div class="grid grid-cols-2 gap-4">
                    <div><label class="block text-xs font-semibold text-slate-600 mb-1">Flat Number</label><input type="text" name="flat_number" id="edit_flat_number" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400" required></div>
                    <div><label class="block text-xs font-semibold text-slate-600 mb-1">Floor</label><input type="number" name="floor" id="edit_flat_floor" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400"></div>
                </div>
                <div><label class="block text-xs font-semibold text-slate-600 mb-1">Status</label>
                    <select name="flat_status" id="edit_flat_status" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400">
                        <option value="vacant">Vacant</option><option value="occupied">Occupied</option><option value="locked">Locked</option>
                    </select>
                </div>
                <div class="grid grid-cols-2 gap-4">
                    <div><label class="block text-xs font-semibold text-slate-600 mb-1">Type</label><input type="text" name="flat_type" id="edit_flat_type" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400"></div>
                    <div><label class="block text-xs font-semibold text-slate-600 mb-1">Area (sqft)</label><input type="number" name="area_sqft" id="edit_flat_area" step="0.1" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400"></div>
                </div>
            </div>
            <div class="px-6 py-4 border-t border-slate-100 flex justify-end gap-2">
                <button type="button" onclick="this.closest('[id]').classList.add('hidden')" class="px-4 py-2 rounded-xl border border-slate-200 text-sm font-semibold">Cancel</button>
                <button type="submit" class="px-4 py-2 rounded-xl bg-indigo-500 text-white text-sm font-semibold">Update Flat</button>
            </div>
        </form>
    </div>
</div>

<div id="globalAddFlatModal" class="fixed inset-0 z-[9999] flex items-center justify-center hidden">
    <div class="absolute inset-0 bg-slate-900/50 backdrop-blur-sm" onclick="closeGlobalAddFlatModal()"></div>
    <div class="relative bg-white rounded-2xl shadow-2xl w-full max-w-md mx-4">
        <form method="POST" id="globalAddFlatForm" onsubmit="return validateGlobalFlatForm()">
            <input type="hidden" name="action" value="add_flat">
            <div class="px-6 py-4 border-b border-slate-100 flex items-center justify-between">
                <h3 class="text-sm font-bold text-slate-800">Add Flat</h3>
                <button type="button" onclick="closeGlobalAddFlatModal()" class="text-slate-400"><i class="fa-solid fa-xmark"></i></button>
            </div>
            <div class="p-6 space-y-4">
                <div><label class="block text-xs font-semibold text-slate-600 mb-1">Tower <span class="text-red-500">*</span></label>
                    <select name="tower_id" id="gaf_tower_id" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400" onchange="onGafTowerChange(this)">
                        <option value="" disabled selected>— Select Tower —</option>
                        <?php foreach ($towers as $t): ?><option value="<?php echo $t['id']; ?>" data-name="<?php echo htmlspecialchars($t['name']); ?>" data-max-floors="<?php echo intval($t['total_floors']); ?>"><?php echo htmlspecialchars($t['name']); ?></option><?php endforeach; ?>
                    </select>
                </div>
                <div id="gaf_fields" class="space-y-4 hidden">
                    <div><label class="block text-xs font-semibold text-slate-600 mb-1">Flat Number <span class="text-red-500">*</span></label><input type="text" name="flat_number" id="gaf_flat_number" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400" placeholder="e.g. 101"><p id="gaf_flatnumber_error" class="text-[11px] text-red-500 mt-1 hidden">Flat number is required.</p></div>
                 <div>
    <label class="block text-xs font-semibold text-slate-600 mb-1">
        Floor <span class="text-red-500">*</span>
        <span id="gaf_floor_hint_label" class="text-slate-400 font-normal ml-1 text-[11px]"></span>
    </label>

    <input type="number" name="floor" id="gaf_floor" min="0" value="0"
       class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400">

    <p id="gaf_floor_error" class="text-[12px] text-red-600 mt-1 hidden"></p>
</div>
                    <div><label class="block text-xs font-semibold text-slate-600 mb-1">Type</label><input type="text" name="flat_type" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400" placeholder="e.g. 2BHK"></div>
                    <div><label class="block text-xs font-semibold text-slate-600 mb-1">Area (sqft)</label><input type="number" name="area_sqft" step="0.01" value="0" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400"></div>
                </div>
            </div>
            <div class="px-6 py-4 border-t border-slate-100 flex justify-end gap-2">
                <button type="button" onclick="closeGlobalAddFlatModal()" class="px-4 py-2 rounded-xl border border-slate-200 text-sm font-semibold">Cancel</button>
                <button type="submit" id="gaf_submit_btn" class="px-4 py-2 rounded-xl bg-emerald-500 text-white text-sm font-semibold">Add Flat</button>
            </div>
        </form>
    </div>
</div>

<script src="https://code.jquery.com/jquery-3.6.0.min.js"></script>
<script>
$(document).ready(function() {
    $('.edit-tower').on('click', function(e) {
        e.preventDefault();
        $('#edit_tower_id').val($(this).data('id'));
        $('#edit_tower_name').val($(this).data('name'));
        $('#edit_tower_floors').val($(this).data('floors'));
        $('#editTowerModal').removeClass('hidden');
    });
    $('.edit-flat').on('click', function(e) {
        e.preventDefault();
        $('#edit_flat_id').val($(this).data('id'));
        $('#edit_flat_number').val($(this).data('number'));
        $('#edit_flat_floor').val($(this).data('floor'));
        $('#edit_flat_type').val($(this).data('type'));
        $('#edit_flat_area').val($(this).data('area'));
        $('#edit_flat_status').val($(this).data('status'));
        $('#editFlatModal').removeClass('hidden');
    });
});
var gafMaxFloors = 0;
function openGlobalAddFlatModal() {
    document.getElementById('gaf_tower_id').value = '';
    document.getElementById('gaf_fields').classList.add('hidden');
    document.getElementById('gaf_flat_number').value = '';
    document.getElementById('gaf_submit_btn').disabled = false; 
    document.getElementById('gaf_submit_btn').innerText = 'Add Flat';
    document.getElementById('globalAddFlatModal').classList.remove('hidden');
}
function closeGlobalAddFlatModal() { document.getElementById('globalAddFlatModal').classList.add('hidden'); }
function onGafTowerChange(sel) {
    var opt = sel.options[sel.selectedIndex];
    gafMaxFloors = parseInt(opt.getAttribute('data-max-floors')) || 0;
    var fields = document.getElementById('gaf_fields');
    var flatInput = document.getElementById('gaf_flat_number');
    var floorLabel = document.getElementById('gaf_floor_hint_label');
    if (sel.value) { fields.classList.remove('hidden'); flatInput.value = ''; floorLabel.textContent = gafMaxFloors > 0 ? '(max floor: ' + gafMaxFloors + ')' : ''; flatInput.focus(); } else { fields.classList.add('hidden'); }
}
function validateGafFloor(input, showError = false) {
    var floor = parseInt(input.value) || 0;
    var err = document.getElementById('gaf_floor_error');

    if (gafMaxFloors > 0 && floor > gafMaxFloors) {

        if (showError) {
            input.classList.add('border-red-400');
            err.innerText = 'This tower has only ' + gafMaxFloors + ' floors. You cannot add a flat on floor ' + floor + '.';
            err.classList.remove('hidden');
        }

        return false;
    }

    input.classList.remove('border-red-400');
    err.innerText = '';
    err.classList.add('hidden');
    return true;
}
function validateGlobalFlatForm() {
    var towerSel = document.getElementById('gaf_tower_id');
    var flatNum = document.getElementById('gaf_flat_number');
    var errEl = document.getElementById('gaf_flatnumber_error');
    var submitBtn = document.getElementById('gaf_submit_btn');
    var valid = true;
    if (!towerSel.value) valid = false;
    if (flatNum.value.trim() === '') { errEl.classList.remove('hidden'); valid = false; } else { errEl.classList.add('hidden'); }
 var floorInput = document.getElementById('gaf_floor');

if (!validateGafFloor(floorInput, true)) {
    valid = false;
}

if (valid) {
    submitBtn.disabled = true;
    submitBtn.innerText = 'Processing...';
}

    return valid;
}
</script>

<?php require_once 'includes/footer.php'; ?>