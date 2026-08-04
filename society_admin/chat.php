<?php
require_once 'includes/auth_check.php';
require_once __DIR__ . '/../include/dbconfig.php';
require_once __DIR__ . '/../include/helpers.php';

$society_id = $_SESSION['society_id'] ?? 0;
$admin_id = $_SESSION['user_id']
    ?? $_SESSION['admin_id']
    ?? $_SESSION['society_admin_id']
    ?? 0;

if ($admin_id <= 0) {
    die('Admin session not found');
}

/* =========================================================================
   Safe column detection (so this file never breaks if your tbl_user
   doesn't have a photo column, or has it under a different name).
   ========================================================================= */
function db_column_exists($conn, $table, $column) {
    $stmt = $conn->prepare(
        "SELECT COUNT(*) c FROM INFORMATION_SCHEMA.COLUMNS
         WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = ? AND COLUMN_NAME = ?"
    );
    $stmt->bind_param('ss', $table, $column);
    $stmt->execute();
    $row = $stmt->get_result()->fetch_assoc();
    $stmt->close();
    return ($row['c'] ?? 0) > 0;
}

$USER_PHOTO_COL = null;
foreach (['profile_image', 'profile_photo', 'photo', 'avatar', 'profile_pic', 'image'] as $cand) {
    if (db_column_exists($conn, 'tbl_user', $cand)) { $USER_PHOTO_COL = $cand; break; }
}
$photoSelect = $USER_PHOTO_COL ? ("u.`$USER_PHOTO_COL` AS photo") : "NULL AS photo";

$UPLOAD_DIR = __DIR__ . '/../uploads/chat_icons/';
$UPLOAD_WEB_PATH = '../uploads/chat_icons/'; // relative from /admin/chat.php

/* =========================================================================
   AJAX ENDPOINTS
   ========================================================================= */
if (isset($_GET['ajax'])) {
    header('Content-Type: application/json');
    $action = $_GET['ajax'];

    /* ---------- List groups for sidebar ---------- */
    if ($action === 'get_groups') {
   $stmt = $conn->prepare(
    "SELECT g.id, g.name, g.type, g.icon,

            (SELECT m.content
             FROM tbl_chat_message m
             WHERE m.group_id = g.id
             ORDER BY m.id DESC
             LIMIT 1) AS last_message,

            (SELECT m.created_at
             FROM tbl_chat_message m
             WHERE m.group_id = g.id
             ORDER BY m.id DESC
             LIMIT 1) AS last_time

     FROM tbl_chat_group g
     WHERE g.society_id = ?
       AND g.is_active = 1
     ORDER BY last_time DESC, g.created_at DESC"
);

    $stmt->bind_param('i', $society_id);
    $stmt->execute();
    $groups = $stmt->get_result()->fetch_all(MYSQLI_ASSOC);
    $stmt->close();

    echo json_encode(['success' => true, 'groups' => $groups]);
    exit;
}

    /* ---------- Load messages for a group ---------- */
    if ($action === 'get_messages') {
        $group_id = intval($_GET['group_id'] ?? 0);

        $chk = $conn->prepare("SELECT id FROM tbl_chat_member WHERE group_id = ? AND user_id = ?");
        $chk->bind_param('ii', $group_id, $admin_id);
        $chk->execute();
        if ($chk->get_result()->num_rows === 0) {
            echo json_encode(['success' => false, 'message' => 'Not a member of this group']);
            exit;
        }
        $chk->close();

        $stmt = $conn->prepare(
            "SELECT m.id, m.sender_id, m.content AS message, 0 AS is_read, m.created_at,
                    u.name AS sender_name, $photoSelect
             FROM tbl_chat_message m
             LEFT JOIN tbl_user u ON u.id = m.sender_id
             WHERE m.group_id = ?
             ORDER BY m.id ASC"
        );
        $stmt->bind_param('i', $group_id);
        $stmt->execute();
        $messages = $stmt->get_result()->fetch_all(MYSQLI_ASSOC);
        $stmt->close();

        foreach ($messages as &$m) {
            $m['is_mine'] = ((int)$m['sender_id'] === (int)$admin_id);
        }
        echo json_encode(['success' => true, 'messages' => $messages]);
        exit;
    }

    /* ---------- Send a message ---------- */
    if ($action === 'send_message' && $_SERVER['REQUEST_METHOD'] === 'POST') {
        $group_id = intval($_POST['group_id'] ?? 0);
        $text     = trim($_POST['message'] ?? '');

        if ($group_id <= 0 || $text === '') {
            echo json_encode(['success' => false, 'message' => 'Message cannot be empty']);
            exit;
        }

        $chk = $conn->prepare("SELECT id FROM tbl_chat_member WHERE group_id = ? AND user_id = ?");
        $chk->bind_param('ii', $group_id, $admin_id);
        $chk->execute();
        if ($chk->get_result()->num_rows === 0) {
            echo json_encode(['success' => false, 'message' => 'Not a member of this group']);
            exit;
        }
        $chk->close();

       $stmt = $conn->prepare(
    "INSERT INTO tbl_chat_message (group_id, sender_id, message_type, content, created_at)
     VALUES (?, ?, 'text', ?, NOW())"
);
$stmt->bind_param('iis', $group_id, $admin_id, $text);
        $stmt->execute();
        $stmt->close();

        echo json_encode(['success' => true]);
        exit;
    }

    /* ---------- Residents available to add to a group (filterable by type) ---------- */
    if ($action === 'get_available_residents') {
        $group_id = intval($_GET['group_id'] ?? 0);
        $search   = trim($_GET['q'] ?? '');
        $type     = trim($_GET['type'] ?? 'all'); // all | owner | tenant

        $sql = "SELECT r.id AS resident_id, r.user_id, r.resident_type,
                       u.name, u.phone, $photoSelect, f.flat_number, tw.name AS tower_name
                FROM tbl_resident r
                JOIN tbl_user u ON r.user_id = u.id
                JOIN tbl_flat f ON r.flat_id = f.id
                JOIN tbl_tower tw ON f.tower_id = tw.id
                WHERE r.society_id = ? AND r.status = 'approved'
                  AND r.user_id NOT IN (
                        SELECT cm.user_id FROM tbl_chat_member cm WHERE cm.group_id = ?
                  )";
        $params = [$society_id, $group_id];
        $types  = 'ii';

        if ($type === 'owner' || $type === 'tenant') {
            $sql .= " AND r.resident_type = ?";
            $params[] = $type;
            $types .= 's';
        }

        if ($search !== '') {
            $sql .= " AND (u.name LIKE ? OR u.phone LIKE ?)";
            $like = '%' . $search . '%';
            $params[] = $like;
            $params[] = $like;
            $types .= 'ss';
        }
        $sql .= " ORDER BY u.name ASC LIMIT 50";

        $stmt = $conn->prepare($sql);
        $stmt->bind_param($types, ...$params);
        $stmt->execute();
        $residents = $stmt->get_result()->fetch_all(MYSQLI_ASSOC);
        $stmt->close();

        echo json_encode(['success' => true, 'residents' => $residents]);
        exit;
    }

    /* ---------- Residents available for a brand-new group (no group_id yet) ---------- */
    if ($action === 'get_residents_for_new_group') {
        $search = trim($_GET['q'] ?? '');
        $type   = trim($_GET['type'] ?? 'all');

        $sql = "SELECT r.id AS resident_id, r.user_id, r.resident_type,
                       u.name, u.phone, $photoSelect, f.flat_number, tw.name AS tower_name
                FROM tbl_resident r
                JOIN tbl_user u ON r.user_id = u.id
                JOIN tbl_flat f ON r.flat_id = f.id
                JOIN tbl_tower tw ON f.tower_id = tw.id
                WHERE r.society_id = ? AND r.status = 'approved' AND r.user_id != ?";
        $params = [$society_id, $admin_id];
        $types  = 'ii';

        if ($type === 'owner' || $type === 'tenant') {
            $sql .= " AND r.resident_type = ?";
            $params[] = $type;
            $types .= 's';
        }
        if ($search !== '') {
            $sql .= " AND (u.name LIKE ? OR u.phone LIKE ?)";
            $like = '%' . $search . '%';
            $params[] = $like;
            $params[] = $like;
            $types .= 'ss';
        }
        $sql .= " ORDER BY u.name ASC LIMIT 50";

        $stmt = $conn->prepare($sql);
        $stmt->bind_param($types, ...$params);
        $stmt->execute();
        $residents = $stmt->get_result()->fetch_all(MYSQLI_ASSOC);
        $stmt->close();

        echo json_encode(['success' => true, 'residents' => $residents]);
        exit;
    }

    /* ---------- Add resident(s) to an existing group ---------- */
    if ($action === 'add_member' && $_SERVER['REQUEST_METHOD'] === 'POST') {
        $group_id = intval($_POST['group_id'] ?? 0);
        $user_ids = $_POST['user_ids'] ?? [];

        if ($group_id <= 0 || !is_array($user_ids) || count($user_ids) === 0) {
            echo json_encode(['success' => false, 'message' => 'No residents selected']);
            exit;
        }

        $added = 0;
        foreach ($user_ids as $uid) {
            $uid = intval($uid);
            if ($uid <= 0) continue;

            $chk = $conn->prepare("SELECT id FROM tbl_chat_member WHERE group_id = ? AND user_id = ?");
            $chk->bind_param('ii', $group_id, $uid);
            $chk->execute();
            if ($chk->get_result()->num_rows > 0) { $chk->close(); continue; }
            $chk->close();

            $stmt = $conn->prepare(
                "INSERT INTO tbl_chat_member (group_id, user_id, role, is_muted, joined_at)
                 VALUES (?, ?, 'member', 0, NOW())"
            );
            $stmt->bind_param('ii', $group_id, $uid);
            $stmt->execute();
            $stmt->close();
            $added++;
        }
        echo json_encode(['success' => true, 'added' => $added]);
        exit;
    }

    /* ---------- Remove a member (resident/tenant) from a group ---------- */
    if ($action === 'remove_member' && $_SERVER['REQUEST_METHOD'] === 'POST') {
        $group_id = intval($_POST['group_id'] ?? 0);
        $user_id  = intval($_POST['user_id'] ?? 0);

        if ($group_id <= 0 || $user_id <= 0) {
            echo json_encode(['success' => false, 'message' => 'Invalid request']);
            exit;
        }

        // Requester must belong to the group
        $chk = $conn->prepare("SELECT role FROM tbl_chat_member WHERE group_id = ? AND user_id = ?");
        $chk->bind_param('ii', $group_id, $admin_id);
        $chk->execute();
        $me = $chk->get_result()->fetch_assoc();
        $chk->close();

        if (!$me) {
            echo json_encode(['success' => false, 'message' => 'Not a member of this group']);
            exit;
        }

        // Only group admins can remove someone else; anyone can remove themselves (leave group)
        if ($me['role'] !== 'admin' && $user_id !== $admin_id) {
            echo json_encode(['success' => false, 'message' => 'Only group admins can remove other members']);
            exit;
        }

        // Prevent removing the last remaining admin (would orphan the group)
        $tgt = $conn->prepare("SELECT role FROM tbl_chat_member WHERE group_id = ? AND user_id = ?");
        $tgt->bind_param('ii', $group_id, $user_id);
        $tgt->execute();
        $target = $tgt->get_result()->fetch_assoc();
        $tgt->close();

        if ($target && $target['role'] === 'admin') {
            $cnt = $conn->prepare("SELECT COUNT(*) c FROM tbl_chat_member WHERE group_id = ? AND role = 'admin'");
            $cnt->bind_param('i', $group_id);
            $cnt->execute();
            $adminCount = (int) ($cnt->get_result()->fetch_assoc()['c'] ?? 0);
            $cnt->close();

            if ($adminCount <= 1) {
                echo json_encode(['success' => false, 'message' => 'Cannot remove the last admin of the group']);
                exit;
            }
        }

        $stmt = $conn->prepare("DELETE FROM tbl_chat_member WHERE group_id = ? AND user_id = ?");
        $stmt->bind_param('ii', $group_id, $user_id);
        $stmt->execute();
        $stmt->close();

        echo json_encode(['success' => true]);
        exit;
    }

    /* ---------- Delete (deactivate) a group entirely ---------- */
    if ($action === 'delete_group' && $_SERVER['REQUEST_METHOD'] === 'POST') {
        $group_id = intval($_POST['group_id'] ?? 0);

        if ($group_id <= 0) {
            echo json_encode(['success' => false, 'message' => 'Invalid group']);
            exit;
        }

        $chk = $conn->prepare("SELECT role FROM tbl_chat_member WHERE group_id = ? AND user_id = ?");
        $chk->bind_param('ii', $group_id, $admin_id);
        $chk->execute();
        $me = $chk->get_result()->fetch_assoc();
        $chk->close();

        if (!$me || $me['role'] !== 'admin') {
            echo json_encode(['success' => false, 'message' => 'Only group admins can delete this group']);
            exit;
        }

        $stmt = $conn->prepare("UPDATE tbl_chat_group SET is_active = 0 WHERE id = ? AND society_id = ?");
        $stmt->bind_param('ii', $group_id, $society_id);
        $stmt->execute();
        $stmt->close();

        echo json_encode(['success' => true]);
        exit;
    }

    /* ---------- Create a brand-new group (with optional photo) ---------- */
    if ($action === 'create_group' && $_SERVER['REQUEST_METHOD'] === 'POST') {
        $name     = trim($_POST['name'] ?? '');
        $user_ids = $_POST['user_ids'] ?? [];

        if ($name === '') {
            echo json_encode(['success' => false, 'message' => 'Group name is required']);
            exit;
        }

        $stmt = $conn->prepare(
            "INSERT INTO tbl_chat_group (society_id, name, type, tower_id, icon, created_by, is_active, created_at)
             VALUES (?, ?, 'custom', NULL, NULL, ?, 1, NOW())"
        );
        $stmt->bind_param('isi', $society_id, $name, $admin_id);
        $stmt->execute();
        $group_id = $stmt->insert_id;
        $stmt->close();

        // creator joins as admin
        $stmt = $conn->prepare(
            "INSERT INTO tbl_chat_member (group_id, user_id, role, is_muted, joined_at) VALUES (?, ?, 'admin', 0, NOW())"
        );
        $stmt->bind_param('ii', $group_id, $admin_id);
        $stmt->execute();
        $stmt->close();

        // add selected members
        if (is_array($user_ids)) {
            foreach ($user_ids as $uid) {
                $uid = intval($uid);
                if ($uid <= 0 || $uid === $admin_id) continue;
                $stmt = $conn->prepare(
                    "INSERT INTO tbl_chat_member (group_id, user_id, role, is_muted, joined_at) VALUES (?, ?, 'member', 0, NOW())"
                );
                $stmt->bind_param('ii', $group_id, $uid);
                $stmt->execute();
                $stmt->close();
            }
        }

        // optional group photo
        if (!empty($_FILES['icon']['tmp_name']) && $_FILES['icon']['error'] === UPLOAD_ERR_OK) {
            $iconPath = save_group_icon($_FILES['icon'], $group_id, $UPLOAD_DIR, $UPLOAD_WEB_PATH);
            if ($iconPath) {
                $stmt = $conn->prepare("UPDATE tbl_chat_group SET icon = ? WHERE id = ?");
                $stmt->bind_param('si', $iconPath, $group_id);
                $stmt->execute();
                $stmt->close();
            }
        }

        echo json_encode(['success' => true, 'group_id' => $group_id]);
        exit;
    }

    /* ---------- Update an existing group's photo ---------- */
    if ($action === 'update_group_icon' && $_SERVER['REQUEST_METHOD'] === 'POST') {
        $group_id = intval($_POST['group_id'] ?? 0);

        $chk = $conn->prepare("SELECT id FROM tbl_chat_member WHERE group_id = ? AND user_id = ?");
        $chk->bind_param('ii', $group_id, $admin_id);
        $chk->execute();
        if ($chk->get_result()->num_rows === 0) {
            echo json_encode(['success' => false, 'message' => 'Not a member of this group']);
            exit;
        }
        $chk->close();

        if (empty($_FILES['icon']['tmp_name']) || $_FILES['icon']['error'] !== UPLOAD_ERR_OK) {
            echo json_encode(['success' => false, 'message' => 'No valid image uploaded']);
            exit;
        }

        $iconPath = save_group_icon($_FILES['icon'], $group_id, $UPLOAD_DIR, $UPLOAD_WEB_PATH);
        if (!$iconPath) {
            echo json_encode(['success' => false, 'message' => 'Only jpg/png/gif/webp under 2MB allowed']);
            exit;
        }

        $stmt = $conn->prepare("UPDATE tbl_chat_group SET icon = ? WHERE id = ?");
        $stmt->bind_param('si', $iconPath, $group_id);
        $stmt->execute();
        $stmt->close();

        echo json_encode(['success' => true, 'icon' => $iconPath]);
        exit;
    }

    /* ---------- Current members of a group ---------- */
    if ($action === 'get_members') {
        $group_id = intval($_GET['group_id'] ?? 0);
        $stmt = $conn->prepare(
            "SELECT cm.id, cm.user_id, cm.role, u.name, u.phone, r.resident_type, $photoSelect
             FROM tbl_chat_member cm
             JOIN tbl_user u ON u.id = cm.user_id
             LEFT JOIN tbl_resident r ON r.user_id = cm.user_id AND r.society_id = ?
             WHERE cm.group_id = ?
             ORDER BY cm.role = 'admin' DESC, u.name ASC"
        );
        $stmt->bind_param('ii', $society_id, $group_id);
        $stmt->execute();
        $members = $stmt->get_result()->fetch_all(MYSQLI_ASSOC);
        $stmt->close();
        echo json_encode(['success' => true, 'members' => $members]);
        exit;
    }

    /* ---------- Delete a resident/tenant from this group only ---------- */
    if ($action === 'delete_resident' && $_SERVER['REQUEST_METHOD'] === 'POST') {
        $group_id = intval($_POST['group_id'] ?? 0);
        $user_id  = intval($_POST['user_id'] ?? 0);

        if ($group_id <= 0 || $user_id <= 0) {
            echo json_encode(['success' => false, 'message' => 'Invalid request']);
            exit;
        }

        // Requester must belong to the group
        $chk = $conn->prepare("SELECT role FROM tbl_chat_member WHERE group_id = ? AND user_id = ?");
        $chk->bind_param('ii', $group_id, $admin_id);
        $chk->execute();
        $me = $chk->get_result()->fetch_assoc();
        $chk->close();

        if (!$me) {
            echo json_encode(['success' => false, 'message' => 'Not a member of this group']);
            exit;
        }
        if ($me['role'] !== 'admin' && $user_id !== $admin_id) {
            echo json_encode(['success' => false, 'message' => 'Only group admins can remove other members']);
            exit;
        }

        $stmt = $conn->prepare("DELETE FROM tbl_chat_member WHERE group_id = ? AND user_id = ?");
        $stmt->bind_param('ii', $group_id, $user_id);
        $stmt->execute();
        $stmt->close();

        echo json_encode(['success' => true]);
        exit;
    }

    echo json_encode(['success' => false, 'message' => 'Unknown action']);
    exit;
}

/* Helper: validate + save an uploaded group icon, returns web-relative path or null */
function save_group_icon($file, $group_id, $uploadDir, $webPath) {
    $allowed = ['jpg' => 'image/jpeg', 'jpeg' => 'image/jpeg', 'png' => 'image/png', 'gif' => 'image/gif', 'webp' => 'image/webp'];
    $ext = strtolower(pathinfo($file['name'], PATHINFO_EXTENSION));
    if (!array_key_exists($ext, $allowed)) return null;
    if ($file['size'] > 2 * 1024 * 1024) return null; // 2MB limit

    if (!is_dir($uploadDir)) {
        mkdir($uploadDir, 0755, true);
    }
    $filename = 'group_' . $group_id . '_' . time() . '.' . $ext;
    if (!move_uploaded_file($file['tmp_name'], $uploadDir . $filename)) return null;

    return $webPath . $filename;
}

require_once 'includes/header.php';
require_once 'includes/sidebar.php';
?>

<div class="flex items-center justify-between mb-6">
    <div>
        <h1 class="text-xl font-bold text-slate-800">Group Chat</h1>
        <p class="text-sm text-slate-500 mt-0.5">Chat with residents inside your society groups</p>
    </div>
</div>

<?php if (isset($_SESSION['flash_success'])): ?>
    <div class="mb-4 flex items-center gap-3 p-3.5 rounded-xl bg-emerald-50 text-emerald-800 text-sm font-medium border border-emerald-100">
        <i class="fa-solid fa-circle-check text-emerald-500"></i>
        <?php echo htmlspecialchars($_SESSION['flash_success']); unset($_SESSION['flash_success']); ?>
    </div>
<?php endif; ?>

<div class="bg-white rounded-2xl shadow-lg border border-slate-100 overflow-hidden flex" style="height: calc(100vh - 180px);">

    <!-- ===================== GROUP LIST ===================== -->
    <div class="w-[300px] flex-shrink-0 border-r border-slate-100 flex flex-col bg-slate-50/40">
        <div class="px-4 py-3.5 border-b border-slate-100 flex items-center gap-2">
            <div class="relative flex-1">
                <i class="fa-solid fa-magnifying-glass absolute left-3 top-1/2 -translate-y-1/2 text-slate-300 text-xs"></i>
                <input type="text" id="groupSearch" placeholder="Search groups..."
                       class="w-full pl-9 pr-9 py-2 rounded-xl border border-slate-200 text-sm shadow-sm hover:shadow-md focus:shadow-lg focus:border-brand-400 focus:ring-2 focus:ring-brand-100 outline-none transition-all">
                <button type="button" id="groupSearchMicBtn" title="Search by voice" onclick="toggleMicSearch('groupSearch','groupSearchMicBtn')"
                        class="absolute right-2.5 top-1/2 -translate-y-1/2 w-6 h-6 rounded-full flex items-center justify-center text-slate-300 hover:text-brand-500 hover:bg-brand-50 transition-colors">
                    <i class="fa-solid fa-microphone text-xs"></i>
                </button>
            </div>
            <button onclick="openCreateGroupModal()" title="New group"
                    class="w-9 h-9 rounded-xl bg-brand-500 hover:bg-brand-600 text-white flex items-center justify-center flex-shrink-0 transition-colors">
                <i class="fa-solid fa-plus text-sm"></i>
            </button>
        </div>
        <div id="groupList" class="flex-1 overflow-y-auto">
            <div class="text-center text-slate-400 text-sm py-10">Loading groups...</div>
        </div>
    </div>

    <!-- ===================== CHAT AREA ===================== -->
    <div class="flex-1 flex flex-col">

        <div id="noChatSelected" class="flex-1 flex items-center justify-center">
            <div class="text-center">
                <div class="w-14 h-14 rounded-2xl bg-brand-50 flex items-center justify-center mx-auto mb-3">
                    <i class="fa-solid fa-comments text-brand-400 text-xl"></i>
                </div>
                <p class="text-sm text-slate-400">Select a group to start chatting</p>
            </div>
        </div>

        <div id="chatArea" class="hidden flex-1 flex-col overflow-hidden" style="display:none;">
            <!-- Chat header -->
            <div class="flex items-center justify-between px-5 py-3.5 border-b border-slate-100">
                <div class="flex items-center gap-3 min-w-0">
                    <div id="chatAvatarWrap" onclick="triggerGroupIconUpload()" title="Change group photo"
                         class="w-10 h-10 rounded-full bg-brand-500 text-white flex items-center justify-center font-bold text-sm flex-shrink-0 cursor-pointer overflow-hidden relative group">
                        <span id="chatAvatarInitials">?</span>
                        <img id="chatAvatarImg" class="hidden absolute inset-0 w-full h-full object-cover" src="" alt="">
                        <div class="absolute inset-0 bg-black/30 opacity-0 group-hover:opacity-100 flex items-center justify-center transition-opacity">
                            <i class="fa-solid fa-camera text-white text-xs"></i>
                        </div>
                    </div>
                    <input type="file" id="groupIconInput" accept="image/*" class="hidden" onchange="uploadGroupIcon(this.files[0])">
                    <div class="min-w-0">
                        <div id="chatName" class="font-semibold text-sm text-slate-800 truncate">Group</div>
                        <div id="chatMembersCount" class="text-[11px] text-slate-400">0 members</div>
                    </div>
                </div>
                <div class="flex items-center gap-1.5 relative">
                    <button onclick="openMembersModal()" title="View members"
                            class="w-9 h-9 rounded-lg flex items-center justify-center text-slate-500 hover:bg-slate-100 transition-colors">
                        <i class="fa-solid fa-users text-sm"></i>
                    </button>
                    <button onclick="toggleAddMenu()" title="Add participant"
                            class="w-9 h-9 rounded-lg flex items-center justify-center text-brand-600 bg-brand-50 hover:bg-brand-100 transition-colors">
                        <i class="fa-solid fa-user-plus text-sm"></i>
                    </button>
                    <button onclick="toggleGroupOptionsMenu()" title="Group options"
                            class="w-9 h-9 rounded-lg flex items-center justify-center text-slate-500 hover:bg-slate-100 transition-colors">
                        <i class="fa-solid fa-ellipsis-vertical text-sm"></i>
                    </button>
                    <!-- Add menu dropdown -->
                    <div id="addMenu" class="hidden absolute right-0 top-11 bg-white border border-slate-100 shadow-xl rounded-xl overflow-hidden z-20 w-48">
                        <button onclick="openAddMemberModal('owner')" class="w-full text-left px-4 py-2.5 text-sm text-slate-700 hover:bg-slate-50 flex items-center gap-2">
                            <i class="fa-solid fa-house-user text-brand-500 text-xs"></i> Add Resident
                        </button>
                        <button onclick="openAddMemberModal('tenant')" class="w-full text-left px-4 py-2.5 text-sm text-slate-700 hover:bg-slate-50 flex items-center gap-2">
                            <i class="fa-solid fa-key text-cyan-500 text-xs"></i> Add Tenant
                        </button>
                        <button onclick="openAddMemberModal('all')" class="w-full text-left px-4 py-2.5 text-sm text-slate-700 hover:bg-slate-50 flex items-center gap-2 border-t border-slate-100">
                            <i class="fa-solid fa-magnifying-glass text-slate-400 text-xs"></i> Search All
                        </button>
                        <button onclick="openMembersModal('owner')" class="w-full text-left px-4 py-2.5 text-sm text-red-600 hover:bg-red-50 flex items-center gap-2 border-t border-slate-100">
                            <i class="fa-solid fa-house-user text-red-400 text-xs"></i> Remove Resident
                        </button>
                        <button onclick="openMembersModal('tenant')" class="w-full text-left px-4 py-2.5 text-sm text-red-600 hover:bg-red-50 flex items-center gap-2">
                            <i class="fa-solid fa-key text-red-400 text-xs"></i> Remove Tenant
                        </button>
                    </div>
                    <!-- Group options dropdown (delete group) -->
                    <div id="groupOptionsMenu" class="hidden absolute right-0 top-11 bg-white border border-slate-100 shadow-xl rounded-xl overflow-hidden z-20 w-48">
                        <button onclick="deleteGroup()" class="w-full text-left px-4 py-2.5 text-sm text-red-600 hover:bg-red-50 flex items-center gap-2">
                            <i class="fa-solid fa-trash text-xs"></i> Delete Group
                        </button>
                    </div>
                </div>
            </div>

            <!-- Messages -->
            <div id="messages" class="flex-1 overflow-y-auto px-6 py-5 space-y-3 bg-slate-50/30"></div>

            <!-- Input -->
            <div class="flex items-center gap-2 px-4 py-3 border-t border-slate-100">
                <textarea id="messageInput" rows="1" placeholder="Type a message..."
                    class="flex-1 resize-none border border-slate-200 rounded-2xl px-4 py-2.5 text-sm focus:border-brand-400 focus:ring-2 focus:ring-brand-100 outline-none transition-all"></textarea>
                <button onclick="sendMessage()"
                        class="w-10 h-10 rounded-full bg-brand-500 hover:bg-brand-600 text-white flex items-center justify-center flex-shrink-0 transition-colors">
                    <i class="fa-solid fa-paper-plane text-sm"></i>
                </button>
            </div>
        </div>
    </div>
</div>

<!-- ===================== CREATE GROUP MODAL ===================== -->
<div id="createGroupModal" class="fixed inset-0 z-50 flex items-center justify-center hidden">
    <div class="absolute inset-0 bg-black/40 backdrop-blur-sm" onclick="closeModal('createGroupModal')"></div>
    <div class="relative bg-white rounded-2xl shadow-2xl w-full max-w-md mx-4 z-10 overflow-hidden max-h-[85vh] flex flex-col">
        <div class="flex items-center justify-between px-6 py-4 border-b border-slate-100">
            <h2 class="text-base font-bold text-slate-800">Create New Group</h2>
            <button onclick="closeModal('createGroupModal')" class="w-8 h-8 rounded-lg flex items-center justify-center text-slate-400 hover:bg-slate-100 hover:text-slate-600 transition-colors">
                <i class="fa-solid fa-xmark"></i>
            </button>
        </div>

        <div class="px-6 py-4 border-b border-slate-100 flex items-center gap-4">
            <div onclick="document.getElementById('newGroupIconInput').click()"
                 class="w-16 h-16 rounded-full bg-brand-50 flex items-center justify-center flex-shrink-0 cursor-pointer relative overflow-hidden group border-2 border-dashed border-brand-200">
                <img id="newGroupIconPreview" class="hidden absolute inset-0 w-full h-full object-cover" src="" alt="">
                <i id="newGroupIconPlaceholder" class="fa-solid fa-camera text-brand-300 text-lg"></i>
            </div>
            <input type="file" id="newGroupIconInput" accept="image/*" class="hidden" onchange="previewNewGroupIcon(this.files[0])">
            <div class="flex-1">
                <label class="block text-xs font-semibold text-slate-600 uppercase tracking-wide mb-1.5">Group Name</label>
                <input type="text" id="newGroupName" placeholder="e.g. Tower A Residents"
                       class="w-full border border-slate-200 rounded-xl px-3.5 py-2 text-sm focus:border-brand-400 focus:ring-2 focus:ring-brand-100 outline-none transition-all">
            </div>
        </div>

        <div class="px-6 pt-3 flex gap-2">
            <button onclick="setNewGroupFilter('all', this)" class="cg-filter-btn active-filter px-3 py-1.5 rounded-full text-xs font-semibold border transition-colors" data-type="all">All</button>
            <button onclick="setNewGroupFilter('owner', this)" class="cg-filter-btn px-3 py-1.5 rounded-full text-xs font-semibold border transition-colors" data-type="owner">Residents</button>
            <button onclick="setNewGroupFilter('tenant', this)" class="cg-filter-btn px-3 py-1.5 rounded-full text-xs font-semibold border transition-colors" data-type="tenant">Tenants</button>
        </div>

        <div class="px-6 py-3">
            <div class="relative">
                <i class="fa-solid fa-magnifying-glass absolute left-3 top-1/2 -translate-y-1/2 text-slate-300 text-xs"></i>
                <input type="text" id="newGroupResidentSearch" placeholder="Search by name or phone..."
                       class="w-full pl-9 pr-9 py-2 rounded-xl border border-slate-200 text-sm shadow-sm hover:shadow-md focus:shadow-lg focus:border-brand-400 focus:ring-2 focus:ring-brand-100 outline-none transition-all">
                <button type="button" id="newGroupResidentSearchMicBtn" title="Search by voice" onclick="toggleMicSearch('newGroupResidentSearch','newGroupResidentSearchMicBtn')"
                        class="absolute right-2.5 top-1/2 -translate-y-1/2 w-6 h-6 rounded-full flex items-center justify-center text-slate-300 hover:text-brand-500 hover:bg-brand-50 transition-colors">
                    <i class="fa-solid fa-microphone text-xs"></i>
                </button>
            </div>
        </div>

        <div id="newGroupResidentList" class="flex-1 overflow-y-auto px-2 pb-2">
            <div class="text-center text-slate-400 text-sm py-8">Loading residents...</div>
        </div>

        <div class="flex items-center justify-between gap-2 px-6 py-4 border-t border-slate-100 bg-slate-50/50">
            <span id="newGroupSelectedCount" class="text-xs text-slate-400">0 selected</span>
            <div class="flex gap-2">
                <button type="button" onclick="closeModal('createGroupModal')" class="px-4 py-2 rounded-xl text-sm font-medium text-slate-600 hover:bg-slate-100 transition-colors">Cancel</button>
                <button id="createGroupBtn" type="button" onclick="submitCreateGroup()" class="px-5 py-2 rounded-xl bg-brand-500 text-white text-sm font-semibold hover:bg-brand-600 transition-colors shadow-sm">
                  <i class="fa-solid fa-check mr-1.5"></i>
<span id="createGroupBtnText">Create Group</span>
                </button>
            </div>
        </div>
    </div>
</div>

<!-- ===================== ADD MEMBER MODAL ===================== -->
<div id="addMemberModal" class="fixed inset-0 z-50 flex items-center justify-center hidden">
    <div class="absolute inset-0 bg-black/40 backdrop-blur-sm" onclick="closeModal('addMemberModal')"></div>
    <div class="relative bg-white rounded-2xl shadow-2xl w-full max-w-md mx-4 z-10 overflow-hidden max-h-[80vh] flex flex-col">
        <div class="flex items-center justify-between px-6 py-4 border-b border-slate-100">
            <h2 id="addMemberModalTitle" class="text-base font-bold text-slate-800">Add Resident to Group</h2>
            <button onclick="closeModal('addMemberModal')" class="w-8 h-8 rounded-lg flex items-center justify-center text-slate-400 hover:bg-slate-100 hover:text-slate-600 transition-colors">
                <i class="fa-solid fa-xmark"></i>
            </button>
        </div>

        <div class="px-6 pt-3 flex gap-2">
            <button onclick="setAddMemberFilter('all', this)" class="am-filter-btn px-3 py-1.5 rounded-full text-xs font-semibold border transition-colors" data-type="all">All</button>
            <button onclick="setAddMemberFilter('owner', this)" class="am-filter-btn px-3 py-1.5 rounded-full text-xs font-semibold border transition-colors" data-type="owner">Residents</button>
            <button onclick="setAddMemberFilter('tenant', this)" class="am-filter-btn px-3 py-1.5 rounded-full text-xs font-semibold border transition-colors" data-type="tenant">Tenants</button>
        </div>

        <div class="px-6 py-3">
            <div class="relative">
                <i class="fa-solid fa-magnifying-glass absolute left-3 top-1/2 -translate-y-1/2 text-slate-300 text-xs"></i>
                <input type="text" id="residentSearch" placeholder="Search by name or phone..."
                       class="w-full pl-9 pr-9 py-2 rounded-xl border border-slate-200 text-sm shadow-sm hover:shadow-md focus:shadow-lg focus:border-brand-400 focus:ring-2 focus:ring-brand-100 outline-none transition-all">
                <button type="button" id="residentSearchMicBtn" title="Search by voice" onclick="toggleMicSearch('residentSearch','residentSearchMicBtn')"
                        class="absolute right-2.5 top-1/2 -translate-y-1/2 w-6 h-6 rounded-full flex items-center justify-center text-slate-300 hover:text-brand-500 hover:bg-brand-50 transition-colors">
                    <i class="fa-solid fa-microphone text-xs"></i>
                </button>
            </div>
        </div>
        <div id="residentList" class="flex-1 overflow-y-auto px-2 py-2">
            <div class="text-center text-slate-400 text-sm py-8">Loading residents...</div>
        </div>
        <div class="flex items-center justify-end gap-2 px-6 py-4 border-t border-slate-100 bg-slate-50/50">
            <button type="button" onclick="closeModal('addMemberModal')" class="px-4 py-2 rounded-xl text-sm font-medium text-slate-600 hover:bg-slate-100 transition-colors">Cancel</button>
            <button type="button" onclick="addSelectedMembers()" class="px-5 py-2 rounded-xl bg-brand-500 text-white text-sm font-semibold hover:bg-brand-600 transition-colors shadow-sm">
                <i class="fa-solid fa-check mr-1.5"></i> Add Selected
            </button>
        </div>
    </div>
</div>

<!-- ===================== MEMBERS MODAL ===================== -->
<div id="membersModal" class="fixed inset-0 z-50 flex items-center justify-center hidden">
    <div class="absolute inset-0 bg-black/40 backdrop-blur-sm" onclick="closeModal('membersModal')"></div>
    <div class="relative bg-white rounded-2xl shadow-2xl w-full max-w-md mx-4 z-10 overflow-hidden max-h-[80vh] flex flex-col">
        <div class="flex items-center justify-between px-6 py-4 border-b border-slate-100">
            <h2 class="text-base font-bold text-slate-800">Group Members</h2>
            <button onclick="closeModal('membersModal')" class="w-8 h-8 rounded-lg flex items-center justify-center text-slate-400 hover:bg-slate-100 hover:text-slate-600 transition-colors">
                <i class="fa-solid fa-xmark"></i>
            </button>
        </div>
        <div class="px-6 pt-3 flex gap-2">
            <button onclick="setMembersFilter('all', this)" class="mm-filter-btn active-filter px-3 py-1.5 rounded-full text-xs font-semibold border transition-colors" data-type="all">All</button>
            <button onclick="setMembersFilter('owner', this)" class="mm-filter-btn px-3 py-1.5 rounded-full text-xs font-semibold border transition-colors" data-type="owner">Residents</button>
            <button onclick="setMembersFilter('tenant', this)" class="mm-filter-btn px-3 py-1.5 rounded-full text-xs font-semibold border transition-colors" data-type="tenant">Tenants</button>
        </div>
        <div id="membersModalList" class="flex-1 overflow-y-auto px-2 py-2"></div>
    </div>
</div>

<style>
    .cg-filter-btn, .am-filter-btn, .mm-filter-btn { border-color: #e2e8f0; color: #64748b; background: #fff; }
    .cg-filter-btn.active-filter, .am-filter-btn.active-filter, .mm-filter-btn.active-filter { background: #6366f1; border-color: #6366f1; color: #fff; }
</style>

<script>
const CURRENT_USER_ID = <?php echo (int) $admin_id; ?>;
let currentGroupId = null;
let currentGroupName = '';
let pollTimer = null;
let allGroups = [];
let selectedResidents = new Set();       // for "add member" modal
let newGroupSelectedResidents = new Set(); // for "create group" modal
let addMemberFilterType = 'all';
let newGroupFilterType = 'all';
let newGroupIconFile = null;
let currentUserIsGroupAdmin = false; // recalculated whenever members are loaded
let currentMembersFilterType = 'all';
let lastMembersData = [];

/* ---------------- Voice search (mic button) ---------------- */
const micRecognitions = {};
function toggleMicSearch(inputId, btnId){
    const SpeechRecognition = window.SpeechRecognition || window.webkitSpeechRecognition;
    if(!SpeechRecognition){
        alert('Voice search is not supported in this browser. Try Chrome.');
        return;
    }
    const btn = document.getElementById(btnId);
    const input = document.getElementById(inputId);

    if(micRecognitions[inputId] && micRecognitions[inputId].active){
        micRecognitions[inputId].recognition.stop();
        return;
    }

    const recognition = new SpeechRecognition();
    recognition.lang = 'en-IN';
    recognition.interimResults = false;
    recognition.maxAlternatives = 1;

    micRecognitions[inputId] = { recognition, active: true };
    btn.classList.remove('text-slate-300');
    btn.classList.add('text-red-500', 'bg-red-50', 'animate-pulse');

    recognition.onresult = function(event){
        const transcript = event.results[0][0].transcript;
        input.value = transcript;
        input.dispatchEvent(new Event('input', { bubbles: true }));
    };
    recognition.onerror = function(){
        stopMicUi(inputId, btn);
    };
    recognition.onend = function(){
        stopMicUi(inputId, btn);
    };

    recognition.start();
}

function stopMicUi(inputId, btn){
    if(micRecognitions[inputId]) micRecognitions[inputId].active = false;
    btn.classList.remove('text-red-500', 'bg-red-50', 'animate-pulse');
    btn.classList.add('text-slate-300');
}

function escapeHtml(str){
    const div = document.createElement('div');
    div.innerText = str ?? '';
    return div.innerHTML;
}
function initials(name){
    if(!name) return '?';
    const parts = name.trim().split(' ');
    return (parts[0][0] + (parts[1] ? parts[1][0] : '')).toUpperCase();
}
function formatTime(dt){
    const d = new Date(dt.replace(' ', 'T'));
    let h = d.getHours(), m = d.getMinutes();
    const ampm = h >= 12 ? 'PM' : 'AM';
    h = h % 12 || 12;
    return h + ':' + String(m).padStart(2,'0') + ' ' + ampm;
}
/* Returns HTML for a small circular avatar - uses real photo if provided, else colored initials */
function avatarHtml(name, photoUrl, sizeClass){
    sizeClass = sizeClass || 'w-10 h-10 text-sm';
    if(photoUrl){
        return `<div class="${sizeClass} rounded-full overflow-hidden flex-shrink-0 bg-slate-100">
                    <img src="${escapeHtml(photoUrl)}" class="w-full h-full object-cover" alt="">
                </div>`;
    }
    return `<div class="${sizeClass} rounded-full bg-brand-500 text-white flex items-center justify-center font-bold flex-shrink-0">${initials(name)}</div>`;
}

/* ---------------- Groups ---------------- */
async function loadGroups(){
    const res = await fetch('chat.php?ajax=get_groups');
    const data = await res.json();
    if(!data.success) return;
    allGroups = data.groups;
    renderGroups(allGroups);
}

function renderGroups(groups){
    const list = document.getElementById('groupList');
    if(groups.length === 0){
        list.innerHTML = '<div class="text-center text-slate-400 text-sm py-10">No chat groups yet. Tap + to create one.</div>';
        return;
    }
    list.innerHTML = groups.map(g => `
        <div onclick="openGroup(${g.id}, '${escapeHtml(g.name).replace(/'/g, "\\'")}', ${g.icon ? `'${escapeHtml(g.icon)}'` : 'null'})"
             class="flex items-center gap-3 px-4 py-3 cursor-pointer border-b border-slate-100 transition-colors ${g.id == currentGroupId ? 'bg-brand-50' : 'hover:bg-slate-100/60'}">
            ${avatarHtml(g.name, g.icon, 'w-11 h-11 text-sm')}
            <div class="min-w-0 flex-1">
                <div class="flex items-center justify-between">
                    <span class="font-semibold text-sm text-slate-800 truncate">${escapeHtml(g.name)}</span>
                    <span class="text-[10px] text-slate-400 flex-shrink-0 ml-2">${g.last_time ? formatTime(g.last_time) : ''}</span>
                </div>
                <div class="text-xs text-slate-400 truncate">${g.last_message ? escapeHtml(g.last_message) : 'No messages yet'}</div>
            </div>
        </div>
    `).join('');
}

document.getElementById('groupSearch').addEventListener('input', function(){
    const q = this.value.toLowerCase();
    renderGroups(allGroups.filter(g => g.name.toLowerCase().includes(q)));
});

function openGroup(groupId, groupName, iconUrl){
    currentGroupId = groupId;
    currentGroupName = groupName;
    document.getElementById('noChatSelected').style.display = 'none';
    const chatArea = document.getElementById('chatArea');
    chatArea.style.display = 'flex';
    chatArea.classList.remove('hidden');
    document.getElementById('addMenu').classList.add('hidden');
    document.getElementById('groupOptionsMenu').classList.add('hidden');

    document.getElementById('chatName').innerText = groupName;
    setChatAvatar(groupName, iconUrl);
    renderGroups(allGroups);

    loadMembersCount();
    loadMessages();

    if(pollTimer) clearInterval(pollTimer);
    pollTimer = setInterval(loadMessages, 3000);
}

function setChatAvatar(name, iconUrl){
    const img = document.getElementById('chatAvatarImg');
    const initialsEl = document.getElementById('chatAvatarInitials');
    if(iconUrl){
        img.src = iconUrl;
        img.classList.remove('hidden');
        initialsEl.classList.add('hidden');
    } else {
        img.classList.add('hidden');
        initialsEl.classList.remove('hidden');
        initialsEl.innerText = initials(name);
    }
}

function triggerGroupIconUpload(){
    if(!currentGroupId){ return; }
    document.getElementById('groupIconInput').click();
}

async function uploadGroupIcon(file){
    if(!file || !currentGroupId) return;
    const fd = new FormData();
    fd.append('group_id', currentGroupId);
    fd.append('icon', file);

    const res = await fetch('chat.php?ajax=update_group_icon', { method: 'POST', body: fd });
    const data = await res.json();
    if(data.success){
        setChatAvatar(currentGroupName, data.icon);
        loadGroups();
    } else {
        alert(data.message || 'Failed to update group photo');
    }
}

async function loadMembersCount(){
    const res = await fetch(`chat.php?ajax=get_members&group_id=${currentGroupId}`);
    const data = await res.json();
    if(data.success){
        document.getElementById('chatMembersCount').innerText = data.members.length + ' members';
        const me = data.members.find(m => m.user_id == CURRENT_USER_ID);
        currentUserIsGroupAdmin = !!(me && me.role === 'admin');
    }
}

/* ---------------- Messages ---------------- */
async function loadMessages(){
    if(!currentGroupId) return;
    const res = await fetch(`chat.php?ajax=get_messages&group_id=${currentGroupId}`);
    const data = await res.json();
    if(!data.success) return;

    const box = document.getElementById('messages');
    const wasAtBottom = box.scrollTop + box.clientHeight >= box.scrollHeight - 40;

    box.innerHTML = data.messages.map(m => `
        <div class="flex ${m.is_mine ? 'justify-end' : 'justify-start'}">
            <div class="max-w-[65%] rounded-2xl px-4 py-2.5 text-sm shadow-sm ${m.is_mine ? 'bg-brand-500 text-white rounded-tr-sm' : 'bg-white text-slate-700 border border-slate-100 rounded-tl-sm'}">
                ${!m.is_mine ? `<div class="text-[11px] font-bold text-brand-600 mb-0.5">${escapeHtml(m.sender_name || 'User')}</div>` : ''}
                <div class="whitespace-pre-wrap">${escapeHtml(m.message)}</div>
                <div class="flex items-center justify-end gap-1 text-[10px] mt-1 ${m.is_mine ? 'text-white/70' : 'text-slate-400'}">
                    <span>${formatTime(m.created_at)}</span>
                    ${m.is_mine ? `<i class="fa-solid ${m.is_read == 1 ? 'fa-check-double' : 'fa-check'}"></i>` : ''}
                </div>
            </div>
        </div>
    `).join('') || '<div class="text-center text-slate-400 text-sm py-10">No messages yet. Say hello 👋</div>';

    if(wasAtBottom) box.scrollTop = box.scrollHeight;
}

async function sendMessage(){
    const input = document.getElementById('messageInput');
    const text = input.value.trim();
    if(!text || !currentGroupId) return;
    input.value = '';

    const fd = new FormData();
    fd.append('group_id', currentGroupId);
    fd.append('message', text);

    const res = await fetch('chat.php?ajax=send_message', { method: 'POST', body: fd });
    const data = await res.json();
    if(data.success){
        loadMessages();
        loadGroups();
    } else {
        alert(data.message || 'Failed to send message');
    }
}

document.getElementById('messageInput').addEventListener('keydown', function(e){
    if(e.key === 'Enter' && !e.shiftKey){
        e.preventDefault();
        sendMessage();
    }
});

/* ---------------- Add participant menu + modal ---------------- */
function toggleAddMenu(){
    if(!currentGroupId){ alert('Select a group first'); return; }
    document.getElementById('groupOptionsMenu').classList.add('hidden');
    document.getElementById('addMenu').classList.toggle('hidden');
}

/* ---------------- Group options menu (delete group) ---------------- */
function toggleGroupOptionsMenu(){
    if(!currentGroupId){ alert('Select a group first'); return; }
    document.getElementById('addMenu').classList.add('hidden');
    document.getElementById('groupOptionsMenu').classList.toggle('hidden');
}

document.addEventListener('click', function(e){
    const menu = document.getElementById('addMenu');
    if(menu && !menu.contains(e.target) && !e.target.closest('[onclick="toggleAddMenu()"]')){
        menu.classList.add('hidden');
    }
    const optMenu = document.getElementById('groupOptionsMenu');
    if(optMenu && !optMenu.contains(e.target) && !e.target.closest('[onclick="toggleGroupOptionsMenu()"]')){
        optMenu.classList.add('hidden');
    }
});

async function deleteGroup(){
    if(!currentGroupId) return;
    document.getElementById('groupOptionsMenu').classList.add('hidden');

    if(!confirm(`Delete "${currentGroupName}"? This cannot be undone and all members will lose access to this chat.`)){
        return;
    }

    const fd = new FormData();
    fd.append('group_id', currentGroupId);

    const res = await fetch('chat.php?ajax=delete_group', { method: 'POST', body: fd });
    const data = await res.json();

    if(data.success){
        if(pollTimer) clearInterval(pollTimer);
        currentGroupId = null;
        currentGroupName = '';
        document.getElementById('chatArea').style.display = 'none';
        document.getElementById('chatArea').classList.add('hidden');
        document.getElementById('noChatSelected').style.display = 'flex';
        loadGroups();
    } else {
        alert(data.message || 'Failed to delete group');
    }
}

function openAddMemberModal(type){
    document.getElementById('addMenu').classList.add('hidden');
    selectedResidents.clear();
    addMemberFilterType = type || 'all';
    document.getElementById('addMemberModalTitle').innerText =
        type === 'owner' ? 'Add Resident to Group' : type === 'tenant' ? 'Add Tenant to Group' : 'Add Member to Group';

    document.querySelectorAll('.am-filter-btn').forEach(btn => {
        btn.classList.toggle('active-filter', btn.dataset.type === addMemberFilterType);
    });

    document.getElementById('addMemberModal').classList.remove('hidden');
    document.getElementById('residentSearch').value = '';
    loadAvailableResidents('');
}

function setAddMemberFilter(type, btn){
    addMemberFilterType = type;
    document.querySelectorAll('.am-filter-btn').forEach(b => b.classList.remove('active-filter'));
    btn.classList.add('active-filter');
    loadAvailableResidents(document.getElementById('residentSearch').value);
}

function closeModal(id){
    document.getElementById(id).classList.add('hidden');
}

let residentSearchTimer = null;
document.getElementById('residentSearch').addEventListener('input', function(){
    clearTimeout(residentSearchTimer);
    const q = this.value;
    residentSearchTimer = setTimeout(() => loadAvailableResidents(q), 300);
});

async function loadAvailableResidents(q){
    const res = await fetch(`chat.php?ajax=get_available_residents&group_id=${currentGroupId}&q=${encodeURIComponent(q)}&type=${addMemberFilterType}`);
    const data = await res.json();
    const box = document.getElementById('residentList');

    if(!data.success || data.residents.length === 0){
        box.innerHTML = '<div class="text-center text-slate-400 text-sm py-8">No matching residents found.</div>';
        return;
    }

    box.innerHTML = data.residents.map(r => `
        <label class="flex items-center gap-3 px-3 py-2.5 rounded-xl hover:bg-slate-50 cursor-pointer transition-colors">
            <input type="checkbox" data-uid="${r.user_id}" onchange="toggleResident(${r.user_id}, this.checked)"
                   ${selectedResidents.has(r.user_id) ? 'checked' : ''}
                   class="w-4 h-4 rounded border-slate-300 text-brand-500 focus:ring-brand-400">
            ${avatarHtml(r.name, r.photo, 'w-9 h-9 text-xs')}
            <div class="min-w-0 flex-1">
                <div class="text-sm font-semibold text-slate-700 truncate">${escapeHtml(r.name)} <span class="text-[10px] font-medium text-slate-400 uppercase">(${r.resident_type})</span></div>
                <div class="text-xs text-slate-400">${escapeHtml(r.phone || '')} &middot; ${escapeHtml(r.tower_name)} - ${escapeHtml(r.flat_number)}</div>
            </div>
        </label>
    `).join('');
}

function toggleResident(userId, checked){
    if(checked) selectedResidents.add(userId);
    else selectedResidents.delete(userId);
}

async function addSelectedMembers(){
    if(selectedResidents.size === 0){
        alert('Please select at least one resident');
        return;
    }
    const fd = new FormData();
    fd.append('group_id', currentGroupId);
    selectedResidents.forEach(uid => fd.append('user_ids[]', uid));

    const res = await fetch('chat.php?ajax=add_member', { method: 'POST', body: fd });
    const data = await res.json();
    if(data.success){
        closeModal('addMemberModal');
        loadMembersCount();
    } else {
        alert(data.message || 'Failed to add residents');
    }
}

/* ---------------- Members modal ---------------- */
async function openMembersModal(type){
    if(!currentGroupId){ alert('Select a group first'); return; }
    document.getElementById('addMenu').classList.add('hidden');
    currentMembersFilterType = type || 'all';
    document.querySelectorAll('.mm-filter-btn').forEach(b => {
        b.classList.toggle('active-filter', b.dataset.type === currentMembersFilterType);
    });
    document.getElementById('membersModal').classList.remove('hidden');
    await refreshMembersModal();
}

function setMembersFilter(type, btn){
    currentMembersFilterType = type;
    document.querySelectorAll('.mm-filter-btn').forEach(b => b.classList.remove('active-filter'));
    btn.classList.add('active-filter');
    renderMembersList(lastMembersData);
}

async function refreshMembersModal(){
    const res = await fetch(`chat.php?ajax=get_members&group_id=${currentGroupId}`);
    const data = await res.json();
    if(!data.success){
        document.getElementById('membersModalList').innerHTML = '<div class="text-center text-slate-400 text-sm py-8">No members found.</div>';
        return;
    }
    lastMembersData = data.members;
    const me = data.members.find(m => m.user_id == CURRENT_USER_ID);
    currentUserIsGroupAdmin = !!(me && me.role === 'admin');
    renderMembersList(lastMembersData);
}

function renderMembersList(members){
    const box = document.getElementById('membersModalList');
    if(!members || members.length === 0){
        box.innerHTML = '<div class="text-center text-slate-400 text-sm py-8">No members found.</div>';
        return;
    }

    const filtered = currentMembersFilterType === 'all'
        ? members
        : members.filter(m => m.resident_type === currentMembersFilterType);

    if(filtered.length === 0){
        const label = currentMembersFilterType === 'owner' ? 'residents' : 'tenants';
        box.innerHTML = `<div class="text-center text-slate-400 text-sm py-8">No ${label} in this group.</div>`;
        return;
    }

    box.innerHTML = filtered.map(m => {
        const isSelf = m.user_id == CURRENT_USER_ID;
        const canRemove = isSelf || currentUserIsGroupAdmin;
        const canDelete = !isSelf && m.resident_type; // only residents/tenants can be deleted, never yourself
        return `
        <div class="flex items-center gap-3 px-3 py-2.5 rounded-xl hover:bg-slate-50 transition-colors">
            ${avatarHtml(m.name, m.photo, 'w-9 h-9 text-xs')}
            <div class="min-w-0 flex-1">
                <div class="text-sm font-semibold text-slate-700 truncate">${escapeHtml(m.name)} ${isSelf ? '<span class="text-slate-400 font-normal">(You)</span>' : ''}</div>
                <div class="text-xs text-slate-400">${m.role === 'admin' ? '<i class="fa-solid fa-star text-amber-400"></i> Admin' : 'Member'}${m.resident_type ? ' &middot; ' + (m.resident_type === 'owner' ? 'Resident' : 'Tenant') : ''} &middot; ${escapeHtml(m.phone || '')}</div>
            </div>
            ${canRemove ? `<button onclick="removeMember(${m.user_id}, '${escapeHtml(m.name).replace(/'/g, "\\'")}')" title="${isSelf ? 'Leave group' : 'Remove from group'}"
                        class="w-8 h-8 rounded-lg flex items-center justify-center text-slate-500 hover:bg-slate-100 flex-shrink-0 transition-colors">
                        <i class="fa-solid ${isSelf ? 'fa-right-from-bracket' : 'fa-user-xmark'} text-xs"></i>
                    </button>` : ''}
            ${canDelete ? `<button onclick="deleteResident(${m.user_id}, '${escapeHtml(m.name).replace(/'/g, "\\'")}')" title="Delete ${m.resident_type === 'owner' ? 'resident' : 'tenant'}"
                        class="w-8 h-8 rounded-lg flex items-center justify-center text-red-500 hover:bg-red-50 flex-shrink-0 transition-colors">
                        <i class="fa-solid fa-trash text-xs"></i>
                    </button>` : ''}
        </div>
    `;
    }).join('');
}

async function deleteResident(userId, name){
    if(!confirm(`Delete ${name} from "${currentGroupName}"? They will only be removed from this group.`)){
        return;
    }

    const fd = new FormData();
    fd.append('group_id', currentGroupId);
    fd.append('user_id', userId);

    const res = await fetch('chat.php?ajax=delete_resident', { method: 'POST', body: fd });
    const data = await res.json();

    if(data.success){
        lastMembersData = lastMembersData.filter(m => m.user_id != userId);
        renderMembersList(lastMembersData);
        loadMembersCount();
    } else {
        alert(data.message || 'Failed to delete resident');
    }
}

async function removeMember(userId, name){
    const isSelf = userId == CURRENT_USER_ID;
    const confirmMsg = isSelf ? `Leave "${currentGroupName}"?` : `Remove ${name} from "${currentGroupName}"?`;
    if(!confirm(confirmMsg)) return;

    const fd = new FormData();
    fd.append('group_id', currentGroupId);
    fd.append('user_id', userId);

    const res = await fetch('chat.php?ajax=remove_member', { method: 'POST', body: fd });
    const data = await res.json();

    if(data.success){
        if(isSelf){
            closeModal('membersModal');
            if(pollTimer) clearInterval(pollTimer);
            currentGroupId = null;
            document.getElementById('chatArea').style.display = 'none';
            document.getElementById('chatArea').classList.add('hidden');
            document.getElementById('noChatSelected').style.display = 'flex';
            loadGroups();
        } else {
            await refreshMembersModal();
            loadMembersCount();
        }
    } else {
        alert(data.message || 'Failed to remove member');
    }
}

/* ---------------- Create Group modal ---------------- */
function openCreateGroupModal(){
    newGroupSelectedResidents.clear();
    newGroupIconFile = null;
    newGroupFilterType = 'all';
    document.getElementById('newGroupName').value = '';
    document.getElementById('newGroupResidentSearch').value = '';
    document.getElementById('newGroupIconPreview').classList.add('hidden');
    document.getElementById('newGroupIconPlaceholder').classList.remove('hidden');
    document.querySelectorAll('.cg-filter-btn').forEach(b => b.classList.toggle('active-filter', b.dataset.type === 'all'));
    updateNewGroupCount();
    document.getElementById('createGroupModal').classList.remove('hidden');
    loadResidentsForNewGroup('');
}

function previewNewGroupIcon(file){
    if(!file) return;
    newGroupIconFile = file;
    const reader = new FileReader();
    reader.onload = e => {
        const img = document.getElementById('newGroupIconPreview');
        img.src = e.target.result;
        img.classList.remove('hidden');
        document.getElementById('newGroupIconPlaceholder').classList.add('hidden');
    };
    reader.readAsDataURL(file);
}

function setNewGroupFilter(type, btn){
    newGroupFilterType = type;
    document.querySelectorAll('.cg-filter-btn').forEach(b => b.classList.remove('active-filter'));
    btn.classList.add('active-filter');
    loadResidentsForNewGroup(document.getElementById('newGroupResidentSearch').value);
}

let newGroupSearchTimer = null;
document.getElementById('newGroupResidentSearch').addEventListener('input', function(){
    clearTimeout(newGroupSearchTimer);
    const q = this.value;
    newGroupSearchTimer = setTimeout(() => loadResidentsForNewGroup(q), 300);
});

async function loadResidentsForNewGroup(q){
    const res = await fetch(`chat.php?ajax=get_residents_for_new_group&q=${encodeURIComponent(q)}&type=${newGroupFilterType}`);
    const data = await res.json();
    const box = document.getElementById('newGroupResidentList');

    if(!data.success || data.residents.length === 0){
        box.innerHTML = '<div class="text-center text-slate-400 text-sm py-8">No matching residents found.</div>';
        return;
    }

    box.innerHTML = data.residents.map(r => `
        <label class="flex items-center gap-3 px-3 py-2.5 rounded-xl hover:bg-slate-50 cursor-pointer transition-colors">
            <input type="checkbox" data-uid="${r.user_id}" onchange="toggleNewGroupResident(${r.user_id}, this.checked)"
                   ${newGroupSelectedResidents.has(r.user_id) ? 'checked' : ''}
                   class="w-4 h-4 rounded border-slate-300 text-brand-500 focus:ring-brand-400">
            ${avatarHtml(r.name, r.photo, 'w-9 h-9 text-xs')}
            <div class="min-w-0 flex-1">
                <div class="text-sm font-semibold text-slate-700 truncate">${escapeHtml(r.name)} <span class="text-[10px] font-medium text-slate-400 uppercase">(${r.resident_type})</span></div>
                <div class="text-xs text-slate-400">${escapeHtml(r.phone || '')} &middot; ${escapeHtml(r.tower_name)} - ${escapeHtml(r.flat_number)}</div>
            </div>
        </label>
    `).join('');
}

function toggleNewGroupResident(userId, checked){
    if(checked) newGroupSelectedResidents.add(userId);
    else newGroupSelectedResidents.delete(userId);
    updateNewGroupCount();
}

function updateNewGroupCount(){
    document.getElementById('newGroupSelectedCount').innerText = newGroupSelectedResidents.size + ' selected';
}

async function submitCreateGroup(){
    const name = document.getElementById('newGroupName').value.trim();

    if(!name){
        alert('Please enter a group name');
        return;
    }

    const btn = document.getElementById('createGroupBtn');
    const btnText = document.getElementById('createGroupBtnText');

    btn.disabled = true;
    btn.classList.add('opacity-70','cursor-not-allowed');
    btnText.innerHTML = '<i class="fa-solid fa-spinner fa-spin mr-1"></i> Creating...';

    const fd = new FormData();
    fd.append('name', name);

    newGroupSelectedResidents.forEach(uid => {
        fd.append('user_ids[]', uid);
    });

    if(newGroupIconFile){
        fd.append('icon', newGroupIconFile);
    }

    try{
        const res = await fetch('chat.php?ajax=create_group', {
            method: 'POST',
            body: fd
        });

        const data = await res.json();

        if(data.success){
            closeModal('createGroupModal');
            await loadGroups();

            const g = allGroups.find(x => x.id == data.group_id);
            openGroup(data.group_id, name, g ? g.icon : null);
        }else{
            alert(data.message || 'Failed to create group');
        }
    }catch(err){
        alert('Something went wrong.');
    }finally{
        btn.disabled = false;
        btn.classList.remove('opacity-70','cursor-not-allowed');
        btnText.innerHTML = 'Create Group';
    }
}


loadGroups();
setInterval(loadGroups, 8000);
</script>

<?php require_once 'includes/footer.php'; ?>