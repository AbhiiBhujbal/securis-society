<?php
require_once 'includes/auth_check.php';
require_once __DIR__ . '/../include/dbconfig.php';
require_once __DIR__ . '/../include/helpers.php';

// Get the current filename to prevent redirection issues
$current_page = 'complaints.php';

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $action = $_POST['action'] ?? '';

    if ($action === 'assign') {
        $complaint_id = intval($_POST['complaint_id'] ?? 0);
        $assigned_to = intval($_POST['assigned_to'] ?? 0) ?: null;
        if ($complaint_id > 0) {
            $stmt = $conn->prepare("UPDATE tbl_complaint SET assigned_to = ?, status = 'in_progress', updated_at = NOW() WHERE id = ? AND society_id = ?");
            $stmt->bind_param('iii', $assigned_to, $complaint_id, $society_id);
            $stmt->execute();
            $stmt->close();
            $_SESSION['flash_success'] = 'Complaint assigned.';
        }
    } elseif ($action === 'resolve') {
        $complaint_id = intval($_POST['complaint_id'] ?? 0);
        $note = trim($_POST['resolution_note'] ?? '');
        if ($complaint_id > 0) {
            $stmt = $conn->prepare(
                "UPDATE tbl_complaint SET status = 'resolved', resolution_note = ?, resolved_at = NOW(), updated_at = NOW() WHERE id = ? AND society_id = ?"
            );
            $stmt->bind_param('sii', $note, $complaint_id, $society_id);
            $stmt->execute();
            $stmt->close();
            $_SESSION['flash_success'] = 'Complaint resolved.';
        }
    } elseif ($action === 'close') {
        $complaint_id = intval($_POST['complaint_id'] ?? 0);
        if ($complaint_id > 0) {
            $stmt = $conn->prepare(
                "UPDATE tbl_complaint SET status = 'closed', closed_at = NOW(), updated_at = NOW() WHERE id = ? AND society_id = ?"
            );
            $stmt->bind_param('ii', $complaint_id, $society_id);
            $stmt->execute();
            $stmt->close();
            $_SESSION['flash_success'] = 'Complaint closed.';
        }
    }

   header("Location: complaints.php?status=" . ($_GET['status'] ?? 'all') . "&priority=" . ($_GET['priority'] ?? '') . "&page=" . ($_GET['page'] ?? 1));
exit;
}

$filter = $_GET['status'] ?? 'all';
$priority_filter = $_GET['priority'] ?? ''; 
$page = max(1, intval($_GET['page'] ?? 1));
$per_page = 15;
$offset = ($page - 1) * $per_page;

$where = "c.society_id = ?";
$params = [$society_id];
$types = 'i';

if ($filter !== 'all' && in_array($filter, ['open', 'in_progress', 'resolved', 'closed', 'reopened'])) {
    $where .= " AND c.status = ?";
    $params[] = $filter;
    $types .= 's';
}

if ($priority_filter === 'critical') {
    $where .= " AND c.priority IN ('high', 'urgent')";
}

$stmt = $conn->prepare("SELECT COUNT(*) as cnt FROM tbl_complaint c WHERE $where");
$stmt->bind_param($types, ...$params);
$stmt->execute();
$total = $stmt->get_result()->fetch_assoc()['cnt'];
$stmt->close();
$total_pages = max(1, ceil($total / $per_page));

$q_params = $params;
$q_types = $types;
$q_params[] = $per_page;
$q_params[] = $offset;
$q_types .= 'ii';

$stmt = $conn->prepare(
    "SELECT c.*, u.name as raised_by_name, cc.name as category_name,
            f.flat_number, tw.name as tower_name,
            au.name as assigned_to_name
     FROM tbl_complaint c
     JOIN tbl_user u ON c.raised_by = u.id
     LEFT JOIN tbl_complaint_category cc ON c.category_id = cc.id
     JOIN tbl_flat f ON c.flat_id = f.id
     JOIN tbl_tower tw ON f.tower_id = tw.id
     LEFT JOIN tbl_admin au ON c.assigned_to = au.id
     WHERE $where
     ORDER BY c.created_at ASC
     LIMIT ? OFFSET ?"
);
$stmt->bind_param($q_types, ...$q_params);
$stmt->execute();
$complaints = $stmt->get_result()->fetch_all(MYSQLI_ASSOC);
$stmt->close();

$stmt = $conn->prepare("SELECT id, name FROM tbl_admin WHERE society_id = ? AND status = 'active'");
$stmt->bind_param('i', $society_id);
$stmt->execute();
$admins = $stmt->get_result()->fetch_all(MYSQLI_ASSOC);
$stmt->close();

$detail = null;
$detail_id = intval($_GET['view'] ?? 0);
if ($detail_id > 0) {
    $stmt = $conn->prepare(
        "SELECT c.*, u.name as raised_by_name, u.phone as raised_by_phone, cc.name as category_name,
                f.flat_number, tw.name as tower_name, au.name as assigned_to_name
         FROM tbl_complaint c
         JOIN tbl_user u ON c.raised_by = u.id
         LEFT JOIN tbl_complaint_category cc ON c.category_id = cc.id
         JOIN tbl_flat f ON c.flat_id = f.id
         JOIN tbl_tower tw ON f.tower_id = tw.id
         LEFT JOIN tbl_admin au ON c.assigned_to = au.id
         WHERE c.id = ? AND c.society_id = ?"
    );
    $stmt->bind_param('ii', $detail_id, $society_id);
    $stmt->execute();
    $detail = $stmt->get_result()->fetch_assoc();
    $stmt->close();
}

// Statistics Fetching
$stmt = $conn->prepare("SELECT COUNT(*) as cnt FROM tbl_complaint WHERE society_id = ? AND status = 'open'");
$stmt->bind_param('i', $society_id); $stmt->execute(); $stat_open = $stmt->get_result()->fetch_assoc()['cnt']; $stmt->close();

$stmt = $conn->prepare("SELECT COUNT(*) as cnt FROM tbl_complaint WHERE society_id = ? AND status = 'in_progress'");
$stmt->bind_param('i', $society_id); $stmt->execute(); $stat_progress = $stmt->get_result()->fetch_assoc()['cnt']; $stmt->close();

$stmt = $conn->prepare("SELECT COUNT(*) as cnt FROM tbl_complaint WHERE society_id = ? AND status = 'resolved'");
$stmt->bind_param('i', $society_id); $stmt->execute(); $stat_resolved = $stmt->get_result()->fetch_assoc()['cnt']; $stmt->close();

$stmt = $conn->prepare("SELECT COUNT(*) as cnt FROM tbl_complaint WHERE society_id = ? AND priority IN ('high','urgent')");
$stmt->bind_param('i', $society_id); $stmt->execute(); $stat_critical = $stmt->get_result()->fetch_assoc()['cnt']; $stmt->close();

require_once 'includes/header.php';
require_once 'includes/sidebar.php';
?>

<?php if ($detail): ?>
<div class="flex items-center gap-3 mb-6">
    <a href="<?php echo $current_page; ?>" class="px-3 py-1.5 rounded-lg border border-slate-200 text-slate-500 text-xs font-semibold hover:bg-slate-50 no-underline"><i class="fas fa-arrow-left"></i></a>
    <h1 class="text-xl font-bold text-slate-800">Complaint #<?php echo $detail['id']; ?></h1>
</div>

<div class="grid grid-cols-1 lg:grid-cols-3 gap-4">
    <div class="lg:col-span-2">
        <div class="bg-white rounded-xl border border-slate-100 overflow-hidden shadow-md">
            <div class="p-5">
                <h3 class="text-base font-semibold text-slate-800 mb-3"><?php echo htmlspecialchars($detail['title']); ?></h3>
                <div class="flex gap-2 mb-4">
                    <?php
                    $pri_colors = ['low' => 'bg-blue-50 text-blue-700', 'medium' => 'bg-amber-50 text-amber-700', 'high' => 'bg-red-50 text-red-700', 'urgent' => 'bg-red-50 text-red-700'];
                    $status_colors = ['open' => 'bg-blue-50 text-blue-700', 'in_progress' => 'bg-cyan-50 text-cyan-700', 'resolved' => 'bg-emerald-50 text-emerald-700', 'closed' => 'bg-slate-100 text-slate-500', 'reopened' => 'bg-amber-50 text-amber-700'];
                    ?>
                    <span class="inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-semibold <?php echo $pri_colors[$detail['priority']] ?? 'bg-slate-100 text-slate-500'; ?>"><?php echo ucfirst($detail['priority']); ?></span>
                    <span class="inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-semibold <?php echo $status_colors[$detail['status']] ?? 'bg-slate-100 text-slate-500'; ?>"><?php echo ucfirst(str_replace('_', ' ', $detail['status'])); ?></span>
                </div>
               <p class="text-sm text-slate-600 leading-relaxed"><?php echo nl2br(htmlspecialchars($detail['description'] ?? '')); ?></p>

<?php
$complaint_images = [];
if (!empty($detail['images_json'])) {
    $decoded_images = json_decode($detail['images_json'], true);
    if (is_array($decoded_images)) {
        $complaint_images = $decoded_images;
    }
}
?>

<?php if (!empty($complaint_images)): ?>

```
<div class="mt-5">
    <p class="text-xs font-semibold text-slate-500 mb-2">Complaint Images</p>

    <div class="grid grid-cols-2 md:grid-cols-3 gap-3">
        <?php foreach ($complaint_images as $img): ?>
            <?php
            $img_path = ltrim($img, '/');
            $img_url = '../' . $img_path;
            ?>
            <a href="<?php echo htmlspecialchars($img_url); ?>" target="_blank">
                <img src="<?php echo htmlspecialchars($img_url); ?>"
                     class="w-full h-32 object-cover rounded-xl border border-slate-200 shadow-sm"
                     alt="Complaint Image">
            </a>
        <?php endforeach; ?>
    </div>
</div>
```

<?php endif; ?>

                <?php if ($detail['resolution_note']): ?>
                    <div class="bg-emerald-50 text-emerald-800 rounded-xl p-4 mt-4">
                        <p class="text-xs font-semibold mb-1">Resolution Note:</p>
                        <p class="text-sm"><?php echo nl2br(htmlspecialchars($detail['resolution_note'])); ?></p>
                    </div>
                <?php endif; ?>
            </div>
        </div>
    </div>
    <div>
        <div class="bg-white rounded-xl border border-slate-100 overflow-hidden shadow-md">
            <div class="p-5 space-y-3">
                <?php
                $info_rows = [
                    ['Raised By', htmlspecialchars($detail['raised_by_name'])],
                    ['Phone', htmlspecialchars($detail['raised_by_phone'])],
                    ['Flat', htmlspecialchars($detail['tower_name'] . ' - ' . $detail['flat_number'])],
                    ['Category', htmlspecialchars($detail['category_name'] ?? 'N/A')],
                    ['Assigned To', htmlspecialchars($detail['assigned_to_name'] ?? 'Unassigned')],
                    ['Created', formatDate($detail['created_at'], 'd M Y H:i')],
                ];
                foreach ($info_rows as $row):
                ?>
                <div class="flex justify-between text-sm">
                    <span class="text-slate-400"><?php echo $row[0]; ?></span>
                    <span class="text-slate-700 font-medium"><?php echo $row[1]; ?></span>
                </div>
                <?php endforeach; ?>
                
                <div class="flex justify-between text-sm">
                    <span class="text-slate-400">SLA</span>
                    <?php 
                    $hours_elapsed = (time() - strtotime($detail['created_at'])) / 3600;
                    $sla_color = 'text-emerald-600';
                    $sla_text = 'Within SLA';
                    if ($detail['status'] !== 'resolved' && $detail['status'] !== 'closed') {
                        if ($hours_elapsed > $detail['sla_hours']) {
                            $sla_color = 'text-red-600'; $sla_text = 'SLA Breached';
                        } elseif ($hours_elapsed > $detail['sla_hours'] * 0.75) {
                            $sla_color = 'text-amber-600'; $sla_text = 'SLA Warning';
                        }
                    }
                    ?>
                    <span class="font-medium <?php echo $sla_color; ?>"><?php echo $sla_text; ?> (<?php echo $detail['sla_hours']; ?>h)</span>
                </div>

                <?php if (!in_array($detail['status'], ['resolved', 'closed'])): ?>
                    <hr class="border-slate-100">
                    <form method="POST" class="mb-2">
                        <input type="hidden" name="action" value="assign">
                        <input type="hidden" name="complaint_id" value="<?php echo $detail['id']; ?>">
                        <div class="flex gap-2">
                            <select name="assigned_to" class="flex-1 border border-slate-200 rounded-lg px-2.5 py-1.5 text-xs outline-none focus:border-indigo-400">
                                <option value="">Assign to...</option>
                                <?php foreach ($admins as $a): ?>
                                    <option value="<?php echo $a['id']; ?>" <?php echo ($detail['assigned_to'] == $a['id']) ? 'selected' : ''; ?>>
                                        <?php echo htmlspecialchars($a['name']); ?>
                                    </option>
                                <?php endforeach; ?>
                            </select>
                            <button type="submit" class="px-3 py-1.5 rounded-lg bg-indigo-500 text-white text-xs font-semibold hover:bg-indigo-600">Assign</button>
                        </div>
                    </form>
                    <button class="w-full px-3 py-2 rounded-xl bg-emerald-500 text-white text-sm font-semibold hover:bg-emerald-600" onclick="document.getElementById('resolveModal').classList.remove('hidden')">
                        <i class="fas fa-check mr-1.5"></i>Resolve
                    </button>
                <?php elseif ($detail['status'] === 'resolved'): ?>
                    <hr class="border-slate-100">
                    <form method="POST">
                        <input type="hidden" name="action" value="close">
                        <input type="hidden" name="complaint_id" value="<?php echo $detail['id']; ?>">
                        <button type="submit" class="w-full px-3 py-2 rounded-xl bg-slate-500 text-white text-sm font-semibold hover:bg-slate-600">
                            <i class="fas fa-lock mr-1.5"></i>Close Complaint
                        </button>
                    </form>
                <?php endif; ?>
            </div>
        </div>
    </div>
</div>

<div class="fixed inset-0 z-[9999] flex items-center justify-center hidden" id="resolveModal">
    <div class="absolute inset-0 bg-slate-900/50 backdrop-blur-sm" onclick="this.parentElement.classList.add('hidden')"></div>
    <div class="relative bg-white rounded-2xl shadow-2xl w-full max-w-md mx-4">
            <form method="POST">
                <input type="hidden" name="action" value="resolve">
                <input type="hidden" name="complaint_id" value="<?php echo $detail['id']; ?>">
                <div class="modal-header border-b border-slate-100 px-5 py-3.5">
                    <h5 class="text-sm font-semibold text-slate-800">Resolve Complaint</h5>
                    <button type="button" onclick="this.closest('[id]').classList.add('hidden')" class="text-slate-400 hover:text-slate-600"><i class="fa-solid fa-xmark"></i></button>
                </div>
                <div class="modal-body p-5">
                    <div>
                        <label class="block text-xs font-semibold text-slate-600 mb-1">Resolution Note</label>
                        <textarea name="resolution_note" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 focus:ring-2 focus:ring-indigo-500/10" rows="4" placeholder="Describe how the issue was resolved..."></textarea>
                    </div>
                </div>
                <div class="modal-footer border-t border-slate-100 px-5 py-3">
                    <button type="button" class="px-4 py-2 rounded-xl border border-slate-200 text-slate-600 text-sm font-semibold hover:bg-slate-50" onclick="this.closest('[id]').classList.add('hidden')">Cancel</button>
                    <button type="submit" class="px-4 py-2 rounded-xl bg-emerald-500 text-white text-sm font-semibold hover:bg-emerald-600">Mark as Resolved</button>
                </div>
            </form>
    </div>
</div>

<?php else: 
    // Title mapping based on filter
    $view_title = "TOTAL COMPLAINTS";
    if ($filter === 'open') $view_title = "OPEN COMPLAINTS";
    if ($filter === 'in_progress') $view_title = "IN PROGRESS COMPLAINTS";
    if ($filter === 'resolved') $view_title = "RESOLVED COMPLAINTS";
    if ($priority_filter === 'critical') $view_title = "CRITICAL COMPLAINTS";

    // Only show back arrow when a filter/priority is active — not on the default "all" view
    $is_filtered = ($filter !== 'all' || $priority_filter !== '');
?>

<div class="flex flex-col md:flex-row md:items-center justify-between gap-4 mb-6">
    <div>
        <h1 class="text-xl font-bold text-slate-800">Complaints</h1>
        <p class="text-sm text-slate-500 mt-0.5">Track and resolve resident complaints</p>
    </div>
</div>

<div class="grid grid-cols-2 md:grid-cols-4 gap-4 mb-6">
    <?php
    $target_file = 'complaints.php'; 
    $complaint_stats = [
        ['Open',        $stat_open,     'fa-folder-open',   'text-blue-600',    'bg-blue-50',    'border-blue-200',    'hover:bg-blue-50/60',    'hover:border-blue-400',    'group-hover:bg-blue-600 group-hover:text-white',    $target_file . '?status=open'],
        ['In Progress', $stat_progress, 'fa-spinner',       'text-cyan-600',    'bg-cyan-50',    'border-cyan-200',    'hover:bg-cyan-50/60',    'hover:border-cyan-400',    'group-hover:bg-cyan-600 group-hover:text-white',    $target_file . '?status=in_progress'],
        ['Resolved',    $stat_resolved, 'fa-circle-check',  'text-emerald-600', 'bg-emerald-50', 'border-emerald-200', 'hover:bg-emerald-50/60', 'hover:border-emerald-400', 'group-hover:bg-emerald-600 group-hover:text-white', $target_file . '?status=resolved'],
        ['Critical',    $stat_critical, 'fa-fire',          'text-red-600',     'bg-red-50',     'border-red-200',     'hover:bg-red-50/60',     'hover:border-red-400',     'group-hover:bg-red-600 group-hover:text-white',     $target_file . '?priority=critical'],
    ];
    foreach ($complaint_stats as $s): ?>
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

<div class="bg-white rounded-xl border border-slate-100 shadow-md overflow-hidden">
    
    <div class="flex items-center gap-3 px-6 pt-6 mb-4">
        <?php if ($is_filtered): ?>
            <a href="complaints.php" class="text-slate-400 hover:text-slate-600 transition-colors no-underline">
                <i class="fa-solid fa-arrow-left text-sm"></i>
            </a>
        <?php endif; ?>
        <h2 class="text-sm font-bold tracking-wider text-slate-800 uppercase m-0">
            <?php echo $view_title; ?>
        </h2>
    </div>

    <div class="overflow-x-auto">
        <table class="w-full">
            <thead>
                <tr class="border-b border-slate-100">
                    <th class="text-[11px] font-bold text-slate-400 uppercase tracking-widest px-6 py-4 text-left">Sr No.</th>
                    <th class="text-[11px] font-bold text-slate-400 uppercase tracking-widest px-6 py-4 text-left">Title</th>
                    <th class="text-[11px] font-bold text-slate-400 uppercase tracking-widest px-6 py-4 text-left">Category</th>
                    <th class="text-[11px] font-bold text-slate-400 uppercase tracking-widest px-6 py-4 text-left">Raised By</th>
                    <th class="text-[11px] font-bold text-slate-400 uppercase tracking-widest px-6 py-4 text-left">Priority</th>
                    <th class="text-[11px] font-bold text-slate-400 uppercase tracking-widest px-6 py-4 text-left">Status</th>
                    <th class="text-[11px] font-bold text-slate-400 uppercase tracking-widest px-6 py-4 text-left">SLA</th>
<th class="text-[11px] font-bold text-slate-400 uppercase tracking-widest px-6 py-4 text-center">Image</th>
<th class="text-[11px] font-bold text-slate-400 uppercase tracking-widest px-6 py-4 text-center">Actions</th>
                </tr>
            </thead>
            <tbody>
                <?php if (empty($complaints)): ?>
                    <tr><td colspan="8" class="text-center text-slate-400 py-10 text-xs italic">No complaints matching your search</td></tr>
                <?php else: ?>
                    <?php foreach ($complaints as $c): ?>
                        <?php
                        $sla_tw = 'text-emerald-500';
                        $sla_icon = 'check-circle';
                        $hours_elapsed = (time() - strtotime($c['created_at'])) / 3600;
                        if (!in_array($c['status'], ['resolved', 'closed'])) {
                            if ($hours_elapsed > $c['sla_hours']) {
                                $sla_tw = 'text-red-500'; $sla_icon = 'times-circle';
                            } elseif ($hours_elapsed > $c['sla_hours'] * 0.75) {
                                $sla_tw = 'text-amber-500'; $sla_icon = 'exclamation-circle';
                            }
                        }
                        $pri_colors = ['low' => 'bg-blue-50 text-blue-700', 'medium' => 'bg-amber-50 text-amber-700', 'high' => 'bg-red-50 text-red-700', 'urgent' => 'bg-red-600 text-white'];
                        $status_colors = ['open' => 'bg-blue-100 text-blue-700', 'in_progress' => 'bg-cyan-100 text-cyan-700', 'resolved' => 'bg-emerald-100 text-emerald-700', 'closed' => 'bg-slate-100 text-slate-600'];
                        ?>
                        <tr class="border-b border-slate-50 hover:bg-slate-50/50 transition-colors">
                            <td class="px-6 py-2.5 text-sm font-semibold text-indigo-600"><?php echo $c['id']; ?></td>
                            <td class="px-6 py-2.5 text-sm text-slate-800 font-medium truncate max-w-[220px]"><?php echo htmlspecialchars($c['title']); ?></td>
                            <td class="px-6 py-2.5 text-sm text-slate-600"><?php echo htmlspecialchars($c['category_name'] ?? '-'); ?></td>
                            <td class="px-6 py-2.5 text-sm text-slate-600 font-medium"><?php echo htmlspecialchars($c['raised_by_name']); ?></td>
                            <td class="px-6 py-2.5">
                                <span class="px-2 py-0.5 rounded-lg text-[10px] font-bold <?php echo $pri_colors[$c['priority']] ?? 'bg-slate-100 text-slate-500'; ?> uppercase tracking-tighter italic"><?php echo $c['priority']; ?></span>
                            </td>
                            <td class="px-6 py-2.5">
                                <span class="px-2.5 py-1 rounded-full text-[10px] font-bold <?php echo $status_colors[$c['status']] ?? 'bg-slate-100 text-slate-500'; ?>"><?php echo strtoupper(str_replace('_', ' ', $c['status'])); ?></span>
                            </td>
                           <td class="px-6 py-2.5 text-sm <?php echo $sla_tw; ?>">
    <i class="fas fa-<?php echo $sla_icon; ?>"></i>
</td>

<td class="px-6 py-2.5 text-center">
    <?php
    $thumb = '';
    if (!empty($c['images_json'])) {
        $imgs = json_decode($c['images_json'], true);
        if (is_array($imgs) && count($imgs) > 0) {
            $thumb = '../' . ltrim($imgs[0], '/');
        }
    }
    ?>

    <?php if ($thumb): ?>
        <a href="<?php echo htmlspecialchars($thumb); ?>" target="_blank">
            <img src="<?php echo htmlspecialchars($thumb); ?>"
                 class="w-10 h-10 rounded-lg object-cover border border-slate-200 mx-auto cursor-pointer hover:scale-110 transition"
                 alt="Complaint Image">
        </a>
    <?php else: ?>
        <span class="text-slate-400 text-xs">—</span>
    <?php endif; ?>
</td>

<td class="px-6 py-2.5 text-center">
<a href="?view=<?php echo $c['id']; ?>"
   class="w-7 h-7 inline-flex items-center justify-center
          rounded-md
          text-blue-500
          hover:text-blue-700
          hover:bg-blue-100
          transition-all duration-200
          no-underline">

    <i class="fas fa-eye text-xs"></i>
</a>
                            </td>
                        </tr>
                    <?php endforeach; ?>
                <?php endif; ?>
            </tbody>
        </table>
    </div>

    <?php if ($total_pages > 1): ?>
        <div class="px-6 py-3 border-t border-slate-50 bg-slate-50/20 flex justify-center gap-1">
            <a href="?status=<?php echo $filter; ?>&priority=<?php echo $priority_filter; ?>&page=<?php echo $page - 1; ?>" class="px-3 py-1 rounded-lg text-[10px] font-bold no-underline <?php echo $page <= 1 ? 'text-slate-300 pointer-events-none' : 'text-slate-500 hover:bg-white border border-transparent hover:border-slate-200'; ?>">PREV</a>
            <?php for ($p = max(1, $page - 2); $p <= min($total_pages, $page + 2); $p++): ?>
                <a href="?status=<?php echo $filter; ?>&priority=<?php echo $priority_filter; ?>&page=<?php echo $p; ?>" class="px-3 py-1 rounded-lg text-[10px] font-bold no-underline <?php echo $p === $page ? 'bg-indigo-600 text-white shadow-sm' : 'text-slate-500 hover:bg-white border border-transparent hover:border-slate-200'; ?>"><?php echo $p; ?></a>
            <?php endfor; ?>
            <a href="?status=<?php echo $filter; ?>&priority=<?php echo $priority_filter; ?>&page=<?php echo $page + 1; ?>" class="px-3 py-1 rounded-lg text-[10px] font-bold no-underline <?php echo $page >= $total_pages ? 'text-slate-300 pointer-events-none' : 'text-slate-500 hover:bg-white border border-transparent hover:border-slate-200'; ?>">NEXT</a>
        </div>
    <?php endif; ?>
</div>
<?php endif; ?>

<?php require_once 'includes/footer.php'; ?>