<?php
require_once 'includes/auth_check.php';
require_once __DIR__ . '/../include/dbconfig.php';
require_once __DIR__ . '/../include/helpers.php';

// Directory (relative to this file) where facility images are stored.
// Adjust this path if your project structure differs.
define('FACILITY_UPLOAD_DIR', __DIR__ . '/uploads/facilities/');
define('FACILITY_UPLOAD_URL', 'uploads/facilities/'); // used in <img src="">

if (!is_dir(FACILITY_UPLOAD_DIR)) {
    mkdir(FACILITY_UPLOAD_DIR, 0755, true);
}

/**
 * Handles an uploaded facility image.
 * Returns the stored filename on success, null if no file was uploaded,
 * or false on validation error.
 */
function handle_facility_image_upload($file) {
    if (!isset($file) || $file['error'] === UPLOAD_ERR_NO_FILE) {
        return null; // no file chosen, not an error
    }
    if ($file['error'] !== UPLOAD_ERR_OK) {
        return false;
    }

    $allowed = ['jpg' => 'image/jpeg', 'jpeg' => 'image/jpeg', 'png' => 'image/png', 'webp' => 'image/webp'];
    $ext = strtolower(pathinfo($file['name'], PATHINFO_EXTENSION));
    if (!array_key_exists($ext, $allowed)) {
        return false;
    }

    // Basic size limit: 5 MB
    if ($file['size'] > 5 * 1024 * 1024) {
        return false;
    }

    // Verify it's really an image
    $check = @getimagesize($file['tmp_name']);
    if ($check === false) {
        return false;
    }

    $new_name = 'fac_' . uniqid() . '_' . time() . '.' . $ext;
    $dest = FACILITY_UPLOAD_DIR . $new_name;

    if (!move_uploaded_file($file['tmp_name'], $dest)) {
        return false;
    }

    return $new_name;
}

function delete_facility_image($filename) {
    if (!empty($filename)) {
        $path = FACILITY_UPLOAD_DIR . $filename;
        if (is_file($path)) {
            @unlink($path);
        }
    }
}

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $action = $_POST['action'] ?? '';

    if ($action === 'add_facility') {
        $name = trim($_POST['fac_name'] ?? '');
        $description = trim($_POST['fac_description'] ?? '');
        $capacity = intval($_POST['fac_capacity'] ?? 0);

        $image_upload = handle_facility_image_upload($_FILES['fac_image'] ?? null);
        if ($image_upload === false) {
            $_SESSION['flash_error'] = 'Facility image upload failed. Please upload a JPG, PNG, or WEBP under 5MB.';
            header('Location: facilities.php' . (!empty($_POST['current_filter']) ? '?filter=' . $_POST['current_filter'] : ''));
            exit;
        }
        $image = $image_upload; // null if no file chosen

        if ($name !== '') {
            $stmt = $conn->prepare(
                "INSERT INTO tbl_facility (society_id, name, description, capacity, image)
                 VALUES (?, ?, ?, ?, ?)"
            );
            $stmt->bind_param('issis', $society_id, $name, $description, $capacity, $image);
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
            $image_upload = handle_facility_image_upload($_FILES['fac_image'] ?? null);
            if ($image_upload === false) {
                $_SESSION['flash_error'] = 'Facility image upload failed. Please upload a JPG, PNG, or WEBP under 5MB.';
                header('Location: facilities.php' . (!empty($_POST['current_filter']) ? '?filter=' . $_POST['current_filter'] : ''));
                exit;
            }

            if ($image_upload !== null) {
                // A new image was uploaded: fetch + delete the old file, then update with new name
                $stmt = $conn->prepare("SELECT image FROM tbl_facility WHERE id = ? AND society_id = ?");
                $stmt->bind_param('ii', $fac_id, $society_id);
                $stmt->execute();
                $old = $stmt->get_result()->fetch_assoc();
                $stmt->close();
                if ($old) {
                    delete_facility_image($old['image']);
                }

                $stmt = $conn->prepare(
                    "UPDATE tbl_facility SET name = ?, description = ?, capacity = ?, is_active = ?, image = ? WHERE id = ? AND society_id = ?"
                );
                $stmt->bind_param('ssiisii', $name, $description, $capacity, $is_active, $image_upload, $fac_id, $society_id);
            } else {
                // No new image chosen: keep the existing one
                $stmt = $conn->prepare(
                    "UPDATE tbl_facility SET name = ?, description = ?, capacity = ?, is_active = ? WHERE id = ? AND society_id = ?"
                );
                $stmt->bind_param('ssiiii', $name, $description, $capacity, $is_active, $fac_id, $society_id);
            }
            $stmt->execute();
            $stmt->close();
            $_SESSION['flash_success'] = 'Facility updated.';
        }
    } elseif ($action === 'delete_facility') {
        $fac_id = intval($_POST['fac_id'] ?? 0);
        if ($fac_id > 0) {
            $stmt = $conn->prepare("SELECT image FROM tbl_facility WHERE id = ? AND society_id = ?");
            $stmt->bind_param('ii', $fac_id, $society_id);
            $stmt->execute();
            $row = $stmt->get_result()->fetch_assoc();
            $stmt->close();

            $stmt = $conn->prepare("DELETE FROM tbl_facility WHERE id = ? AND society_id = ?");
            $stmt->bind_param('ii', $fac_id, $society_id);
            $stmt->execute();
            $stmt->close();

            if ($row) {
                delete_facility_image($row['image']);
            }
            $_SESSION['flash_success'] = 'Facility deleted.';
        }
    } elseif ($action === 'approve_booking') {
        $booking_id = intval($_POST['booking_id'] ?? 0);
        if ($booking_id > 0) {
            $stmt = $conn->prepare("UPDATE tbl_facility_booking fb JOIN tbl_facility fac ON fb.facility_id = fac.id SET fb.status = 'approved' WHERE fb.id = ? AND fac.society_id = ?");
            $stmt->bind_param('ii', $booking_id, $society_id);
            $stmt->execute();
            $stmt->close();
            $_SESSION['flash_success'] = 'Booking approved.';
        }
    } elseif ($action === 'reject_booking') {
        $booking_id = intval($_POST['booking_id'] ?? 0);
        if ($booking_id > 0) {
            $stmt = $conn->prepare("UPDATE tbl_facility_booking fb JOIN tbl_facility fac ON fb.facility_id = fac.id SET fb.status = 'rejected' WHERE fb.id = ? AND fac.society_id = ?");
            $stmt->bind_param('ii', $booking_id, $society_id);
            $stmt->execute();
            $stmt->close();
            $_SESSION['flash_success'] = 'Booking rejected.';
        }
    }

    $redirect_filter = $_POST['current_filter'] ?? '';
    header('Location: facilities.php' . ($redirect_filter ? '?filter=' . $redirect_filter : ''));
    exit;
}

$filter = $_GET['filter'] ?? 'facilities';

if (!in_array($filter, ['facilities', 'all_facilities', 'pending', 'approved', 'today'])) {
    $filter = 'facilities';
}

// Get facilities
if ($filter === 'facilities') {
    // Default cards: newest facility first
    $stmt = $conn->prepare("SELECT * FROM tbl_facility WHERE society_id = ? ORDER BY id DESC");
} else {
    // All facilities list/card view: old to new
    $stmt = $conn->prepare("SELECT * FROM tbl_facility WHERE society_id = ? ORDER BY id ASC");
}
$stmt->bind_param('i', $society_id);
$stmt->execute();
$facilities = $stmt->get_result()->fetch_all(MYSQLI_ASSOC);
$stmt->close();

// Stats for top cards
$stmt = $conn->prepare("SELECT COUNT(*) as cnt FROM tbl_facility WHERE society_id = ?");
$stmt->bind_param('i', $society_id); $stmt->execute(); $stat_facilities = $stmt->get_result()->fetch_assoc()['cnt']; $stmt->close();

$stmt = $conn->prepare("SELECT COUNT(*) as cnt FROM tbl_facility_booking fb JOIN tbl_facility fac ON fb.facility_id = fac.id WHERE fac.society_id = ? AND fb.status = 'pending'");
$stmt->bind_param('i', $society_id); $stmt->execute(); $stat_pending_bookings = $stmt->get_result()->fetch_assoc()['cnt']; $stmt->close();

$stmt = $conn->prepare("SELECT COUNT(*) as cnt FROM tbl_facility_booking fb JOIN tbl_facility fac ON fb.facility_id = fac.id WHERE fac.society_id = ? AND fb.status = 'approved'");
$stmt->bind_param('i', $society_id); $stmt->execute(); $stat_approved_bookings = $stmt->get_result()->fetch_assoc()['cnt']; $stmt->close();

$stmt = $conn->prepare("SELECT COUNT(*) as cnt FROM tbl_facility_booking fb JOIN tbl_facility fac ON fb.facility_id = fac.id WHERE fac.society_id = ? AND DATE(fb.booking_date) = CURDATE()");
$stmt->bind_param('i', $society_id); $stmt->execute(); $stat_today_bookings = $stmt->get_result()->fetch_assoc()['cnt']; $stmt->close();

// Fetch bookings based on filter
$bookings = [];
if (in_array($filter, ['pending', 'approved', 'today'])) {
    $booking_query = "SELECT fb.id, fb.booking_date, fb.status,
       u.name as resident_name, 
       f.flat_number,
       t.name as tower_name,
       fac.name as facility_name
FROM tbl_facility_booking fb
JOIN tbl_facility fac ON fb.facility_id = fac.id
JOIN tbl_resident r ON fb.resident_id = r.id
JOIN tbl_user u ON r.user_id = u.id
JOIN tbl_flat f ON r.flat_id = f.id
JOIN tbl_tower t ON f.tower_id = t.id
WHERE fac.society_id = ?";

    if ($filter === 'pending') {
        $booking_query .= " AND fb.status = 'pending'";
    } elseif ($filter === 'approved') {
        $booking_query .= " AND fb.status = 'approved'";
    } elseif ($filter === 'today') {
        $booking_query .= " AND DATE(fb.booking_date) = CURDATE()";
    }

    $booking_query .= " ORDER BY fb.booking_date DESC";

    $stmt = $conn->prepare($booking_query);
    $stmt->bind_param('i', $society_id);
    $stmt->execute();
    $bookings = $stmt->get_result()->fetch_all(MYSQLI_ASSOC);
    $stmt->close();
}

require_once 'includes/header.php';
require_once 'includes/sidebar.php';
?>

<?php if (!empty($_SESSION['flash_error'])): ?>
    <div class="mb-4 px-4 py-3 rounded-xl bg-red-50 border border-red-200 text-red-600 text-sm">
        <?php echo htmlspecialchars($_SESSION['flash_error']); unset($_SESSION['flash_error']); ?>
    </div>
<?php endif; ?>

<div class="flex items-center justify-between mb-6">
    <div>
        <h1 class="text-xl font-bold text-slate-800">Facilities</h1>
        <p class="text-sm text-slate-500 mt-0.5">Manage amenities</p>
    </div>
    <button class="px-4 py-2 rounded-xl bg-indigo-500 text-white text-sm font-semibold hover:bg-indigo-600" onclick="document.getElementById('addFacilityModal').classList.remove('hidden')">
        <i class="fa-solid fa-plus mr-1.5"></i>Add Facility
    </button>
</div>

<div class="grid grid-cols-2 md:grid-cols-4 gap-4 mb-6">
    <?php
    // ✅ CHANGED: Total Facilities now links to all_facilities (list view)
    $fac_stats = [
        ['Total Facilities',  $stat_facilities,        'fa-building-columns', 'text-indigo-600',  'bg-indigo-50',  'border-indigo-200',  'hover:bg-indigo-50/60',  'hover:border-indigo-400',  'group-hover:bg-indigo-600 group-hover:text-white',  'facilities.php?filter=all_facilities'],
        ['Pending Bookings',  $stat_pending_bookings,  'fa-clock',            'text-amber-600',   'bg-amber-50',   'border-amber-200',   'hover:bg-amber-50/60',   'hover:border-amber-400',   'group-hover:bg-amber-600 group-hover:text-white',   'facilities.php?filter=pending'],
        ['Approved',          $stat_approved_bookings, 'fa-circle-check',     'text-emerald-600', 'bg-emerald-50', 'border-emerald-200', 'hover:bg-emerald-50/60', 'hover:border-emerald-400', 'group-hover:bg-emerald-600 group-hover:text-white', 'facilities.php?filter=approved'],
        ["Today's Bookings",  $stat_today_bookings,    'fa-calendar-day',     'text-blue-600',    'bg-blue-50',    'border-blue-200',    'hover:bg-blue-50/60',    'hover:border-blue-400',    'group-hover:bg-blue-600 group-hover:text-white',    'facilities.php?filter=today'],
    ];
    foreach ($fac_stats as $s): ?>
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

<?php if ($filter === 'facilities'): ?>
<!-- ✅ Default view: Show only first 3 facility cards + View All button -->
<div class="bg-white rounded-xl border border-slate-100 overflow-hidden shadow-md mb-6">
    <div class="flex items-center justify-between px-5 py-4 border-b border-slate-100">
        <h2 class="text-sm font-bold text-slate-700 uppercase tracking-widest m-0">Facilities</h2>
        <?php if (count($facilities) > 3): ?>
            <a href="facilities.php?filter=all_facilities" class="text-xs font-semibold text-indigo-600 hover:text-indigo-700 no-underline flex items-center gap-1">
                View All <i class="fa-solid fa-arrow-right text-[10px]"></i>
            </a>
        <?php endif; ?>
    </div>
    <div class="p-4 flex flex-wrap gap-4">
        <?php foreach (array_slice($facilities, 0, 3) as $fac): ?>
            <div class="bg-white rounded-xl border border-slate-200 overflow-hidden shadow-md hover:shadow-lg hover:-translate-y-0.5 transition-all w-full md:w-[31%] lg:w-[23%] <?php echo !$fac['is_active'] ? 'opacity-60' : ''; ?>">
                <?php if (!empty($fac['image'])): ?>
                    <div class="w-full h-32 bg-slate-100 overflow-hidden">
                        <img src="<?php echo FACILITY_UPLOAD_URL . htmlspecialchars($fac['image']); ?>"
                             alt="<?php echo htmlspecialchars($fac['name']); ?>"
                             class="w-full h-full object-cover cursor-pointer hover:opacity-90 transition-opacity"
                             onclick="openImageLightbox(this.src, '<?php echo htmlspecialchars(addslashes($fac['name'])); ?>')">
                    </div>
                <?php else: ?>
                    <div class="w-full h-32 bg-slate-50 flex items-center justify-center text-slate-300">
                        <i class="fa-solid fa-image text-2xl"></i>
                    </div>
                <?php endif; ?>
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
                                data-active="<?php echo $fac['is_active']; ?>"
                                data-image="<?php echo htmlspecialchars($fac['image'] ?? ''); ?>">
                            <i class="fas fa-edit"></i>
                        </button>
                        <form method="POST" class="inline">
                            <input type="hidden" name="action" value="delete_facility">
                            <input type="hidden" name="fac_id" value="<?php echo $fac['id']; ?>">
                            <input type="hidden" name="current_filter" value="facilities">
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
            <p class="text-sm text-slate-400 px-1 py-6 w-full text-center">No facilities added yet.</p>
        <?php endif; ?>
    </div>
</div>
<?php endif; ?>

<?php if ($filter === 'all_facilities'): ?>
<!-- ✅ All Facilities: List/table format -->
<div class="bg-white rounded-xl border border-slate-100 overflow-hidden shadow-md mb-6">
    <div class="flex items-center gap-3 px-5 py-4 border-b border-slate-100">
        <a href="facilities.php" class="text-slate-400 hover:text-indigo-600 no-underline flex items-center transition-colors">
            <i class="fa-solid fa-arrow-left text-sm"></i>
        </a>
        <h2 class="text-sm font-bold text-slate-700 uppercase tracking-widest m-0">All Facilities</h2>
    </div>
    <div class="overflow-x-auto">
        <table class="w-full">
            <thead>
                <tr class="border-b border-slate-100 bg-slate-50/60">
                    <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-3 text-left">Sr No.</th>
                    <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-3 text-left">Image</th>
                    <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-3 text-left">Name</th>
                    <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-3 text-left">Description</th>
                    <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-3 text-left">Capacity</th>
                    <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-3 text-left">Status</th>
                    <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-3 text-left">Actions</th>
                </tr>
            </thead>
            <tbody>
                <?php if (empty($facilities)): ?>
                    <tr><td colspan="7" class="px-5 py-10 text-center text-slate-400 text-sm">No facilities found.</td></tr>
                <?php else: ?>
                    <?php foreach ($facilities as $i => $fac): ?>
                    <tr class="border-b border-slate-50 hover:bg-slate-50/50 <?php echo !$fac['is_active'] ? 'opacity-60' : ''; ?>">
                        <td class="px-5 py-3 text-sm text-slate-500"><?php echo $i + 1; ?></td>
                        <td class="px-5 py-3">
                            <?php if (!empty($fac['image'])): ?>
                                <img src="<?php echo FACILITY_UPLOAD_URL . htmlspecialchars($fac['image']); ?>"
                                     alt="<?php echo htmlspecialchars($fac['name']); ?>"
                                     class="w-12 h-12 rounded-lg object-cover border border-slate-200 cursor-pointer hover:opacity-80 transition-opacity"
                                     onclick="openImageLightbox(this.src, '<?php echo htmlspecialchars(addslashes($fac['name'])); ?>')">
                            <?php else: ?>
                                <div class="w-12 h-12 rounded-lg bg-slate-50 border border-slate-200 flex items-center justify-center text-slate-300">
                                    <i class="fa-solid fa-image text-sm"></i>
                                </div>
                            <?php endif; ?>
                        </td>
                        <td class="px-5 py-3 text-sm text-slate-800 font-medium"><?php echo htmlspecialchars($fac['name']); ?></td>
                        <td class="px-5 py-3 text-sm text-slate-500 max-w-xs truncate"><?php echo htmlspecialchars($fac['description'] ?? '—'); ?></td>
                        <td class="px-5 py-3 text-sm text-slate-600">
                            <?php echo $fac['capacity'] > 0 ? '<i class="fas fa-users mr-1 text-slate-400"></i>' . $fac['capacity'] : '—'; ?>
                        </td>
                        <td class="px-5 py-3 text-sm">
                            <?php if ($fac['is_active']): ?>
                                <span class="inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-semibold bg-emerald-50 text-emerald-700">Active</span>
                            <?php else: ?>
                                <span class="inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-semibold bg-slate-100 text-slate-500">Inactive</span>
                            <?php endif; ?>
                        </td>
                        <td class="px-5 py-3 text-sm">
                            <div class="flex items-center gap-2">
                                <button class="px-2 py-1 rounded-lg border border-indigo-200 text-indigo-600 text-xs hover:bg-indigo-50 edit-facility"
                                        data-id="<?php echo $fac['id']; ?>"
                                        data-name="<?php echo htmlspecialchars($fac['name']); ?>"
                                        data-description="<?php echo htmlspecialchars($fac['description'] ?? ''); ?>"
                                        data-capacity="<?php echo $fac['capacity']; ?>"
                                        data-active="<?php echo $fac['is_active']; ?>"
                                        data-image="<?php echo htmlspecialchars($fac['image'] ?? ''); ?>">
                                    <i class="fas fa-edit"></i>
                                </button>
                                <form method="POST" class="inline">
                                    <input type="hidden" name="action" value="delete_facility">
                                    <input type="hidden" name="fac_id" value="<?php echo $fac['id']; ?>">
                                    <input type="hidden" name="current_filter" value="all_facilities">
                                    <button type="submit" class="px-2 py-1 rounded-lg border border-red-200 text-red-500 text-xs hover:bg-red-50"
                                            onclick="return confirm('Delete this facility?')">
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
<?php endif; ?>

<?php if (in_array($filter, ['pending', 'approved', 'today'])): ?>
<?php
$filter_labels = [
    'pending'  => ['label' => 'Pending Bookings',  'icon' => 'fa-clock'],
    'approved' => ['label' => 'Approved Bookings', 'icon' => 'fa-circle-check'],
    'today'    => ['label' => "Today's Bookings",  'icon' => 'fa-calendar-day'],
];
$fl = $filter_labels[$filter];
?>

<div class="bg-white rounded-xl border border-slate-100 overflow-hidden shadow-md">
    <div class="flex items-center gap-3 px-5 py-4 border-b border-slate-100">
        <a href="facilities.php" class="text-slate-400 hover:text-indigo-600 no-underline flex items-center transition-colors">
            <i class="fa-solid fa-arrow-left text-sm"></i>
        </a>
        <h2 class="text-sm font-bold text-slate-700 uppercase tracking-widest m-0">
            <?php echo $fl['label']; ?>
        </h2>
    </div>
    <div class="overflow-x-auto">
        <table class="w-full">
            <thead>
                <tr class="border-b border-slate-100 bg-slate-50/60">
                    <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-3 text-left">Sr No.</th>
                    <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-3 text-left">Resident Name</th>
                    <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-3 text-left">Flat No.</th>
                    <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-3 text-left">Tower</th>
                    <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-3 text-left">Facility</th>
                    <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-3 text-left">Booking Date</th>
                    <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-3 text-left">Status</th>
                    <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-3 text-left">Action</th>
                </tr>
            </thead>
            <tbody>
                <?php if (empty($bookings)): ?>
                    <tr><td colspan="8" class="px-5 py-10 text-center text-slate-400 text-sm">No bookings found for this category.</td></tr>
                <?php else: ?>
                    <?php foreach ($bookings as $i => $b): ?>
                    <tr class="border-b border-slate-50 hover:bg-slate-50/50">
                        <td class="px-5 py-3 text-sm text-slate-500"><?php echo $i + 1; ?></td>
                        <td class="px-5 py-3 text-sm text-slate-800 font-medium"><?php echo htmlspecialchars($b['resident_name']); ?></td>
                        <td class="px-5 py-3 text-sm text-slate-600"><?php echo htmlspecialchars($b['flat_number'] ?? 'N/A'); ?></td>
                        <td class="px-5 py-3 text-sm text-slate-600"><?php echo htmlspecialchars($b['tower_name'] ?? 'N/A'); ?></td>
                        <td class="px-5 py-3 text-sm text-slate-600"><?php echo htmlspecialchars($b['facility_name']); ?></td>
                        <td class="px-5 py-3 text-sm text-slate-500"><?php echo date('d M Y', strtotime($b['booking_date'])); ?></td>
                        <td class="px-5 py-3 text-sm">
                            <?php
                            $status_colors = ['pending' => 'bg-amber-50 text-amber-700', 'approved' => 'bg-emerald-50 text-emerald-700', 'rejected' => 'bg-red-50 text-red-600'];
                            $sc = $status_colors[$b['status']] ?? 'bg-slate-100 text-slate-500';
                            ?>
                            <span class="inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-semibold <?php echo $sc; ?>"><?php echo ucfirst($b['status']); ?></span>
                        </td>
                        <td class="px-5 py-3 text-sm">
                            <div class="flex items-center gap-2">
                                <?php if ($b['status'] === 'pending'): ?>
                                    <form method="POST" class="inline">
                                        <input type="hidden" name="action" value="approve_booking">
                                        <input type="hidden" name="booking_id" value="<?php echo $b['id']; ?>">
                                        <input type="hidden" name="current_filter" value="<?php echo $filter; ?>">
                                        <button type="submit" class="inline-flex items-center gap-1.5 px-3 py-1.5 rounded-lg bg-emerald-500 hover:bg-emerald-600 text-white text-[10px] font-bold uppercase tracking-tight shadow-sm" onclick="return confirm('Approve this booking?')">
                                            <i class="fa-solid fa-check"></i> Approve
                                        </button>
                                    </form>
                                    <form method="POST" class="inline">
                                        <input type="hidden" name="action" value="reject_booking">
                                        <input type="hidden" name="booking_id" value="<?php echo $b['id']; ?>">
                                        <input type="hidden" name="current_filter" value="<?php echo $filter; ?>">
                                        <button type="submit" class="inline-flex items-center gap-1.5 px-3 py-1.5 rounded-lg bg-red-500 hover:bg-red-600 text-white text-[10px] font-bold uppercase tracking-tight shadow-sm" onclick="return confirm('Reject this booking?')">
                                            <i class="fa-solid fa-xmark"></i> Reject
                                        </button>
                                    </form>
                                <?php else: ?>
                                    <span class="text-xs text-slate-400 italic">Action Completed</span>
                                <?php endif; ?>
                            </div>
                        </td>
                    </tr>
                    <?php endforeach; ?>
                <?php endif; ?>
            </tbody>
        </table>
    </div>
</div>
<?php endif; ?>

<div class="fixed inset-0 z-[9999] flex items-center justify-center hidden" id="addFacilityModal">
    <div class="absolute inset-0 bg-slate-900/50 backdrop-blur-sm" onclick="this.parentElement.classList.add('hidden')"></div>
    <div class="relative bg-white rounded-2xl shadow-2xl w-full max-w-md mx-4">
<form method="POST" enctype="multipart/form-data" onsubmit="return showAdding(this)">
                <input type="hidden" name="action" value="add_facility">
                <input type="hidden" name="current_filter" value="<?php echo $filter; ?>">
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
                    <div>
                        <label class="block text-xs font-semibold text-slate-600 mb-1">Image</label>
                        <input type="file" name="fac_image" accept=".jpg,.jpeg,.png,.webp" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 focus:ring-2 focus:ring-indigo-500/10">
                        <p class="text-[11px] text-slate-400 mt-1">JPG, PNG or WEBP, up to 5MB.</p>
                    </div>
                </div>
                <div class="modal-footer border-t border-slate-100 px-5 py-3">
                    <button type="button" class="px-4 py-2 rounded-xl border border-slate-200 text-slate-600 text-sm font-semibold hover:bg-slate-50" onclick="this.closest('[id]').classList.add('hidden')">Cancel</button>
<button type="submit" class="px-4 py-2 rounded-xl bg-indigo-500 text-white text-sm font-semibold hover:bg-indigo-600">
    Add Facility
</button>
                </div>
            </form>
    </div>
</div>

<div class="fixed inset-0 z-[9999] flex items-center justify-center hidden" id="editFacilityModal">
    <div class="absolute inset-0 bg-slate-900/50 backdrop-blur-sm" onclick="this.parentElement.classList.add('hidden')"></div>
    <div class="relative bg-white rounded-2xl shadow-2xl w-full max-w-md mx-4">
<form method="POST" enctype="multipart/form-data" onsubmit="return showSaving(this)">
                <input type="hidden" name="action" value="edit_facility">
                <input type="hidden" name="fac_id" id="edit_fac_id">
                <input type="hidden" name="current_filter" value="facilities">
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
                    <div>
                        <label class="block text-xs font-semibold text-slate-600 mb-1">Current Image</label>
                        <div id="edit_fac_current_image_wrap" class="mb-2 hidden">
                            <img id="edit_fac_current_image" src="" alt="" class="w-20 h-20 rounded-lg object-cover border border-slate-200">
                        </div>
                        <input type="file" name="fac_image" accept=".jpg,.jpeg,.png,.webp" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 focus:ring-2 focus:ring-indigo-500/10">
                        <p class="text-[11px] text-slate-400 mt-1">Leave empty to keep the current image. JPG, PNG or WEBP, up to 5MB.</p>
                    </div>
                    <div class="flex items-center gap-2">
                        <input type="checkbox" name="is_active" id="edit_fac_active" class="rounded border-slate-300 text-indigo-500 focus:ring-indigo-500" value="1">
                        <label for="edit_fac_active" class="text-sm text-slate-600">Active</label>
                    </div>
                </div>
                <div class="modal-footer border-t border-slate-100 px-5 py-3">
                    <button type="button" class="px-4 py-2 rounded-xl border border-slate-200 text-slate-600 text-sm font-semibold hover:bg-slate-50" onclick="this.closest('[id]').classList.add('hidden')">Cancel</button>
                   <button type="submit" class="px-4 py-2 rounded-xl bg-indigo-500 text-white text-sm font-semibold hover:bg-indigo-600">
    Save Changes
</button>
                </div>
            </form>
    </div>
</div>

<div class="fixed inset-0 z-[10000] flex items-center justify-center hidden" id="imageLightbox" onclick="closeImageLightbox()">
    <div class="absolute inset-0 bg-slate-900/80 backdrop-blur-sm"></div>
    <div class="relative max-w-3xl max-h-[85vh] mx-4">
        <button type="button" onclick="closeImageLightbox()" class="absolute -top-10 right-0 text-white/80 hover:text-white text-2xl">
            <i class="fa-solid fa-xmark"></i>
        </button>
        <img id="lightbox_image" src="" alt="" class="max-w-full max-h-[85vh] rounded-xl shadow-2xl object-contain">
        <p id="lightbox_caption" class="text-center text-white/90 text-sm mt-3"></p>
    </div>
</div>

<?php require_once 'includes/footer.php'; ?>
<script>
const FACILITY_UPLOAD_URL = <?php echo json_encode(FACILITY_UPLOAD_URL); ?>;

$(document).ready(function() {
    $('.edit-facility').on('click', function() {
        $('#edit_fac_id').val($(this).data('id'));
        $('#edit_fac_name').val($(this).data('name'));
        $('#edit_fac_description').val($(this).data('description'));
        $('#edit_fac_capacity').val($(this).data('capacity'));
        $('#edit_fac_active').prop('checked', $(this).data('active') == 1);

        const image = $(this).data('image');
        if (image) {
            $('#edit_fac_current_image').attr('src', FACILITY_UPLOAD_URL + image);
            $('#edit_fac_current_image_wrap').removeClass('hidden');
        } else {
            $('#edit_fac_current_image_wrap').addClass('hidden');
        }

        $('#editFacilityModal').removeClass('hidden');
    });
});

function openImageLightbox(src, caption) {
    document.getElementById('lightbox_image').src = src;
    document.getElementById('lightbox_caption').textContent = caption || '';
    document.getElementById('imageLightbox').classList.remove('hidden');
}

function closeImageLightbox() {
    document.getElementById('imageLightbox').classList.add('hidden');
    document.getElementById('lightbox_image').src = '';
}

document.addEventListener('keydown', function (e) {
    if (e.key === 'Escape') {
        closeImageLightbox();
    }
});

function showAdding(form) {
    const btn = form.querySelector('button[type="submit"]');

    btn.disabled = true;
    btn.innerHTML = '<i class="fa-solid fa-spinner fa-spin mr-1.5"></i> Adding...';

    setTimeout(function () {
        HTMLFormElement.prototype.submit.call(form);
    }, 300);

    return false;
}

function showSaving(form) {
    const btn = form.querySelector('button[type="submit"]');

    btn.disabled = true;
    btn.innerHTML = '<i class="fa-solid fa-spinner fa-spin mr-1.5"></i> Saving...';

    setTimeout(function () {
        HTMLFormElement.prototype.submit.call(form);
    }, 300);

    return false;
}
</script>