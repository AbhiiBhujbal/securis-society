<?php
require_once 'includes/auth_check.php';
require_once __DIR__ . '/../include/dbconfig.php';
require_once __DIR__ . '/../include/helpers.php';

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $action = $_POST['action'] ?? '';

    if ($action === 'add_notice') {
        $title = trim($_POST['title'] ?? '');
        $content = trim($_POST['content'] ?? '');
        $type = $_POST['type'] ?? 'general';
        $tower_id = intval($_POST['tower_id'] ?? 0) ?: null;
        $expires_at = $_POST['expires_at'] ?? null;
        if ($expires_at === '') $expires_at = null;

        if ($title !== '' && $content !== '') {
            $stmt = $conn->prepare(
                "INSERT INTO tbl_notice (society_id, tower_id, title, content, type, posted_by, expires_at)
                 VALUES (?, ?, ?, ?, ?, ?, ?)"
            );
            $stmt->bind_param('iisssis', $society_id, $tower_id, $title, $content, $type, $admin_id, $expires_at);
            $stmt->execute();
            $stmt->close();
            $_SESSION['flash_success'] = 'Notice posted successfully.';
        } else {
            $_SESSION['flash_error'] = 'Title and content are required.';
        }
    } elseif ($action === 'edit_notice') {
        $notice_id = intval($_POST['notice_id'] ?? 0);
        $title = trim($_POST['title'] ?? '');
        $content = trim($_POST['content'] ?? '');
        $type = $_POST['type'] ?? 'general';
        $tower_id = intval($_POST['tower_id'] ?? 0) ?: null;
        $is_active = isset($_POST['is_active']) ? 1 : 0;

        if ($notice_id > 0 && $title !== '') {
            $stmt = $conn->prepare(
                "UPDATE tbl_notice SET title = ?, content = ?, type = ?, tower_id = ?, is_active = ? WHERE id = ? AND society_id = ?"
            );
            $stmt->bind_param('sssiiii', $title, $content, $type, $tower_id, $is_active, $notice_id, $society_id);
            $stmt->execute();
            $stmt->close();
            $_SESSION['flash_success'] = 'Notice updated.';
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
    } elseif ($action === 'add_poll') {
        $question = trim($_POST['question'] ?? '');
        $options = array_filter(array_map('trim', $_POST['options'] ?? []), function($v) { return $v !== ''; });
        $end_date = $_POST['end_date'] ?? '';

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
        } else {
            $_SESSION['flash_error'] = 'Question, at least 2 options, and end date are required.';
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

    header('Location: notices');
    exit;
}

// Get towers for dropdown
$stmt = $conn->prepare("SELECT id, name FROM tbl_tower WHERE society_id = ? ORDER BY name");
$stmt->bind_param('i', $society_id);
$stmt->execute();
$towers = $stmt->get_result()->fetch_all(MYSQLI_ASSOC);
$stmt->close();

// Get notices
$page = max(1, intval($_GET['page'] ?? 1));
$per_page = 10;
$offset = ($page - 1) * $per_page;

$stmt = $conn->prepare(
    "SELECT n.*, tw.name as tower_name, a.name as posted_by_name
     FROM tbl_notice n
     LEFT JOIN tbl_tower tw ON n.tower_id = tw.id
     LEFT JOIN tbl_admin a ON n.posted_by = a.id
     WHERE n.society_id = ?
     ORDER BY n.created_at DESC
     LIMIT ? OFFSET ?"
);
$stmt->bind_param('iii', $society_id, $per_page, $offset);
$stmt->execute();
$notices = $stmt->get_result()->fetch_all(MYSQLI_ASSOC);
$stmt->close();

$stmt = $conn->prepare("SELECT COUNT(*) as cnt FROM tbl_notice WHERE society_id = ?");
$stmt->bind_param('i', $society_id);
$stmt->execute();
$total_notices = $stmt->get_result()->fetch_assoc()['cnt'];
$stmt->close();
$total_pages = max(1, ceil($total_notices / $per_page));

// Get polls with vote counts
$stmt = $conn->prepare(
    "SELECT p.*, (SELECT COUNT(*) FROM tbl_poll_vote WHERE poll_id = p.id) as total_votes
     FROM tbl_poll p
     WHERE p.society_id = ?
     ORDER BY p.created_at DESC"
);
$stmt->bind_param('i', $society_id);
$stmt->execute();
$polls = $stmt->get_result()->fetch_all(MYSQLI_ASSOC);
$stmt->close();

// Get vote counts per option for each poll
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

// Stats for notices page
$stmt = $conn->prepare("SELECT COUNT(*) as cnt FROM tbl_notice WHERE society_id = ?");
$stmt->bind_param('i', $society_id); $stmt->execute(); $stat_total_notices = $stmt->get_result()->fetch_assoc()['cnt']; $stmt->close();

$stat_active_notices = $stat_total_notices; // All notices are active by default

$stmt = $conn->prepare("SELECT COUNT(*) as cnt FROM tbl_poll WHERE society_id = ?");
$stmt->bind_param('i', $society_id); $stmt->execute(); $stat_polls = $stmt->get_result()->fetch_assoc()['cnt']; $stmt->close();

$stmt = $conn->prepare("SELECT COUNT(*) as cnt FROM tbl_poll WHERE society_id = ? AND end_date >= CURDATE()");
$stmt->bind_param('i', $society_id); $stmt->execute(); $stat_active_polls = $stmt->get_result()->fetch_assoc()['cnt']; $stmt->close();

require_once 'includes/header.php';
require_once 'includes/sidebar.php';
?>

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

<!-- Stats -->
<div class="grid grid-cols-2 md:grid-cols-4 gap-4 mb-6">
    <div class="bg-white rounded-xl border border-slate-100 p-4">
        <div class="flex items-center justify-between">
            <div>
                <div class="text-[10px] font-semibold text-slate-400 uppercase tracking-wide">Total Notices</div>
                <div class="text-2xl font-extrabold text-slate-800 mt-1"><?php echo $stat_total_notices; ?></div>
            </div>
            <div class="w-9 h-9 rounded-xl bg-blue-50 flex items-center justify-center">
                <i class="fa-solid fa-bullhorn text-sm text-blue-600"></i>
            </div>
        </div>
    </div>
    <div class="bg-white rounded-xl border border-slate-100 p-4">
        <div class="flex items-center justify-between">
            <div>
                <div class="text-[10px] font-semibold text-slate-400 uppercase tracking-wide">Active</div>
                <div class="text-2xl font-extrabold text-slate-800 mt-1"><?php echo $stat_active_notices; ?></div>
            </div>
            <div class="w-9 h-9 rounded-xl bg-emerald-50 flex items-center justify-center">
                <i class="fa-solid fa-circle-check text-sm text-emerald-600"></i>
            </div>
        </div>
    </div>
    <div class="bg-white rounded-xl border border-slate-100 p-4">
        <div class="flex items-center justify-between">
            <div>
                <div class="text-[10px] font-semibold text-slate-400 uppercase tracking-wide">Total Polls</div>
                <div class="text-2xl font-extrabold text-slate-800 mt-1"><?php echo $stat_polls; ?></div>
            </div>
            <div class="w-9 h-9 rounded-xl bg-indigo-50 flex items-center justify-center">
                <i class="fa-solid fa-square-poll-vertical text-sm text-indigo-600"></i>
            </div>
        </div>
    </div>
    <div class="bg-white rounded-xl border border-slate-100 p-4">
        <div class="flex items-center justify-between">
            <div>
                <div class="text-[10px] font-semibold text-slate-400 uppercase tracking-wide">Active Polls</div>
                <div class="text-2xl font-extrabold text-slate-800 mt-1"><?php echo $stat_active_polls; ?></div>
            </div>
            <div class="w-9 h-9 rounded-xl bg-cyan-50 flex items-center justify-center">
                <i class="fa-solid fa-chart-bar text-sm text-cyan-600"></i>
            </div>
        </div>
    </div>
</div>

<div class="grid grid-cols-1 lg:grid-cols-12 gap-4">
    <div class="lg:col-span-7">
        <div class="bg-white rounded-xl border border-slate-100 overflow-hidden">
            <div class="px-5 py-3.5 border-b border-slate-100">
                <h3 class="text-sm font-semibold text-slate-800">Notices</h3>
            </div>
            <div class="overflow-x-auto">
                <table class="w-full">
                    <thead>
                        <tr class="border-b border-slate-100">
                            <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Title</th>
                            <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Type</th>
                            <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Tower</th>
                            <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Date</th>
                            <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Active</th>
                            <th class="text-[11px] font-semibold text-slate-400 uppercase tracking-wide px-5 py-2.5 text-left">Actions</th>
                        </tr>
                    </thead>
                    <tbody>
                        <?php if (empty($notices)): ?>
                            <tr><td colspan="6" class="text-center text-slate-400 py-6 text-sm">No notices</td></tr>
                        <?php else: ?>
                            <?php foreach ($notices as $n): ?>
                                <tr class="border-b border-slate-50 hover:bg-slate-50/50">
                                    <td class="px-5 py-2.5 text-sm text-slate-700 font-medium max-w-[200px] truncate"><?php echo htmlspecialchars($n['title']); ?></td>
                                    <td class="px-5 py-2.5 text-sm"><span class="inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-semibold bg-slate-100 text-slate-500"><?php echo ucfirst($n['type']); ?></span></td>
                                    <td class="px-5 py-2.5 text-sm text-slate-600"><?php echo $n['tower_name'] ? htmlspecialchars($n['tower_name']) : 'All'; ?></td>
                                    <td class="px-5 py-2.5 text-sm text-slate-500"><?php echo formatDate($n['created_at']); ?></td>
                                    <td class="px-5 py-2.5 text-sm"><?php echo $n['is_active'] ? '<i class="fas fa-check-circle text-emerald-500"></i>' : '<i class="fas fa-times-circle text-slate-300"></i>'; ?></td>
                                    <td class="px-5 py-2.5 text-sm">
                                        <div class="flex items-center gap-1">
                                            <button class="px-2 py-1 rounded-lg border border-indigo-200 text-indigo-600 text-xs hover:bg-indigo-50 edit-notice"
                                                    data-id="<?php echo $n['id']; ?>"
                                                    data-title="<?php echo htmlspecialchars($n['title']); ?>"
                                                    data-content="<?php echo htmlspecialchars($n['content']); ?>"
                                                    data-type="<?php echo $n['type']; ?>"
                                                    data-tower="<?php echo $n['tower_id'] ?? ''; ?>"
                                                    data-active="<?php echo $n['is_active']; ?>">
                                                <i class="fas fa-edit"></i>
                                            </button>
                                            <form method="POST" class="inline">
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
            <?php if ($total_pages > 1): ?>
                <div class="px-5 py-3 border-t border-slate-100 flex justify-center gap-1">
                    <?php for ($p = 1; $p <= $total_pages; $p++): ?>
                        <a href="?page=<?php echo $p; ?>" class="px-2.5 py-1 rounded-lg text-xs font-semibold no-underline <?php echo $p === $page ? 'bg-indigo-500 text-white' : 'text-slate-500 hover:bg-slate-100'; ?>"><?php echo $p; ?></a>
                    <?php endfor; ?>
                </div>
            <?php endif; ?>
        </div>
    </div>
    <div class="lg:col-span-5">
        <div class="bg-white rounded-xl border border-slate-100 overflow-hidden">
            <div class="px-5 py-3.5 border-b border-slate-100">
                <h3 class="text-sm font-semibold text-slate-800">Polls</h3>
            </div>
            <div class="p-5">
                <?php if (empty($polls)): ?>
                    <p class="text-slate-400 text-sm text-center">No polls created yet.</p>
                <?php else: ?>
                    <?php foreach ($polls as $poll): ?>
                        <div class="border border-slate-100 rounded-xl p-4 mb-3">
                            <div class="flex items-start justify-between mb-2">
                                <span class="text-sm font-semibold text-slate-800"><?php echo htmlspecialchars($poll['question']); ?></span>
                                <form method="POST" class="inline">
                                    <input type="hidden" name="action" value="delete_poll">
                                    <input type="hidden" name="poll_id" value="<?php echo $poll['id']; ?>">
                                    <button type="submit" class="text-red-400 hover:text-red-600 p-0 border-0 bg-transparent"
                                            onclick="return confirm('Delete this poll?')">
                                        <i class="fas fa-trash text-xs"></i>
                                    </button>
                                </form>
                            </div>
                            <p class="text-xs text-slate-400 mb-2">Ends: <?php echo formatDate($poll['end_date']); ?> | Votes: <?php echo $poll['total_votes']; ?></p>
                            <?php if ($poll['total_votes'] > 0): ?>
                                <div class="space-y-1.5">
                                    <?php foreach ($poll['options'] as $idx => $opt): ?>
                                        <?php
                                        $vote_count = $poll['votes'][$idx] ?? 0;
                                        $pct = $poll['total_votes'] > 0 ? round(($vote_count / $poll['total_votes']) * 100) : 0;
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

<!-- Add Notice Modal -->
<div class="fixed inset-0 z-[9999] flex items-center justify-center hidden" id="addNoticeModal">
    <div class="absolute inset-0 bg-slate-900/50 backdrop-blur-sm" onclick="this.parentElement.classList.add('hidden')"></div>
    <div class="relative bg-white rounded-2xl shadow-2xl w-full max-w-2xl mx-4">
            <form method="POST">
                <input type="hidden" name="action" value="add_notice">
                <div class="modal-header border-b border-slate-100 px-5 py-3.5">
                    <h5 class="text-sm font-semibold text-slate-800">Add Notice</h5>
                    <button type="button" onclick="this.closest('[id]').classList.add('hidden')" class="text-slate-400 hover:text-slate-600"><i class="fa-solid fa-xmark"></i></button>
                </div>
                <div class="modal-body p-5 space-y-4">
                    <div>
                        <label class="block text-xs font-semibold text-slate-600 mb-1">Title</label>
                        <input type="text" name="title" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 focus:ring-2 focus:ring-indigo-500/10" required>
                    </div>
                    <div>
                        <label class="block text-xs font-semibold text-slate-600 mb-1">Content</label>
                        <textarea name="content" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 focus:ring-2 focus:ring-indigo-500/10" rows="5" required></textarea>
                    </div>
                    <div class="grid grid-cols-1 md:grid-cols-3 gap-4">
                        <div>
                            <label class="block text-xs font-semibold text-slate-600 mb-1">Type</label>
                            <select name="type" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 focus:ring-2 focus:ring-indigo-500/10">
                                <option value="general">General</option>
                                <option value="emergency">Emergency</option>
                                <option value="event">Event</option>
                                <option value="maintenance">Maintenance</option>
                            </select>
                        </div>
                        <div>
                            <label class="block text-xs font-semibold text-slate-600 mb-1">Tower (optional)</label>
                            <select name="tower_id" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 focus:ring-2 focus:ring-indigo-500/10">
                                <option value="">All Towers</option>
                                <?php foreach ($towers as $t): ?>
                                    <option value="<?php echo $t['id']; ?>"><?php echo htmlspecialchars($t['name']); ?></option>
                                <?php endforeach; ?>
                            </select>
                        </div>
                        <div>
                            <label class="block text-xs font-semibold text-slate-600 mb-1">Expires At</label>
                            <input type="datetime-local" name="expires_at" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 focus:ring-2 focus:ring-indigo-500/10">
                        </div>
                    </div>
                </div>
                <div class="modal-footer border-t border-slate-100 px-5 py-3">
                    <button type="button" class="px-4 py-2 rounded-xl border border-slate-200 text-slate-600 text-sm font-semibold hover:bg-slate-50" onclick="this.closest('[id]').classList.add('hidden')">Cancel</button>
                    <button type="submit" class="px-4 py-2 rounded-xl bg-indigo-500 text-white text-sm font-semibold hover:bg-indigo-600">Post Notice</button>
                </div>
            </form>
    </div>
</div>

<!-- Edit Notice Modal -->
<div class="fixed inset-0 z-[9999] flex items-center justify-center hidden" id="editNoticeModal">
    <div class="absolute inset-0 bg-slate-900/50 backdrop-blur-sm" onclick="this.parentElement.classList.add('hidden')"></div>
    <div class="relative bg-white rounded-2xl shadow-2xl w-full max-w-2xl mx-4">
            <form method="POST">
                <input type="hidden" name="action" value="edit_notice">
                <input type="hidden" name="notice_id" id="edit_notice_id">
                <div class="modal-header border-b border-slate-100 px-5 py-3.5">
                    <h5 class="text-sm font-semibold text-slate-800">Edit Notice</h5>
                    <button type="button" onclick="this.closest('[id]').classList.add('hidden')" class="text-slate-400 hover:text-slate-600"><i class="fa-solid fa-xmark"></i></button>
                </div>
                <div class="modal-body p-5 space-y-4">
                    <div>
                        <label class="block text-xs font-semibold text-slate-600 mb-1">Title</label>
                        <input type="text" name="title" id="edit_notice_title" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 focus:ring-2 focus:ring-indigo-500/10" required>
                    </div>
                    <div>
                        <label class="block text-xs font-semibold text-slate-600 mb-1">Content</label>
                        <textarea name="content" id="edit_notice_content" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 focus:ring-2 focus:ring-indigo-500/10" rows="5" required></textarea>
                    </div>
                    <div class="grid grid-cols-1 md:grid-cols-3 gap-4">
                        <div>
                            <label class="block text-xs font-semibold text-slate-600 mb-1">Type</label>
                            <select name="type" id="edit_notice_type" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 focus:ring-2 focus:ring-indigo-500/10">
                                <option value="general">General</option>
                                <option value="emergency">Emergency</option>
                                <option value="event">Event</option>
                                <option value="maintenance">Maintenance</option>
                            </select>
                        </div>
                        <div>
                            <label class="block text-xs font-semibold text-slate-600 mb-1">Tower</label>
                            <select name="tower_id" id="edit_notice_tower" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 focus:ring-2 focus:ring-indigo-500/10">
                                <option value="">All Towers</option>
                                <?php foreach ($towers as $t): ?>
                                    <option value="<?php echo $t['id']; ?>"><?php echo htmlspecialchars($t['name']); ?></option>
                                <?php endforeach; ?>
                            </select>
                        </div>
                        <div class="flex items-end pb-1">
                            <div class="flex items-center gap-2">
                                <input type="checkbox" name="is_active" id="edit_notice_active" class="rounded border-slate-300 text-indigo-500 focus:ring-indigo-500" value="1">
                                <label for="edit_notice_active" class="text-sm text-slate-600">Active</label>
                            </div>
                        </div>
                    </div>
                </div>
                <div class="modal-footer border-t border-slate-100 px-5 py-3">
                    <button type="button" class="px-4 py-2 rounded-xl border border-slate-200 text-slate-600 text-sm font-semibold hover:bg-slate-50" onclick="this.closest('[id]').classList.add('hidden')">Cancel</button>
                    <button type="submit" class="px-4 py-2 rounded-xl bg-indigo-500 text-white text-sm font-semibold hover:bg-indigo-600">Save Changes</button>
                </div>
            </form>
    </div>
</div>

<!-- Add Poll Modal -->
<div class="fixed inset-0 z-[9999] flex items-center justify-center hidden" id="addPollModal">
    <div class="absolute inset-0 bg-slate-900/50 backdrop-blur-sm" onclick="this.parentElement.classList.add('hidden')"></div>
    <div class="relative bg-white rounded-2xl shadow-2xl w-full max-w-md mx-4">
            <form method="POST">
                <input type="hidden" name="action" value="add_poll">
                <div class="modal-header border-b border-slate-100 px-5 py-3.5">
                    <h5 class="text-sm font-semibold text-slate-800">Create Poll</h5>
                    <button type="button" onclick="this.closest('[id]').classList.add('hidden')" class="text-slate-400 hover:text-slate-600"><i class="fa-solid fa-xmark"></i></button>
                </div>
                <div class="modal-body p-5 space-y-4">
                    <div>
                        <label class="block text-xs font-semibold text-slate-600 mb-1">Question</label>
                        <input type="text" name="question" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 focus:ring-2 focus:ring-indigo-500/10" required>
                    </div>
                    <div>
                        <label class="block text-xs font-semibold text-slate-600 mb-1">Options</label>
                        <div id="pollOptions" class="space-y-2">
                            <input type="text" name="options[]" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 focus:ring-2 focus:ring-indigo-500/10" placeholder="Option 1" required>
                            <input type="text" name="options[]" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 focus:ring-2 focus:ring-indigo-500/10" placeholder="Option 2" required>
                        </div>
                        <button type="button" class="mt-2 px-3 py-1.5 rounded-lg border border-slate-200 text-slate-500 text-xs font-semibold hover:bg-slate-50" id="addOptionBtn">
                            <i class="fas fa-plus mr-1"></i>Add Option
                        </button>
                    </div>
                    <div>
                        <label class="block text-xs font-semibold text-slate-600 mb-1">End Date</label>
                        <input type="datetime-local" name="end_date" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 focus:ring-2 focus:ring-indigo-500/10" required>
                    </div>
                </div>
                <div class="modal-footer border-t border-slate-100 px-5 py-3">
                    <button type="button" class="px-4 py-2 rounded-xl border border-slate-200 text-slate-600 text-sm font-semibold hover:bg-slate-50" onclick="this.closest('[id]').classList.add('hidden')">Cancel</button>
                    <button type="submit" class="px-4 py-2 rounded-xl bg-indigo-500 text-white text-sm font-semibold hover:bg-indigo-600">Create Poll</button>
                </div>
            </form>
    </div>
</div>

<?php require_once 'includes/footer.php'; ?>
<script>
$(document).ready(function() {
    var optCount = 2;
    $('#addOptionBtn').on('click', function() {
        optCount++;
        $('#pollOptions').append(
            '<div class="flex gap-2">' +
            '<input type="text" name="options[]" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 focus:ring-2 focus:ring-indigo-500/10" placeholder="Option ' + optCount + '">' +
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
        if ($(this).data('active') == 1) {
            $('#edit_notice_active').prop('checked', true);
        } else {
            $('#edit_notice_active').prop('checked', false);
        }
        $('#editNoticeModal').removeClass('hidden');
    });
});
</script>
