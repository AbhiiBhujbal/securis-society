<?php
require_once 'includes/auth_check.php';
require_once __DIR__ . '/../include/dbconfig.php';
require_once __DIR__ . '/../include/helpers.php';

// Set Timezone for accurate expiry comparison
$dt = new DateTime('now', new DateTimeZone('Asia/Kolkata'));
$current_time = $dt->format('Y-m-d H:i:s');
$current_datetime_local = $dt->format('Y-m-d\TH:i');


// Auto update notice status
$stmt = $conn->prepare("
    UPDATE tbl_notice 
    SET is_active = CASE 
        WHEN expires_at IS NULL THEN 1
        WHEN expires_at > ? THEN 1 
        ELSE 0 
    END
    WHERE society_id = ?
");
$stmt->bind_param('si', $current_time, $society_id);
$stmt->execute();
$stmt->close();

// Auto update poll status
$stmt = $conn->prepare("
    UPDATE tbl_poll 
    SET is_active = CASE 
        WHEN end_date > ? THEN 1 
        ELSE 0 
    END
    WHERE society_id = ?
");
$stmt->bind_param('si', $current_time, $society_id);
$stmt->execute();
$stmt->close();

$view = $_GET['view'] ?? 'all';

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $action = $_POST['action'] ?? '';

    if ($action === 'add_notice') {
        $title = trim($_POST['title'] ?? '');
        $content = trim($_POST['content'] ?? '');
        $type = $_POST['type'] ?? 'general';
        $tower_id = intval($_POST['tower_id'] ?? 0) ?: null;
        $expires_at = $_POST['expires_at'] ?? null;
        $attachment = null;

if (isset($_FILES['attachment']) && $_FILES['attachment']['error'] === 0) {
    $uploadDir = __DIR__ . '/uploads/notices/';

    if (!is_dir($uploadDir)) {
        mkdir($uploadDir, 0777, true);
    }

    $ext = strtolower(pathinfo($_FILES['attachment']['name'], PATHINFO_EXTENSION));
    $allowed = ['jpg', 'jpeg', 'png', 'pdf', 'doc', 'docx'];

    if (in_array($ext, $allowed)) {
        $fileName = 'notice_' . time() . '_' . rand(1000, 9999) . '.' . $ext;
        $filePath = $uploadDir . $fileName;

        if (move_uploaded_file($_FILES['attachment']['tmp_name'], $filePath)) {
            $attachment = 'uploads/notices/' . $fileName;
        }
    }
}
       if ($expires_at !== null && $expires_at !== '') {
    $expires_at = str_replace('T', ' ', $expires_at) . ':00';

    if ($expires_at <= $current_time) {
        $_SESSION['flash_error'] = 'Please select future date and time only.';
        header("Location: notices.php?view=" . urlencode($view));
        exit;
    }
} else {
    $expires_at = null;
}

        if ($title !== '' && $content !== '') {
            $stmt = $conn->prepare(
                "INSERT INTO tbl_notice (society_id, tower_id, title, content, type, attachment, posted_by, expires_at)
VALUES (?, ?, ?, ?, ?, ?, ?, ?)"
            );
           $stmt->bind_param('iissssis', $society_id, $tower_id, $title, $content, $type, $attachment, $admin_id, $expires_at);
            $stmt->execute();
            $stmt->close();
            $_SESSION['flash_success'] = 'Notice posted successfully.';
        }
} elseif ($action === 'edit_notice') {
    $notice_id = intval($_POST['notice_id'] ?? 0);
    $title = trim($_POST['title'] ?? '');
    $content = trim($_POST['content'] ?? '');
    $type = $_POST['type'] ?? 'general';
    $tower_id = intval($_POST['tower_id'] ?? 0) ?: null;
    $expires_at = $_POST['expires_at'] ?? null;

  if ($expires_at !== null && $expires_at !== '') {
    $expires_at = str_replace('T', ' ', $expires_at) . ':00';

    if ($expires_at <= $current_time) {
        $_SESSION['flash_error'] = 'Please select future date and time only.';
        header("Location: notices.php?view=" . urlencode($view));
        exit;
    }
} else {
    $expires_at = null;
}

    $is_active = ($expires_at === null || $expires_at > $current_time) ? 1 : 0;

    if ($notice_id > 0 && $title !== '') {
        $stmt = $conn->prepare(
            "UPDATE tbl_notice 
             SET title = ?, content = ?, type = ?, tower_id = ?, is_active = ?, expires_at = ? 
             WHERE id = ? AND society_id = ?"
        );
       $stmt->bind_param('sssiisii', $title, $content, $type, $tower_id, $is_active, $expires_at, $notice_id, $society_id);
        $stmt->execute();
        $stmt->close();
        $_SESSION['flash_success'] = 'Notice updated.';
    }
    } elseif ($action === 'add_poll') {
        $question = trim($_POST['question'] ?? '');
        $options = array_filter(array_map('trim', $_POST['options'] ?? []), function($v) { return $v !== ''; });
       $end_date = $_POST['end_date'] ?? '';

if ($end_date !== '') {
    $end_date = str_replace('T', ' ', $end_date) . ':00';

    if ($end_date <= $current_time) {
        $_SESSION['flash_error'] = 'Please select future date and time only.';
        header("Location: notices.php?view=" . urlencode($view));
        exit;
    }
}

        if ($question !== '' && count($options) >= 2 && $end_date !== '') {
            $options_json = json_encode(array_values($options));
            $stmt = $conn->prepare(
                "INSERT INTO tbl_poll (society_id, question, options_json, end_date, created_by)
                 VALUES (?, ?, ?, ?, ?)"
            );
            $stmt->bind_param('isssi', $society_id, $question, $options_json, $end_date, $admin_id);
            $stmt->execute();
            $stmt->close();
            $_SESSION['flash_success'] = 'Poll created successfully.';
        }
   } elseif ($action === 'edit_poll') {
    $poll_id = intval($_POST['poll_id'] ?? 0);
    $question = trim($_POST['question'] ?? '');
    $options = array_filter(array_map('trim', $_POST['options'] ?? []), function($v) {
        return $v !== '';
    });
    $end_date = $_POST['end_date'] ?? '';

    if ($end_date !== '') {
        $end_date = str_replace('T', ' ', $end_date);

        if (strlen($end_date) === 16) {
            $end_date .= ':00';
        }

        if ($end_date <= $current_time) {
            $_SESSION['flash_error'] = 'Please select future date and time only.';
            header("Location: notices.php?view=" . urlencode($view));
            exit;
        }
    }

    if ($poll_id > 0 && $question !== '' && count($options) >= 2 && $end_date !== '') {
        $options_json = json_encode(array_values($options));
        $is_active = ($end_date > $current_time) ? 1 : 0;

        $stmt = $conn->prepare(
            "UPDATE tbl_poll 
             SET question = ?, options_json = ?, end_date = ?, is_active = ?
             WHERE id = ? AND society_id = ?"
        );
        $stmt->bind_param('sssiii', $question, $options_json, $end_date, $is_active, $poll_id, $society_id);
        $stmt->execute();

        if ($stmt->affected_rows >= 0) {
            $_SESSION['flash_success'] = 'Poll updated successfully.';
        } else {
            $_SESSION['flash_error'] = 'Poll not updated.';
        }

        $stmt->close();
    }
    } elseif ($action === 'delete_notice') {
    $notice_id = intval($_POST['notice_id'] ?? 0);

    if ($notice_id > 0) {
        $stmt = $conn->prepare("DELETE FROM tbl_notice WHERE id = ? AND society_id = ?");
        $stmt->bind_param('ii', $notice_id, $society_id);
        $stmt->execute();
        $stmt->close();

        $_SESSION['flash_success'] = 'Notice deleted.';
    }
} elseif ($action === 'delete_poll') {
    $poll_id = intval($_POST['poll_id'] ?? 0);

    if ($poll_id > 0) {
        $stmt = $conn->prepare("DELETE FROM tbl_poll WHERE id = ? AND society_id = ?");
        $stmt->bind_param('ii', $poll_id, $society_id);
        $stmt->execute();
        $stmt->close();

        $_SESSION['flash_success'] = 'Poll deleted.';
    }
    }

    header("Location: notices.php?view=" . urlencode($view));
    exit;
}

// Fetch Towers
$stmt = $conn->prepare("SELECT id, name FROM tbl_tower WHERE society_id = ? ORDER BY name");
$stmt->bind_param('i', $society_id);
$stmt->execute();
$towers = $stmt->get_result()->fetch_all(MYSQLI_ASSOC);
$stmt->close();

// Pagination logic
$page = max(1, intval($_GET['page'] ?? 1));
$per_page = 10;
$offset = ($page - 1) * $per_page;

$notice_condition = "";
if ($view === 'active_notices') {
    $notice_condition = "AND n.is_active = 1 AND (n.expires_at IS NULL OR n.expires_at > '$current_time')";
}

$limit_notice = ($view === 'all') ? "LIMIT 3" : "";

$stmt = $conn->prepare(
    "SELECT n.*, tw.name as tower_name, a.name as posted_by_name
     FROM tbl_notice n
     LEFT JOIN tbl_tower tw ON n.tower_id = tw.id
     LEFT JOIN tbl_admin a ON n.posted_by = a.id
     WHERE n.society_id = ? $notice_condition
     ORDER BY n.created_at ASC
     $limit_notice"
);

$stmt->bind_param('i', $society_id);
$stmt->execute();
$notices = $stmt->get_result()->fetch_all(MYSQLI_ASSOC);
$stmt->close();

$poll_condition = "";
if ($view === 'active_polls') {
    $poll_condition = "AND p.is_active = 1 AND p.end_date > '$current_time'";
}

$limit_poll = ($view === 'all') ? "LIMIT 3" : "";

$stmt = $conn->prepare(
    "SELECT p.*, (SELECT COUNT(*) FROM tbl_poll_vote WHERE poll_id = p.id) as total_votes
     FROM tbl_poll p
     WHERE p.society_id = ? $poll_condition
     ORDER BY p.created_at ASC
     $limit_poll"
);

$stmt->bind_param('i', $society_id);
$stmt->execute();
$polls = $stmt->get_result()->fetch_all(MYSQLI_ASSOC);
$stmt->close();

foreach ($polls as &$poll) {
    $poll['options'] = json_decode($poll['options_json'], true) ?: [];
    $poll['votes'] = [];
    $stmt = $conn->prepare("SELECT option_index, COUNT(*) as cnt FROM tbl_poll_vote WHERE poll_id = ? GROUP BY option_index");
    $stmt->bind_param('i', $poll['id']);
    $stmt->execute();
    $vote_result = $stmt->get_result()->fetch_all(MYSQLI_ASSOC);
    $stmt->close();
    foreach ($vote_result as $v) {
        $poll['votes'][$v['option_index']] = $v['cnt'];
    }
}
unset($poll);

// Stat Counts
$stmt = $conn->prepare("SELECT COUNT(*) as cnt FROM tbl_notice WHERE society_id = ?");
$stmt->bind_param('i', $society_id);
$stmt->execute();
$stat_total_notices = $stmt->get_result()->fetch_assoc()['cnt'];
$stmt->close();

$stmt = $conn->prepare("SELECT COUNT(*) as cnt FROM tbl_notice WHERE society_id = ? AND is_active = 1 AND (expires_at IS NULL OR expires_at > ?)");
$stmt->bind_param('is', $society_id, $current_time);
$stmt->execute();
$stat_active_notices = $stmt->get_result()->fetch_assoc()['cnt'];
$stmt->close();

$stmt = $conn->prepare("SELECT COUNT(*) as cnt FROM tbl_poll WHERE society_id = ?");
$stmt->bind_param('i', $society_id);
$stmt->execute();
$stat_polls = $stmt->get_result()->fetch_assoc()['cnt'];
$stmt->close();

$stmt = $conn->prepare("SELECT COUNT(*) as cnt FROM tbl_poll WHERE society_id = ? AND is_active = 1 AND end_date > ?");
$stmt->bind_param('is', $society_id, $current_time);
$stmt->execute();
$stat_active_polls = $stmt->get_result()->fetch_assoc()['cnt'];
$stmt->close();
require_once 'includes/header.php';
require_once 'includes/sidebar.php';
?>

<style>
/* Shadow effect matching the tower cards */
.tower-card-shadow {
    box-shadow: 
        0 10px 15px -3px rgba(0, 0, 0, 0.04), 
        0 4px 6px -2px rgba(0, 0, 0, 0.02),
        0 20px 25px -5px rgba(0, 0, 0, 0.03);
    transition: all 0.3s ease;
}
.tower-card-shadow:hover {
    transform: translateY(-2px);
    box-shadow: 
        0 20px 25px -5px rgba(0, 0, 0, 0.06), 
        0 10px 10px -5px rgba(0, 0, 0, 0.03);
}
</style>

<div class="flex items-center justify-between mb-6">
    <div>
        <h1 class="text-xl font-bold text-slate-800">Notices & Polls</h1>
        <p class="text-sm text-slate-500 mt-0.5">Communicate with residents</p>
    </div>
    <div class="flex gap-2">
        <button class="px-4 py-2 rounded-xl bg-indigo-500 text-white text-sm font-semibold hover:bg-indigo-600" onclick="document.getElementById('addNoticeModal').classList.remove('hidden')">
            <i class="fa-solid fa-plus mr-1.5"></i>Add Notice
        </button>
        <button class="px-4 py-2 rounded-xl bg-cyan-500 text-white text-sm font-semibold hover:bg-cyan-600" onclick="document.getElementById('addPollModal').classList.remove('hidden')">
            <i class="fa-solid fa-poll mr-1.5"></i>Create Poll
        </button>
    </div>
</div>

<div class="grid grid-cols-2 md:grid-cols-4 gap-4 mb-6">
    <?php
    $notice_stats = [
        ['Total Notices',  $stat_total_notices,  'fa-bullhorn',             'text-blue-600',    'bg-blue-50',    'border-blue-200',    'hover:bg-blue-50/60',    'hover:border-blue-400',    'group-hover:bg-blue-600 group-hover:text-white',    'total_notices'],
        ['Active Notices', $stat_active_notices, 'fa-circle-check',         'text-emerald-600', 'bg-emerald-50', 'border-emerald-200', 'hover:bg-emerald-50/60', 'hover:border-emerald-400', 'group-hover:bg-emerald-600 group-hover:text-white', 'active_notices'],
        ['Total Polls',    $stat_polls,          'fa-square-poll-vertical', 'text-indigo-600',  'bg-indigo-50',  'border-indigo-200',  'hover:bg-indigo-50/60',  'hover:border-indigo-400',  'group-hover:bg-indigo-600 group-hover:text-white',  'total_polls'],
        ['Active Polls',   $stat_active_polls,   'fa-chart-bar',            'text-cyan-600',    'bg-cyan-50',    'border-cyan-200',    'hover:bg-cyan-50/60',    'hover:border-cyan-400',    'group-hover:bg-cyan-600 group-hover:text-white',    'active_polls'],
    ];
    foreach ($notice_stats as $s):
    ?>
    <a href="?view=<?php echo $s[9]; ?>"
       class="bg-white rounded-xl border <?php echo $s[5]; ?> p-4 shadow-md hover:shadow-lg hover:-translate-y-0.5 <?php echo $s[6]; ?> <?php echo $s[7]; ?> transition-all cursor-pointer block group no-underline">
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

<div class="grid grid-cols-1 lg:grid-cols-12 gap-4">
    <?php if ($view === 'all' || strpos($view, 'notice') !== false): ?>
    <div class="<?php echo (strpos($view, 'notice') !== false) ? 'lg:col-span-12' : 'lg:col-span-7'; ?>">
        <div class="bg-white rounded-xl border border-slate-100 overflow-hidden tower-card-shadow">
            <div class="px-5 py-3.5 border-b border-slate-100 flex items-center gap-2">
    
    <?php if ($view !== 'all'): ?>
        <a href="notices.php" 
   class="text-slate-500 hover:text-slate-700 mr-2">
    <i class="fa-solid fa-arrow-left"></i>
</a>
    <?php endif; ?>

    <h3 class="text-sm font-semibold text-slate-800">
<?php
if ($view === 'active_notices') {
    echo 'Active Notices';
} else {
    echo 'All Notices';
}
?>
</h3>
</div>
            <div class="overflow-x-auto">
                <table class="w-full">
                    <thead>
                        <tr class="border-b border-slate-100">
                            <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Title</th>
                            <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Type</th>
                            <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Tower</th>
                            <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Attachment</th>
                            <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Active</th>
                            <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Actions</th>
                        </tr>
                    </thead>
                    <tbody>
                        <?php if (empty($notices)): ?>
                            <tr><td colspan="7" class="text-center text-slate-400 py-6 text-sm">No notices found.</td></tr>
                        <?php else: ?>
                            <?php foreach ($notices as $n): 
                               $expired = (!empty($n['expires_at']) && $n['expires_at'] <= $current_time);
                                $is_really_active = ($n['is_active'] == 1 && !$expired);
                            ?>
                                <tr class="border-b border-slate-50 hover:bg-slate-50/50">
                               <td class="px-5 py-2.5 text-sm text-slate-700 font-medium max-w-[200px] truncate"
    title="<?php echo htmlspecialchars($n['content']); ?>">
    <?php echo htmlspecialchars($n['title']); ?>
</td>
                                    <td class="px-5 py-2.5 text-sm"><span class="inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-semibold bg-slate-100 text-slate-500"><?php echo ucfirst($n['type']); ?></span></td>
                                    <td class="px-5 py-2.5 text-sm text-slate-600"><?php echo $n['tower_name'] ? htmlspecialchars($n['tower_name']) : 'All'; ?></td>
                                    <td class="px-5 py-2.5 text-sm">
    <?php if (!empty($n['attachment'])): ?>
        <a href="<?php echo htmlspecialchars($n['attachment']); ?>" target="_blank"
           class="text-indigo-600 hover:underline font-semibold">
            <i class="fa-solid fa-paperclip mr-1"></i>View
        </a>
    <?php else: ?>
        <span class="text-slate-400">-</span>
    <?php endif; ?>
</td>
                                    <td class="px-5 py-2.5 text-sm">
                                        <?php if ($is_really_active): ?>
                                            <i class="fas fa-check-circle text-emerald-500"></i>
                                        <?php else: ?>
                                            <i class="fas fa-times-circle text-orange-500"></i>
                                        <?php endif; ?>
                                    </td>
                                    <td class="px-5 py-2.5 text-sm">
                                        <div class="flex items-center gap-1">
                                            <button class="px-2 py-1 rounded-lg border border-indigo-200 text-indigo-600 text-xs hover:bg-indigo-50 edit-notice"
                                                    data-id="<?php echo $n['id']; ?>"
                                                    data-title="<?php echo htmlspecialchars($n['title']); ?>"
                                                    data-content="<?php echo htmlspecialchars($n['content']); ?>"
                                                    data-type="<?php echo $n['type']; ?>"
                                                    data-tower="<?php echo $n['tower_id'] ?? ''; ?>"
                                                    data-expires="<?php echo $n['expires_at'] ? date('Y-m-d\TH:i', strtotime($n['expires_at'])) : ''; ?>"
                                                    data-active="<?php echo $n['is_active']; ?>">
                                                <i class="fas fa-edit"></i>
                                            </button>
                                            <form method="POST" class="inline" action="notices.php?view=<?php echo htmlspecialchars($view); ?>">
                                                <input type="hidden" name="action" value="delete_notice">
                                                <input type="hidden" name="notice_id" value="<?php echo $n['id']; ?>">
                                                <button type="submit" class="px-2 py-1 rounded-lg border border-red-200 text-red-500 text-xs hover:bg-red-50"
                                                        onclick="return confirm('Delete this notice?')">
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
    <?php endif; ?>

    <?php if ($view === 'all' || strpos($view, 'poll') !== false): ?>
    <div class="<?php echo (strpos($view, 'poll') !== false) ? 'lg:col-span-12' : 'lg:col-span-5'; ?>">
        <div class="bg-white rounded-xl border border-slate-100 overflow-hidden tower-card-shadow">
            <div class="px-5 py-3.5 border-b border-slate-100 flex items-center gap-2">
    
    <?php if ($view !== 'all'): ?>
       <a href="notices.php" 
   class="text-slate-500 hover:text-slate-700 mr-2">
    <i class="fa-solid fa-arrow-left"></i>
</a>

    <?php endif; ?>

    <h3 class="text-sm font-semibold text-slate-800">
<?php
if ($view === 'active_polls') {
    echo 'Active Polls';
} else {
    echo 'All Polls';
}
?>
</h3>
</div>
            <div class="p-5">
                <?php if (empty($polls)): ?>
                    <p class="text-slate-400 text-sm text-center">No polls found.</p>
                <?php else: ?>
                    <?php foreach ($polls as $poll): 
$poll_expired = ($poll['end_date'] <= $current_time);
                    ?>
                        <div class="border border-slate-100 rounded-xl p-4 mb-3">
                            <div class="flex items-start justify-between mb-2">
                                <span class="text-sm font-semibold text-slate-800"><?php echo htmlspecialchars($poll['question']); ?></span>
                                <div class="flex gap-2">
                                    <button type="button" class="text-indigo-400 hover:text-indigo-600 edit-poll" 
                                            data-id="<?php echo $poll['id']; ?>"
                                            data-question="<?php echo htmlspecialchars($poll['question']); ?>"
                                            data-options='<?php echo htmlspecialchars($poll['options_json']); ?>'
                                            data-end="<?php echo date('Y-m-d\TH:i', strtotime($poll['end_date'])); ?>">
                                        <i class="fas fa-edit text-xs"></i>
                                    </button>
                                    <form method="POST" class="inline" action="notices.php?view=<?php echo htmlspecialchars($view); ?>">
                                        <input type="hidden" name="action" value="delete_poll">
                                        <input type="hidden" name="poll_id" value="<?php echo $poll['id']; ?>">
                                        <button type="submit" class="text-red-400 hover:text-red-600 p-0 border-0 bg-transparent"
                                                onclick="return confirm('Delete this poll?')">
                                            <i class="fas fa-trash text-xs"></i>
                                        </button>
                                    </form>
                                </div>
                            </div>
                            <p class="text-xs text-slate-400 mb-2 flex items-center gap-2">
                                Ends: <?php echo formatDate($poll['end_date']); ?> | Votes: <?php echo $poll['total_votes']; ?> |
                                <?php if (!$poll_expired): ?>
    <span class="text-emerald-500 font-semibold">Active</span>
<?php else: ?>
    <span class="text-orange-500 font-semibold">Inactive</span>
<?php endif; ?>
</p>
                            <?php if ($poll['total_votes'] > 0): ?>
                                <div class="space-y-1.5">
                                    <?php foreach ($poll['options'] as $idx => $opt): ?>
                                        <?php
                                        $vote_count = $poll['votes'][$idx] ?? 0;
                                        $pct = round(($vote_count / $poll['total_votes']) * 100);
                                        ?>
                                        <div>
                                            <div class="flex justify-between text-xs text-slate-600">
                                                <span><?php echo htmlspecialchars($opt); ?></span>
                                                <span><?php echo $vote_count; ?> (<?php echo $pct; ?>%)</span>
                                            </div>
                                            <div class="w-full bg-slate-100 rounded-full h-1.5 mt-0.5">
                                                <div class="bg-indigo-500 h-1.5 rounded-full" style="width:<?php echo $pct; ?>%"></div>
                                            </div>
                                        </div>
                                    <?php endforeach; ?>
                                </div>
                            <?php else: ?>
                                <div class="space-y-1">
                                    <?php foreach ($poll['options'] as $opt): ?>
                                        <div class="text-xs text-slate-400">- <?php echo htmlspecialchars($opt); ?></div>
                                    <?php endforeach; ?>
                                </div>
                            <?php endif; ?>
                        </div>
                    <?php endforeach; ?>
                <?php endif; ?>
            </div>
        </div>
    </div>
    <?php endif; ?>
</div>

<div class="fixed inset-0 z-[9999] flex items-center justify-center hidden" id="addNoticeModal">
    <div class="absolute inset-0 bg-slate-900/50 backdrop-blur-sm" onclick="this.parentElement.classList.add('hidden')"></div>
    <div class="relative bg-white rounded-2xl shadow-2xl w-full max-w-2xl mx-4">
       <form method="POST" action="notices.php?view=<?php echo htmlspecialchars($view); ?>" enctype="multipart/form-data">
            <input type="hidden" name="action" value="add_notice">
            <div class="modal-header border-b border-slate-100 px-5 py-3.5 flex justify-between items-center">
                <h5 class="text-sm font-semibold text-slate-800">Add Notice</h5>
                <button type="button" onclick="this.closest('[id]').classList.add('hidden')" class="text-slate-400 hover:text-slate-600"><i class="fa-solid fa-xmark"></i></button>
            </div>
            <div class="modal-body p-5 space-y-4">
                <div>
                    <label class="block text-xs font-semibold text-slate-600 mb-1">Title</label>
                    <input type="text" name="title" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400" required>
                </div>
                <div>
                    <label class="block text-xs font-semibold text-slate-600 mb-1">Content</label>
                    <textarea name="content" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400" rows="5" required></textarea>
                </div>
                <div class="grid grid-cols-1 md:grid-cols-3 gap-4">
                    <div>
                        <label class="block text-xs font-semibold text-slate-600 mb-1">Type</label>
                        <select name="type" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400">
                            <option value="general">General</option>
                            <option value="emergency">Emergency</option>
                            <option value="event">Event</option>
                            <option value="maintenance">Maintenance</option>
                        </select>
                    </div>
                    <div>
                        <label class="block text-xs font-semibold text-slate-600 mb-1">Tower (optional)</label>
                        <select name="tower_id" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400">
                            <option value="">All Towers</option>
                            <?php foreach ($towers as $t): ?>
                                <option value="<?php echo $t['id']; ?>"><?php echo htmlspecialchars($t['name']); ?></option>
                            <?php endforeach; ?>
                        </select>
                    </div>
                    <div>
                        <label class="block text-xs font-semibold text-slate-600 mb-1">Expires At</label>
                        <input type="datetime-local" name="expires_at" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400">
                    </div>
                    <div>
    <label class="block text-xs font-semibold text-slate-600 mb-1">Attachment</label>
    <input type="file" name="attachment"
           accept=".jpg,.jpeg,.png,.pdf,.doc,.docx"
           class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400">
</div>
                </div>
            </div>
            <div class="modal-footer border-t border-slate-100 px-5 py-3 text-right">
                <button type="button" class="px-4 py-2 rounded-xl border border-slate-200 text-slate-600 text-sm font-semibold hover:bg-slate-50" onclick="this.closest('[id]').classList.add('hidden')">Cancel</button>
                <button type="submit" class="px-4 py-2 rounded-xl bg-indigo-500 text-white text-sm font-semibold hover:bg-indigo-600">Post Notice</button>
            </div>
        </form>
    </div>
</div>

<div class="fixed inset-0 z-[9999] flex items-center justify-center hidden" id="editNoticeModal">
    <div class="absolute inset-0 bg-slate-900/50 backdrop-blur-sm" onclick="this.parentElement.classList.add('hidden')"></div>
    <div class="relative bg-white rounded-2xl shadow-2xl w-full max-w-2xl mx-4">
        <form method="POST" action="notices.php?view=<?php echo htmlspecialchars($view); ?>">
            <input type="hidden" name="action" value="edit_notice">
            <input type="hidden" name="notice_id" id="edit_notice_id">
            <div class="modal-header border-b border-slate-100 px-5 py-3.5 relative flex justify-between items-center">
                <h5 class="text-sm font-semibold text-slate-800">Edit Notice</h5>
                <button type="button" onclick="document.getElementById('editNoticeModal').classList.add('hidden')" class="text-slate-400 hover:text-slate-600 text-lg">
                    <i class="fa-solid fa-xmark"></i>
                </button>
            </div>
            <div class="modal-body p-5 space-y-4">
                <div>
                    <label class="block text-xs font-semibold text-slate-600 mb-1">Title</label>
                    <input type="text" name="title" id="edit_notice_title" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400" required>
                </div>
                <div>
                    <label class="block text-xs font-semibold text-slate-600 mb-1">Content</label>
                    <textarea name="content" id="edit_notice_content" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400" rows="5" required></textarea>
                </div>
                <div class="grid grid-cols-1 md:grid-cols-3 gap-4">
                    <div>
                        <label class="block text-xs font-semibold text-slate-600 mb-1">Type</label>
                        <select name="type" id="edit_notice_type" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400">
                            <option value="general">General</option>
                            <option value="emergency">Emergency</option>
                            <option value="event">Event</option>
                            <option value="maintenance">Maintenance</option>
                        </select>
                    </div>
                    <div>
                        <label class="block text-xs font-semibold text-slate-600 mb-1">Tower</label>
                        <select name="tower_id" id="edit_notice_tower" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400">
                            <option value="">All Towers</option>
                            <?php foreach ($towers as $t): ?>
                                <option value="<?php echo $t['id']; ?>"><?php echo htmlspecialchars($t['name']); ?></option>
                            <?php endforeach; ?>
                        </select>
                    </div>
                    <div>
                        <label class="block text-xs font-semibold text-slate-600 mb-1">Expires At</label>
                        <input type="datetime-local" name="expires_at" id="edit_notice_expires" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400">
                    </div>
                </div>
                
            </div>
            <div class="modal-footer border-t border-slate-100 px-5 py-3 text-right">
                <button type="button" class="px-4 py-2 rounded-xl border border-slate-200 text-slate-600 text-sm font-semibold hover:bg-slate-50" onclick="this.closest('[id]').classList.add('hidden')">Cancel</button>
                <button type="submit" class="px-4 py-2 rounded-xl bg-indigo-500 text-white text-sm font-semibold hover:bg-indigo-600">Save Changes</button>
            </div>
        </form>
    </div>
</div>

<div class="fixed inset-0 z-[9999] flex items-center justify-center hidden" id="addPollModal">
    <div class="absolute inset-0 bg-slate-900/50 backdrop-blur-sm" onclick="this.parentElement.classList.add('hidden')"></div>
    <div class="relative bg-white rounded-2xl shadow-2xl w-full max-w-md mx-4">
        <form method="POST" action="notices.php?view=<?php echo htmlspecialchars($view); ?>">
            <input type="hidden" name="action" value="add_poll">
            <div class="modal-header border-b border-slate-100 px-5 py-3.5 flex justify-between items-center">
                <h5 class="text-sm font-semibold text-slate-800">Create Poll</h5>
                <button type="button" onclick="this.closest('[id]').classList.add('hidden')" class="text-slate-400 hover:text-slate-600 text-lg"><i class="fa-solid fa-xmark"></i></button>
            </div>
            <div class="modal-body p-5 space-y-4">
                <div>
                    <label class="block text-xs font-semibold text-slate-600 mb-1">Question</label>
                    <input type="text" name="question" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400" required>
                </div>
                <div>
                    <label class="block text-xs font-semibold text-slate-600 mb-1">Options</label>
                    <div id="pollOptions" class="space-y-2">
                        <input type="text" name="options[]" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400" placeholder="Option 1" required>
                        <input type="text" name="options[]" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400" placeholder="Option 2" required>
                    </div>
                    <button type="button" class="mt-2 px-3 py-1.5 rounded-lg border border-slate-200 text-slate-500 text-xs font-semibold hover:bg-slate-50" id="addOptionBtn">
                        <i class="fas fa-plus mr-1"></i>Add Option
                    </button>
                </div>
                <div>
                    <label class="block text-xs font-semibold text-slate-600 mb-1">End Date</label>
                    <input type="datetime-local" name="end_date" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400" required>
                </div>
            </div>
            <div class="modal-footer border-t border-slate-100 px-5 py-3 text-right">
                <button type="button" class="px-4 py-2 rounded-xl border border-slate-200 text-slate-600 text-sm font-semibold hover:bg-slate-50" onclick="this.closest('[id]').classList.add('hidden')">Cancel</button>
                <button type="submit" class="px-4 py-2 rounded-xl bg-indigo-500 text-white text-sm font-semibold hover:bg-indigo-600">Create Poll</button>
            </div>
        </form>
    </div>
</div>

<div class="fixed inset-0 z-[9999] flex items-center justify-center hidden" id="editPollModal">
    <div class="absolute inset-0 bg-slate-900/50 backdrop-blur-sm" onclick="this.parentElement.classList.add('hidden')"></div>
    <div class="relative bg-white rounded-2xl shadow-2xl w-full max-w-md mx-4">
        <form method="POST" action="notices.php?view=<?php echo htmlspecialchars($view); ?>">
            <input type="hidden" name="action" value="edit_poll">
            <input type="hidden" name="poll_id" id="edit_poll_id">
            <div class="modal-header border-b border-slate-100 px-5 py-3.5 flex justify-between items-center">
                <h5 class="text-sm font-semibold text-slate-800">Edit Poll</h5>
                <button type="button" onclick="this.closest('[id]').classList.add('hidden')" class="text-slate-400 hover:text-slate-600 text-lg"><i class="fa-solid fa-xmark"></i></button>
            </div>
            <div class="modal-body p-5 space-y-4">
                <div>
                    <label class="block text-xs font-semibold text-slate-600 mb-1">Question</label>
                    <input type="text" name="question" id="edit_poll_question" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400" required>
                </div>
                <div>
                    <label class="block text-xs font-semibold text-slate-600 mb-1">Options</label>
                    <div id="editPollOptions" class="space-y-2"></div>
                    <button type="button" class="mt-2 px-3 py-1.5 rounded-lg border border-slate-200 text-slate-500 text-xs font-semibold hover:bg-slate-50" id="addEditOptionBtn">
                        <i class="fas fa-plus mr-1"></i>Add Option
                    </button>
                </div>
                <div>
                    <label class="block text-xs font-semibold text-slate-600 mb-1">End Date</label>
                    <input type="datetime-local" name="end_date" id="edit_poll_end" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400" required>
                </div>
            </div>
            <div class="modal-footer border-t border-slate-100 px-5 py-3 text-right">
                <button type="button" class="px-4 py-2 rounded-xl border border-slate-200 text-slate-600 text-sm font-semibold hover:bg-slate-50" onclick="this.closest('[id]').classList.add('hidden')">Cancel</button>
                <button type="submit" class="px-4 py-2 rounded-xl bg-indigo-500 text-white text-sm font-semibold hover:bg-indigo-600">Update Poll</button>
            </div>
        </form>
    </div>
</div>

<?php require_once 'includes/footer.php'; ?>

<script>
$(document).ready(function() {
    if (window.history.replaceState) {
        window.history.replaceState(null, null, window.location.href);
    }

    $('#addOptionBtn').on('click', function() {
        $('#pollOptions').append(
            '<div class="flex gap-2">' +
            '<input type="text" name="options[]" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400" placeholder="New Option">' +
            '<button type="button" class="px-2.5 py-1.5 rounded-lg border border-red-200 text-red-500 text-xs hover:bg-red-50 remove-option"><i class="fas fa-times"></i></button>' +
            '</div>'
        );
    });

    $(document).on('click', '.remove-option', function() {
        $(this).closest('.flex').remove();
    });

    $('.edit-notice').on('click', function() {
        $('#edit_notice_id').val($(this).data('id'));
        $('#edit_notice_title').val($(this).data('title'));
        $('#edit_notice_content').val($(this).data('content'));
        $('#edit_notice_type').val($(this).data('type'));
        $('#edit_notice_tower').val($(this).data('tower'));
        $('#edit_notice_expires').val($(this).data('expires'));
      
        $('#editNoticeModal').removeClass('hidden');
    });

    $('.edit-poll').on('click', function() {
        const id = $(this).data('id');
        const question = $(this).data('question');
        const options = $(this).data('options');
        const endDate = $(this).data('end');

        $('#edit_poll_id').val(id);
        $('#edit_poll_question').val(question);
        $('#edit_poll_end').val(endDate);

        $('#editPollOptions').empty();
        options.forEach((opt, index) => {
            const removeBtn = index > 1 ? '<button type="button" class="px-2.5 py-1.5 rounded-lg border border-red-200 text-red-500 text-xs hover:bg-red-50 remove-option"><i class="fas fa-times"></i></button>' : '';
            $('#editPollOptions').append(`
                <div class="flex gap-2">
                    <input type="text" name="options[]" value="${opt}" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400" required>
                    ${removeBtn}
                </div>
            `);
        });
        $('#editPollModal').removeClass('hidden');
    });

    $('#addEditOptionBtn').on('click', function() {
        $('#editPollOptions').append(`
            <div class="flex gap-2">
                <input type="text" name="options[]" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400" placeholder="New Option">
                <button type="button" class="px-2.5 py-1.5 rounded-lg border border-red-200 text-red-500 text-xs hover:bg-red-50 remove-option"><i class="fas fa-times"></i></button>
            </div>
        `);
    });
});
$('form').on('submit', function() {
    const btn = $(this).find('button[type="submit"]');
    const action = $(this).find('input[name="action"]').val();

    if (btn.length) {
        if (action === 'edit_poll') {
            btn.html('Updating...');
        } else if (action === 'add_poll') {
            btn.html('Creating...');
        } else if (action === 'edit_notice') {
            btn.html('Saving...');
        } else if (action === 'add_notice') {
            btn.html('Posting...');
        }

        btn.addClass('opacity-60 cursor-not-allowed');

        setTimeout(function() {
            btn.prop('disabled', true);
        }, 100);
    }
});
</script>
