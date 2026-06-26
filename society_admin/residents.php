<?php
require_once 'includes/auth_check.php';
require_once __DIR__ . '/../include/dbconfig.php';
require_once __DIR__ . '/../include/helpers.php';

// Define session variables
$society_id = $_SESSION['society_id'] ?? 0;
$admin_id = $_SESSION['user_id'] ?? 0;

/**
 * Share all common Tuya-bound access points in the society to a user.
 */
function autoShareCommonDevices($conn, $userId, $societyId) {
    $stmt = $conn->prepare(
        "SELECT id, tuya_device_id FROM tbl_access_point 
         WHERE society_id = ? AND is_common = 1 
           AND tuya_device_id IS NOT NULL AND status = 'active'"
    );
    $stmt->bind_param('i', $societyId);
    $stmt->execute();
    $result = $stmt->get_result();

    while ($ap = $result->fetch_assoc()) {
        $shareStmt = $conn->prepare(
            "INSERT INTO tbl_tuya_device_share 
                (access_point_id, shared_to_user_id, tuya_device_id, status) 
             VALUES (?, ?, ?, 'active') 
             ON DUPLICATE KEY UPDATE status = 'active', revoked_at = NULL"
        );
        $apId = (int)$ap['id'];
        $tuyaDevId = $ap['tuya_device_id'];
        $shareStmt->bind_param('iis', $apId, $userId, $tuyaDevId);
        $shareStmt->execute();
        $shareStmt->close();
    }
    $stmt->close();
}

/**
 * Revoke all Tuya device shares for a user in a society.
 */
function revokeAllShares($conn, $userId, $societyId) {
    $stmt = $conn->prepare(
        "UPDATE tbl_tuya_device_share tds
         INNER JOIN tbl_access_point ap ON ap.id = tds.access_point_id
         SET tds.status = 'revoked', tds.revoked_at = NOW()
         WHERE tds.shared_to_user_id = ? AND ap.society_id = ? AND tds.status = 'active'"
    );
    $stmt->bind_param('ii', $userId, $societyId);
    $stmt->execute();
    $stmt->close();
}

// Handle approve/reject/delete/edit
if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $action = $_POST['action'] ?? '';
    $resident_id = intval($_POST['resident_id'] ?? 0);

    if ($action === 'delete' && $resident_id > 0) {
        $stmt = $conn->prepare("SELECT id, user_id, flat_id FROM tbl_resident WHERE id = ? AND society_id = ?");
        $stmt->bind_param('ii', $resident_id, $society_id);
        $stmt->execute();
        $delRes = $stmt->get_result()->fetch_assoc();
        $stmt->close();

        if ($delRes) {
            $u_id = (int)$delRes['user_id'];
            $f_id = (int)$delRes['flat_id'];

            $conn->begin_transaction();
            try {
                // 1. Revoke Tuya shares
                revokeAllShares($conn, $u_id, $society_id);

                // 2. Delete vehicles
                $stmtV = $conn->prepare("DELETE FROM tbl_vehicle WHERE resident_id = ?");
                $stmtV->bind_param('i', $resident_id);
                $stmtV->execute();
                $stmtV->close();

                // 3. Mark flat as vacant
                $stmtF = $conn->prepare("UPDATE tbl_flat SET status = 'vacant' WHERE id = ?");
                $stmtF->bind_param('i', $f_id);
                $stmtF->execute();
                $stmtF->close();

                // 4. Delete from tbl_resident
                $stmtR = $conn->prepare("DELETE FROM tbl_resident WHERE id = ? AND society_id = ?");
                $stmtR->bind_param('ii', $resident_id, $society_id);
                $stmtR->execute();
                $stmtR->close();

                // 5. Delete user account
                $stmtU = $conn->prepare("DELETE FROM tbl_user WHERE id = ?");
                $stmtU->bind_param('i', $u_id);
                $stmtU->execute();
                $stmtU->close();

                $conn->commit();
                $_SESSION['flash_success'] = 'Resident and User account deleted successfully.';
            } catch (Exception $e) {
                $conn->rollback();
                $_SESSION['flash_error'] = 'Delete failed: ' . $e->getMessage();
            }
        } else {
            $_SESSION['flash_error'] = 'Resident not found.';
        }
        header('Location: residents.php?' . http_build_query($_GET));
        exit;
    }

    // Handle Edit/Update
    if ($action === 'edit_save' && $resident_id > 0) {
        $name          = trim($_POST['name'] ?? '');
        $phone         = trim($_POST['phone'] ?? '');
        $email         = trim($_POST['email'] ?? '');
        $resident_type = trim($_POST['resident_type'] ?? '');

        $stmt = $conn->prepare("SELECT user_id FROM tbl_resident WHERE id = ? AND society_id = ?");
        $stmt->bind_param('ii', $resident_id, $society_id);
        $stmt->execute();
        $editRes = $stmt->get_result()->fetch_assoc();
        $stmt->close();

        if ($editRes) {
            $u_id = (int)$editRes['user_id'];
            $conn->begin_transaction();
            try {
                $stmtU = $conn->prepare("UPDATE tbl_user SET name = ?, phone = ?, email = ?, updated_at = NOW() WHERE id = ?");
                $stmtU->bind_param('sssi', $name, $phone, $email, $u_id);
                $stmtU->execute();
                $stmtU->close();

                $stmtR = $conn->prepare("UPDATE tbl_resident SET resident_type = ?, updated_at = NOW() WHERE id = ? AND society_id = ?");
                $stmtR->bind_param('sii', $resident_type, $resident_id, $society_id);
                $stmtR->execute();
                $stmtR->close();

                $conn->commit();
                $_SESSION['flash_success'] = 'Resident updated successfully.';
            } catch (Exception $e) {
                $conn->rollback();
                $_SESSION['flash_error'] = 'Update failed: ' . $e->getMessage();
            }
        } else {
            $_SESSION['flash_error'] = 'Resident not found.';
        }
        header('Location: residents.php?' . http_build_query($_GET));
        exit;
    }

    if ($resident_id > 0 && in_array($action, ['approve', 'reject'])) {
        $new_status = ($action === 'approve') ? 'approved' : 'rejected';
        $stmt = $conn->prepare("SELECT id, flat_id, user_id FROM tbl_resident WHERE id = ? AND society_id = ?");
        $stmt->bind_param('ii', $resident_id, $society_id);
        $stmt->execute();
        $res = $stmt->get_result()->fetch_assoc();
        $stmt->close();

        if ($res) {
            $stmt = $conn->prepare("UPDATE tbl_resident SET status = ?, approved_by = ?, updated_at = NOW() WHERE id = ?");
            $stmt->bind_param('sii', $new_status, $admin_id, $resident_id);
            $stmt->execute();
            $stmt->close();

            if ($action === 'approve') {
                $stmt = $conn->prepare("UPDATE tbl_flat SET status = 'occupied' WHERE id = ?");
                $stmt->bind_param('i', $res['flat_id']);
                $stmt->execute();
                $stmt->close();
                autoShareCommonDevices($conn, (int)$res['user_id'], $society_id);
            }

            if ($action === 'reject') {
                revokeAllShares($conn, (int)$res['user_id'], $society_id);
            }
            $_SESSION['flash_success'] = 'Resident ' . $action . 'd successfully.';
        } else {
            $_SESSION['flash_error'] = 'Resident not found.';
        }
    }
    header('Location: residents.php?' . http_build_query($_GET));
    exit;
}

// AJAX: Lock history
if (isset($_GET['ajax']) && $_GET['ajax'] === 'lock_history') {
    $flat_id = intval($_GET['flat_id'] ?? 0);
    header('Content-Type: application/json');
    if ($flat_id <= 0) { echo json_encode(['error' => 'Invalid flat_id']); exit; }

    $stmt = $conn->prepare("SELECT ap.name, ap.device_category, ap.bound_at, ap.tuya_device_id, u.name AS bound_by_name FROM tbl_access_point ap LEFT JOIN tbl_user u ON ap.bound_by = u.id WHERE ap.flat_id = ? AND ap.tuya_device_id IS NOT NULL ORDER BY ap.bound_at DESC");
    $stmt->bind_param('i', $flat_id); $stmt->execute();
    $devices = $stmt->get_result()->fetch_all(MYSQLI_ASSOC); $stmt->close();

    $stmt = $conn->prepare("SELECT al.access_type, al.status, al.timestamp, al.direction, u.name AS user_name, v.name AS visitor_name, ap.name AS access_point_name FROM tbl_access_point ap JOIN tbl_access_log al ON al.access_point_id = ap.id LEFT JOIN tbl_user u ON al.user_id = u.id LEFT JOIN tbl_visitor v ON al.visitor_id = v.id WHERE ap.flat_id = ? ORDER BY al.timestamp DESC LIMIT 50");
    $stmt->bind_param('i', $flat_id); $stmt->execute();
    $logs = $stmt->get_result()->fetch_all(MYSQLI_ASSOC); $stmt->close();

    echo json_encode(['devices' => $devices, 'logs' => $logs]);
    exit;
}

// AJAX: Get resident data for edit modal
if (isset($_GET['ajax']) && $_GET['ajax'] === 'get_resident') {
    $r_id = intval($_GET['resident_id'] ?? 0);
    header('Content-Type: application/json');
    if ($r_id <= 0) { echo json_encode(['error' => 'Invalid resident_id']); exit; }

    $stmt = $conn->prepare(
        "SELECT r.id, r.resident_type, r.status, u.name, u.phone, u.email, 
                f.flat_number, tw.name AS tower_name
         FROM tbl_resident r
         JOIN tbl_user u ON r.user_id = u.id
         JOIN tbl_flat f ON r.flat_id = f.id
         JOIN tbl_tower tw ON f.tower_id = tw.id
         WHERE r.id = ? AND r.society_id = ?"
    );
    $stmt->bind_param('ii', $r_id, $society_id);
    $stmt->execute();
    $data = $stmt->get_result()->fetch_assoc();
    $stmt->close();

    if ($data) {
        echo json_encode($data);
    } else {
        echo json_encode(['error' => 'Resident not found']);
    }
    exit;
}

// Filtering and Pagination
$filter = $_GET['filter'] ?? 'all';
$search = trim($_GET['search'] ?? '');
$page = max(1, intval($_GET['page'] ?? 1));
$per_page = 15;
$offset = ($page - 1) * $per_page;

// Total count (unfiltered)
$stmt_const = $conn->prepare("SELECT COUNT(*) as cnt FROM tbl_resident WHERE society_id = ?");
$stmt_const->bind_param('i', $society_id);
$stmt_const->execute();
$constant_total = $stmt_const->get_result()->fetch_assoc()['cnt'] ?? 0;
$stmt_const->close();

// Build Dynamic Where
$where = "r.society_id = ?";
$params = [$society_id];
$types = 'i';

if ($filter === 'pending') { $where .= " AND r.status = 'pending'"; }
elseif ($filter === 'approved') { $where .= " AND r.status = 'approved'"; }
elseif ($filter === 'rejected') { $where .= " AND r.status = 'rejected'"; }
elseif ($filter === 'owner') { $where .= " AND r.resident_type = 'owner'"; }
elseif ($filter === 'tenant') { $where .= " AND r.resident_type = 'tenant'"; }

if ($search !== '') {
    $where .= " AND (u.name LIKE ? OR u.phone LIKE ?)";
    $search_param = '%' . $search . '%';
    $params[] = $search_param; 
    $params[] = $search_param;
    $types .= 'ss';
}

// Count filtered
$stmt = $conn->prepare("SELECT COUNT(*) as cnt FROM tbl_resident r JOIN tbl_user u ON r.user_id = u.id WHERE $where");
$stmt->bind_param($types, ...$params);
$stmt->execute();
$filtered_total = $stmt->get_result()->fetch_assoc()['cnt'] ?? 0;
$stmt->close();

$total_pages = max(1, ceil($filtered_total / $per_page));

// Fetch Data - Ordered ASC (Oldest First)
$query = "SELECT r.id, r.flat_id, r.user_id, r.resident_type, r.status, r.created_at, 
                 u.name, u.phone, u.email, f.flat_number, tw.name as tower_name, 
                 ps.slot_number AS parking_slot, ps.slot_type AS parking_type, 
                 (SELECT COUNT(*) FROM tbl_access_point ap2 WHERE ap2.flat_id = r.flat_id AND ap2.tuya_device_id IS NOT NULL) AS lock_count 
          FROM tbl_resident r 
          JOIN tbl_user u ON r.user_id = u.id 
          JOIN tbl_flat f ON r.flat_id = f.id 
          JOIN tbl_tower tw ON f.tower_id = tw.id 
          LEFT JOIN tbl_parking_slot ps ON ps.assigned_flat_id = f.id 
          WHERE $where 
          ORDER BY r.created_at ASC 
          LIMIT ? OFFSET ?";

$stmt = $conn->prepare($query);
$final_params = array_merge($params, [$per_page, $offset]);
$final_types = $types . 'ii';
$stmt->bind_param($final_types, ...$final_params);
$stmt->execute();
$residents = $stmt->get_result()->fetch_all(MYSQLI_ASSOC);
$stmt->close();

// Stats
$stmt = $conn->prepare("SELECT 
    COUNT(CASE WHEN status = 'approved' THEN 1 END) as approved,
    COUNT(CASE WHEN status = 'pending' THEN 1 END) as pending,
    COUNT(CASE WHEN resident_type = 'owner' THEN 1 END) as owners,
    COUNT(CASE WHEN resident_type = 'tenant' THEN 1 END) as tenants
    FROM tbl_resident WHERE society_id = ?");
$stmt->bind_param('i', $society_id); 
$stmt->execute(); 
$stats = $stmt->get_result()->fetch_assoc(); 
$stmt->close();

$stat_approved = $stats['approved'] ?? 0;
$stat_pending  = $stats['pending'] ?? 0;
$stat_owners   = $stats['owners'] ?? 0;
$stat_tenants  = $stats['tenants'] ?? 0;

require_once 'includes/header.php';
require_once 'includes/sidebar.php';

$statusColors = ['approved'=>'bg-emerald-50 text-emerald-700','pending'=>'bg-amber-50 text-amber-700','rejected'=>'bg-red-50 text-red-700'];
$typeColors = ['owner'=>'bg-brand-50 text-brand-700','tenant'=>'bg-cyan-50 text-cyan-700','family'=>'bg-purple-50 text-purple-700'];
?>

<div class="flex items-center justify-between mb-6">
    <div>
        <h1 class="text-xl font-bold text-slate-800">Residents</h1>
        <p class="text-sm text-slate-500 mt-0.5"> Total residents registered</p>
    </div>
</div>

<div class="grid grid-cols-2 md:grid-cols-4 gap-4 mb-6">
    <?php
    $res_stats = [
        ['Total Approved',   $stat_approved, 'fa-users',      'text-emerald-600', 'bg-emerald-50', 'border-emerald-200', 'hover:bg-emerald-50/60', 'hover:border-emerald-400', 'group-hover:bg-emerald-600 group-hover:text-white group-hover:scale-110', 'approved'],
        ['Pending Approval', $stat_pending,  'fa-user-clock', 'text-amber-600',   'bg-amber-50',   'border-amber-200',   'hover:bg-amber-50/60',   'hover:border-amber-400',   'group-hover:bg-amber-600 group-hover:text-white group-hover:scale-110',   'pending'],
        ['Owners',           $stat_owners,   'fa-house-user', 'text-indigo-600',  'bg-indigo-50',  'border-indigo-200',  'hover:bg-indigo-50/60',  'hover:border-indigo-400',  'group-hover:bg-indigo-600 group-hover:text-white group-hover:scale-110',  'owner'],
        ['Tenants',          $stat_tenants,  'fa-key',        'text-cyan-600',    'bg-cyan-50',    'border-cyan-200',    'hover:bg-cyan-50/60',    'hover:border-cyan-400',    'group-hover:bg-cyan-600 group-hover:text-white group-hover:scale-110',    'tenant'],
    ];
    foreach ($res_stats as $s): ?>
    <a href="?filter=<?php echo $s[9]; ?>" class="bg-white rounded-xl border <?php echo $s[5]; ?> p-4 shadow-md hover:shadow-lg hover:-translate-y-0.5 <?php echo $s[6]; ?> <?php echo $s[7]; ?> transition-all cursor-pointer block group no-underline">
        <div class="flex items-center justify-between">
            <div class="flex-1">
                <div class="text-[10px] font-bold <?php echo $s[3]; ?> uppercase tracking-wider mb-1"><?php echo $s[0]; ?></div>
                <div class="text-2xl font-black text-slate-800 tracking-tight"><?php echo $s[1]; ?></div>
            </div>
            <div class="w-10 h-10 rounded-xl <?php echo $s[4]; ?> flex items-center justify-center transition-all <?php echo $s[8]; ?>">
                <i class="fa-solid <?php echo $s[2]; ?> text-sm <?php echo $s[3]; ?> group-hover:text-white"></i>
            </div>
        </div>
    </a>
    <?php endforeach; ?>
</div>

<?php
$filterLabels = [
    'all'      => 'All Residents',
    'pending'  => 'Pending Approval',
    'approved' => 'Approved Residents',
    'rejected' => 'Rejected Residents',
    'owner'    => 'Owners',
    'tenant'   => 'Tenants',
];
$tableHeading = strtoupper($filterLabels[$filter] ?? 'All Residents');
?>

<div class="bg-white rounded-2xl shadow-lg border border-slate-100 overflow-hidden">
    <div class="flex items-center justify-between px-5 py-3.5 border-b border-slate-100">
        <h3 class="text-sm font-semibold text-slate-800 uppercase tracking-tight">
            <?php if ($filter !== 'all'): ?>
                <a href="residents.php" class="no-underline mr-2 text-slate-400 hover:text-slate-600"><i class="fas fa-arrow-left"></i></a>
            <?php endif; ?>
            <?php echo $tableHeading; ?>
        </h3>
        <form method="GET" class="flex gap-2">
            <input type="hidden" name="filter" value="<?php echo htmlspecialchars($filter); ?>">
            <input type="text" name="search" placeholder="Search name or phone..."
                   value="<?php echo htmlspecialchars($search); ?>"
                   class="w-56 border border-slate-200 rounded-xl px-3 py-1.5 text-sm focus:border-brand-400 outline-none">
            <button type="submit" class="px-3.5 py-1.5 rounded-xl bg-brand-500 text-white text-sm hover:bg-brand-600 transition-colors">
                <i class="fa-solid fa-search"></i>
            </button>
        </form>
    </div>

    <div class="overflow-x-auto">
        <table class="w-full">
            <thead>
                <tr class="bg-slate-50/50">
                    <th class="text-left text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-4">Sr No.</th>
                    <th class="text-left text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-3 py-4">Name</th>
                    <th class="text-left text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-3 py-4">Phone</th>
                    <th class="text-left text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-3 py-4">Unit</th>
                    <th class="text-left text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-3 py-4">Type</th>
                    <th class="text-left text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-3 py-4">Status</th>
                    <th class="text-left text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-3 py-4">Date</th>
                    <th class="text-right text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-4">Actions</th>
                </tr>
            </thead>
            <tbody>
                <?php if (empty($residents)): ?>
                    <tr><td colspan="8" class="text-center text-slate-400 py-10 text-sm">No residents found</td></tr>
                <?php else: foreach ($residents as $i => $r): ?>
                <tr class="border-b border-slate-50 hover:bg-slate-50/50 transition-colors">
                    <td class="px-5 py-3 text-xs text-slate-400"><?php echo $offset + $i + 1; ?></td>
                    <td class="px-3 py-3">
                        <a href="resident_detail.php?id=<?php echo $r['id']; ?>" class="font-semibold text-sm text-slate-700 hover:text-brand-600 no-underline">
                            <?php echo htmlspecialchars($r['name']); ?>
                        </a>
                    </td>
                    <td class="px-3 py-3 text-sm text-slate-500"><?php echo htmlspecialchars($r['phone']); ?></td>
                    <td class="px-3 py-3 text-sm text-slate-600">
                        <?php echo htmlspecialchars($r['tower_name'] . ' - ' . $r['flat_number']); ?>
                    </td>
                    <td class="px-3 py-3">
                        <span class="px-2 py-0.5 rounded-md text-[10px] font-bold uppercase <?php echo $typeColors[$r['resident_type']] ?? 'bg-slate-100 text-slate-600'; ?>">
                            <?php echo ucfirst($r['resident_type']); ?>
                        </span>
                    </td>
                    <td class="px-3 py-3">
                        <?php if ($r['status'] === 'pending'): ?>
                            <div class="flex gap-1.5">
                                <form method="POST" class="inline">
                                    <input type="hidden" name="resident_id" value="<?php echo $r['id']; ?>">
                                    <input type="hidden" name="action" value="approve">
                                    <button type="submit" class="px-2 py-1 rounded-md bg-emerald-500 text-white text-[10px] font-bold uppercase hover:bg-emerald-600 transition-colors shadow-sm" onclick="return confirm('Approve this resident?')">Approve</button>
                                </form>
                                <form method="POST" class="inline">
                                    <input type="hidden" name="resident_id" value="<?php echo $r['id']; ?>">
                                    <input type="hidden" name="action" value="reject">
                                    <button type="submit" class="px-2 py-1 rounded-md bg-red-500 text-white text-[10px] font-bold uppercase hover:bg-red-600 transition-colors shadow-sm" onclick="return confirm('Reject this resident?')">Reject</button>
                                </form>
                            </div>
                        <?php else: ?>
                            <span class="px-2 py-0.5 rounded-md text-[10px] font-bold uppercase <?php echo $statusColors[$r['status']] ?? 'bg-slate-100 text-slate-600'; ?>">
                                <?php echo ucfirst($r['status']); ?>
                            </span>
                        <?php endif; ?>
                    </td>
                    <td class="px-3 py-3 text-xs text-slate-400"><?php echo date('M d, Y', strtotime($r['created_at'])); ?></td>
                    <td class="px-5 py-3 text-right">
                        <div class="flex items-center justify-end gap-1.5">
                            <!-- Edit Button -->
                            <button type="button"
                                onclick="openEditModal(<?php echo $r['id']; ?>)"
                                class="w-7 h-7 rounded-lg flex items-center justify-center text-brand-600 bg-brand-50 hover:bg-brand-100 transition-colors"
                                title="Edit">
                                <i class="fa-solid fa-pen text-[10px]"></i>
                            </button>
                            <!-- Delete Button -->
                            <form method="POST" class="inline">
                                <input type="hidden" name="resident_id" value="<?php echo $r['id']; ?>">
                                <input type="hidden" name="action" value="delete">
                                <button type="submit" class="w-7 h-7 rounded-lg flex items-center justify-center text-red-600 bg-red-50 hover:bg-red-100 transition-colors" title="Delete" onclick="return confirm('Warning: This will delete the resident and their associated user account. Continue?')">
                                    <i class="fa-solid fa-trash text-[10px]"></i>
                                </button>
                            </form>
                        </div>
                    </td>
                </tr>
                <?php endforeach; endif; ?>
            </tbody>
        </table>
    </div>

    <?php if ($total_pages > 1): ?>
    <div class="flex items-center justify-center gap-1 py-4 border-t border-slate-100 bg-slate-50/30">
        <a href="?filter=<?php echo $filter; ?>&search=<?php echo urlencode($search); ?>&page=<?php echo max(1,$page-1); ?>" class="px-3 py-1.5 rounded-lg text-xs font-medium <?php echo $page <= 1 ? 'text-slate-300 pointer-events-none' : 'text-slate-600 hover:bg-slate-100'; ?> no-underline">Prev</a>
        <?php for ($p = max(1, $page - 2); $p <= min($total_pages, $page + 2); $p++): ?>
            <a href="?filter=<?php echo $filter; ?>&search=<?php echo urlencode($search); ?>&page=<?php echo $p; ?>" class="w-8 h-8 rounded-lg flex items-center justify-center text-xs font-semibold no-underline <?php echo $p === $page ? 'bg-brand-500 text-white' : 'text-slate-500 hover:bg-slate-100'; ?>"><?php echo $p; ?></a>
        <?php endfor; ?>
        <a href="?filter=<?php echo $filter; ?>&search=<?php echo urlencode($search); ?>&page=<?php echo min($total_pages,$page+1); ?>" class="px-3 py-1.5 rounded-lg text-xs font-medium <?php echo $page >= $total_pages ? 'text-slate-300 pointer-events-none' : 'text-slate-600 hover:bg-slate-100'; ?> no-underline">Next</a>
    </div>
    <?php endif; ?>
</div>

<!-- ===================== EDIT RESIDENT MODAL ===================== -->
<div id="editResidentModal" class="fixed inset-0 z-50 flex items-center justify-center hidden">
    <!-- Backdrop -->
    <div class="absolute inset-0 bg-black/40 backdrop-blur-sm" onclick="closeEditModal()"></div>
    <!-- Modal Panel -->
    <div class="relative bg-white rounded-2xl shadow-2xl w-full max-w-lg mx-4 z-10 overflow-hidden">
        <!-- Header -->
        <div class="flex items-center justify-between px-6 py-4 border-b border-slate-100">
            <div>
                <h2 class="text-base font-bold text-slate-800">Edit Resident</h2>
                <p id="editModalUnit" class="text-xs text-slate-400 mt-0.5"></p>
            </div>
            <button onclick="closeEditModal()" class="w-8 h-8 rounded-lg flex items-center justify-center text-slate-400 hover:bg-slate-100 hover:text-slate-600 transition-colors">
                <i class="fa-solid fa-xmark"></i>
            </button>
        </div>
        <!-- Loading State -->
        <div id="editModalLoading" class="flex items-center justify-center py-16">
            <div class="flex flex-col items-center gap-3">
                <div class="w-8 h-8 border-2 border-brand-500 border-t-transparent rounded-full animate-spin"></div>
                <span class="text-sm text-slate-400">Loading resident details...</span>
            </div>
        </div>
        <!-- Form -->
        <form id="editResidentForm" method="POST" class="hidden">
            <input type="hidden" name="action" value="edit_save">
            <input type="hidden" name="resident_id" id="edit_resident_id">
            <div class="px-6 py-5 space-y-4">
                <!-- Name -->
                <div>
                    <label class="block text-xs font-semibold text-slate-600 uppercase tracking-wide mb-1.5">Full Name</label>
                    <input type="text" name="name" id="edit_name" required
                           class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm text-slate-700 focus:border-brand-400 focus:ring-2 focus:ring-brand-100 outline-none transition-all"
                           placeholder="Enter full name">
                </div>
                <!-- Phone -->
                <div>
                    <label class="block text-xs font-semibold text-slate-600 uppercase tracking-wide mb-1.5">Phone Number</label>
                    <input type="text" name="phone" id="edit_phone" required
                           class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm text-slate-700 focus:border-brand-400 focus:ring-2 focus:ring-brand-100 outline-none transition-all"
                           placeholder="Enter phone number">
                </div>
                <!-- Email -->
                <div>
                    <label class="block text-xs font-semibold text-slate-600 uppercase tracking-wide mb-1.5">Email Address</label>
                    <input type="email" name="email" id="edit_email"
                           class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm text-slate-700 focus:border-brand-400 focus:ring-2 focus:ring-brand-100 outline-none transition-all"
                           placeholder="Enter email address">
                </div>
                <!-- Resident Type -->
                <div>
                    <label class="block text-xs font-semibold text-slate-600 uppercase tracking-wide mb-1.5">Resident Type</label>
                    <select name="resident_type" id="edit_resident_type"
                            class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm text-slate-700 focus:border-brand-400 focus:ring-2 focus:ring-brand-100 outline-none transition-all bg-white">
                        <option value="owner">Owner</option>
                        <option value="tenant">Tenant</option>
                        <option value="family">Family</option>
                    </select>
                </div>
            </div>
            <!-- Footer -->
            <div class="flex items-center justify-end gap-2 px-6 py-4 border-t border-slate-100 bg-slate-50/50">
                <button type="button" onclick="closeEditModal()"
                        class="px-4 py-2 rounded-xl text-sm font-medium text-slate-600 hover:bg-slate-100 transition-colors">
                    Cancel
                </button>
                <button type="submit"
                        class="px-5 py-2 rounded-xl bg-brand-500 text-white text-sm font-semibold hover:bg-brand-600 transition-colors shadow-sm">
                    <i class="fa-solid fa-check mr-1.5"></i> Save Changes
                </button>
            </div>
        </form>
    </div>
</div>

<script>
function openEditModal(residentId) {
    const modal = document.getElementById('editResidentModal');
    const loading = document.getElementById('editModalLoading');
    const form = document.getElementById('editResidentForm');
    const unitLabel = document.getElementById('editModalUnit');

    // Reset state
    loading.classList.remove('hidden');
    form.classList.add('hidden');
    unitLabel.textContent = '';
    modal.classList.remove('hidden');

    // Fetch resident data via AJAX
    fetch('residents.php?ajax=get_resident&resident_id=' + residentId)
        .then(r => r.json())
        .then(data => {
            if (data.error) {
                alert('Error: ' + data.error);
                closeEditModal();
                return;
            }
            // Populate form fields
            document.getElementById('edit_resident_id').value  = data.id;
            document.getElementById('edit_name').value         = data.name || '';
            document.getElementById('edit_phone').value        = data.phone || '';
            document.getElementById('edit_email').value        = data.email || '';
            document.getElementById('edit_resident_type').value = data.resident_type || 'owner';
            unitLabel.textContent = data.tower_name + ' — Flat ' + data.flat_number;

            loading.classList.add('hidden');
            form.classList.remove('hidden');
        })
        .catch(() => {
            alert('Failed to load resident data. Please try again.');
            closeEditModal();
        });
}

function closeEditModal() {
    document.getElementById('editResidentModal').classList.add('hidden');
}

// Close on Escape key
document.addEventListener('keydown', function(e) {
    if (e.key === 'Escape') closeEditModal();
});
</script>

<?php require_once 'includes/footer.php'; ?>