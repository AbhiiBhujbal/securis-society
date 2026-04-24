<?php
require_once 'includes/auth_check.php';
require_once __DIR__ . '/../include/dbconfig.php';
require_once __DIR__ . '/../include/helpers.php';
require_once __DIR__ . '/../include/security.php';

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $action = $_POST['action'] ?? '';

    if ($action === 'update_profile') {
        $name = trim($_POST['society_name'] ?? '');
        $address = trim($_POST['address'] ?? '');
        $city = trim($_POST['city'] ?? '');
        $state = trim($_POST['state'] ?? '');
        $pincode = trim($_POST['pincode'] ?? '');

        if ($name !== '') {
            $stmt = $conn->prepare(
                "UPDATE tbl_society SET name = ?, address = ?, city = ?, state = ?, pincode = ?, updated_at = NOW() WHERE id = ?"
            );
            $stmt->bind_param('sssssi', $name, $address, $city, $state, $pincode, $society_id);
            $stmt->execute();
            $stmt->close();
            $_SESSION['society_name'] = $name;
            $_SESSION['flash_success'] = 'Society profile updated.';
        } else {
            $_SESSION['flash_error'] = 'Society name is required.';
        }
    } elseif ($action === 'regenerate_invite') {
        $new_code = generateInviteCode();
        $stmt = $conn->prepare("UPDATE tbl_society SET invite_code = ? WHERE id = ?");
        $stmt->bind_param('si', $new_code, $society_id);
        $stmt->execute();
        $stmt->close();
        $_SESSION['flash_success'] = 'Invite code regenerated: ' . $new_code;
    } elseif ($action === 'update_atmosphere') {
        $atm_type = trim($_POST['atmosphere_type'] ?? 'auto');
        $atm_intensity = trim($_POST['atmosphere_intensity'] ?? 'normal');
        $atm_message = trim($_POST['atmosphere_message'] ?? '');
        $atm_hours = intval($_POST['duration_hours'] ?? 24);

        $expires = ($atm_type === 'auto') ? null : date('Y-m-d H:i:s', strtotime("+{$atm_hours} hours"));
        $msg_val = empty($atm_message) ? null : $atm_message;

        $stmt = $conn->prepare(
            "UPDATE tbl_society SET atmosphere_type = ?, atmosphere_intensity = ?,
             atmosphere_message = ?, atmosphere_expires_at = ? WHERE id = ?"
        );
        $stmt->bind_param('ssssi', $atm_type, $atm_intensity, $msg_val, $expires, $society_id);
        $stmt->execute();
        $stmt->close();
        $_SESSION['flash_success'] = 'Atmosphere updated to: ' . ucfirst(str_replace('_', ' ', $atm_type));
    } elseif ($action === 'change_password') {
        $current = $_POST['current_password'] ?? '';
        $new_pass = $_POST['new_password'] ?? '';
        $confirm = $_POST['confirm_password'] ?? '';

        if ($new_pass !== $confirm) {
            $_SESSION['flash_error'] = 'New passwords do not match.';
        } elseif (strlen($new_pass) < 8) {
            $_SESSION['flash_error'] = 'Password must be at least 8 characters.';
        } else {
            $stmt = $conn->prepare("SELECT password_hash FROM tbl_admin WHERE id = ?");
            $stmt->bind_param('i', $admin_id);
            $stmt->execute();
            $row = $stmt->get_result()->fetch_assoc();
            $stmt->close();

            if ($row && verifyPassword($current, $row['password_hash'])) {
                $new_hash = hashPassword($new_pass);
                $stmt = $conn->prepare("UPDATE tbl_admin SET password_hash = ?, updated_at = NOW() WHERE id = ?");
                $stmt->bind_param('si', $new_hash, $admin_id);
                $stmt->execute();
                $stmt->close();
                $_SESSION['flash_success'] = 'Password changed successfully.';
            } else {
                $_SESSION['flash_error'] = 'Current password is incorrect.';
            }
        }
    }

    header('Location: settings');
    exit;
}

// Get society details
$stmt = $conn->prepare("SELECT * FROM tbl_society WHERE id = ?");
$stmt->bind_param('i', $society_id);
$stmt->execute();
$society = $stmt->get_result()->fetch_assoc();
$stmt->close();

// Fix: If society is null, try to fetch the first available society as fallback
if (!$society) {
    $stmt = $conn->prepare("SELECT * FROM tbl_society LIMIT 1");
    $stmt->execute();
    $society = $stmt->get_result()->fetch_assoc();
    $stmt->close();

    // Also update session society_id to match the found society
    if ($society) {
        $society_id = $society['id'];
        $_SESSION['society_id'] = $society_id;
    }
}

// If still null, set empty defaults to prevent warnings
if (!$society) {
    $society = [
        'id'                   => 0,
        'name'                 => '',
        'address'              => '',
        'city'                 => '',
        'state'                => '',
        'pincode'              => '',
        'invite_code'          => 'N/A',
        'atmosphere_type'      => 'auto',
        'atmosphere_intensity' => 'normal',
        'atmosphere_message'   => '',
        'subscription_plan'    => 'free',
        'status'               => 'inactive',
        'created_at'           => null,
    ];
}

require_once 'includes/header.php';
require_once 'includes/sidebar.php';
?>

<div class="mb-6">
    <h1 class="text-xl font-bold text-slate-800">Settings</h1>
    <p class="text-sm text-slate-500 mt-0.5">Society profile and configuration</p>
</div>

<div class="grid grid-cols-1 lg:grid-cols-3 gap-4">
    <div class="lg:col-span-2 space-y-4">
        <div class="bg-white rounded-xl border border-slate-100 overflow-hidden">
            <div class="px-5 py-3.5 border-b border-slate-100">
                <h3 class="text-sm font-semibold text-slate-800">Society Profile</h3>
            </div>
            <div class="p-5">
                <form method="POST" class="space-y-4">
                    <input type="hidden" name="action" value="update_profile">
                    <div>
                        <label class="block text-xs font-semibold text-slate-600 mb-1">Society Name</label>
                        <input type="text" name="society_name" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 focus:ring-2 focus:ring-indigo-500/10"
                               value="<?php echo htmlspecialchars($society['name']); ?>" required>
                    </div>
                    <div>
                        <label class="block text-xs font-semibold text-slate-600 mb-1">Address</label>
                        <textarea name="address" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 focus:ring-2 focus:ring-indigo-500/10" rows="3"><?php echo htmlspecialchars($society['address'] ?? ''); ?></textarea>
                    </div>
                    <div class="grid grid-cols-1 md:grid-cols-3 gap-4">
                        <div>
                            <label class="block text-xs font-semibold text-slate-600 mb-1">City</label>
                            <input type="text" name="city" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 focus:ring-2 focus:ring-indigo-500/10"
                                   value="<?php echo htmlspecialchars($society['city'] ?? ''); ?>">
                        </div>
                        <div>
                            <label class="block text-xs font-semibold text-slate-600 mb-1">State</label>
                            <input type="text" name="state" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 focus:ring-2 focus:ring-indigo-500/10"
                                   value="<?php echo htmlspecialchars($society['state'] ?? ''); ?>">
                        </div>
                        <div>
                            <label class="block text-xs font-semibold text-slate-600 mb-1">Pincode</label>
                            <input type="text" name="pincode" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 focus:ring-2 focus:ring-indigo-500/10"
                                   value="<?php echo htmlspecialchars($society['pincode'] ?? ''); ?>">
                        </div>
                    </div>
                    <button type="submit" class="px-4 py-2 rounded-xl bg-indigo-500 text-white text-sm font-semibold hover:bg-indigo-600">
                        <i class="fas fa-save mr-1.5"></i>Save Changes
                    </button>
                </form>
            </div>
        </div>

        <div class="bg-white rounded-xl border border-slate-100 overflow-hidden">
            <div class="px-5 py-3.5 border-b border-slate-100">
                <h3 class="text-sm font-semibold text-slate-800">Change Admin Password</h3>
            </div>
            <div class="p-5">
                <form method="POST" class="space-y-4">
                    <input type="hidden" name="action" value="change_password">
                    <div>
                        <label class="block text-xs font-semibold text-slate-600 mb-1">Current Password</label>
                        <input type="password" name="current_password" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 focus:ring-2 focus:ring-indigo-500/10" required>
                    </div>
                    <div>
                        <label class="block text-xs font-semibold text-slate-600 mb-1">New Password</label>
                        <input type="password" name="new_password" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 focus:ring-2 focus:ring-indigo-500/10" required minlength="8">
                    </div>
                    <div>
                        <label class="block text-xs font-semibold text-slate-600 mb-1">Confirm New Password</label>
                        <input type="password" name="confirm_password" class="w-full border border-slate-200 rounded-xl px-3.5 py-2.5 text-sm outline-none focus:border-indigo-400 focus:ring-2 focus:ring-indigo-500/10" required minlength="8">
                    </div>
                    <button type="submit" class="px-4 py-2 rounded-xl bg-amber-500 text-white text-sm font-semibold hover:bg-amber-600">
                        <i class="fas fa-key mr-1.5"></i>Change Password
                    </button>
                </form>
            </div>
        </div>
    </div>
    <div class="space-y-4">
        <div class="bg-white rounded-xl border border-slate-100 overflow-hidden">
            <div class="px-5 py-3.5 border-b border-slate-100">
                <h3 class="text-sm font-semibold text-slate-800">Invite Code</h3>
            </div>
            <div class="p-5 text-center">
                <p class="text-slate-400 text-xs mb-3">Share this code with residents to join your society</p>
                <div class="bg-slate-50 rounded-xl p-4 mb-3">
                    <span class="text-xl font-bold text-indigo-600 tracking-widest">
                        <?php echo htmlspecialchars($society['invite_code'] ?? 'N/A'); ?>
                    </span>
                </div>
                <form method="POST">
                    <input type="hidden" name="action" value="regenerate_invite">
                    <button type="submit" class="px-3 py-1.5 rounded-lg border border-indigo-200 text-indigo-600 text-xs font-semibold hover:bg-indigo-50"
                            onclick="return confirm('Regenerate invite code? The old code will stop working.')">
                        <i class="fas fa-sync-alt mr-1"></i>Regenerate Code
                    </button>
                </form>
            </div>
        </div>

        <div class="bg-white rounded-xl border border-slate-100 overflow-hidden">
            <div class="px-5 py-3.5 border-b border-slate-100">
                <h3 class="text-sm font-semibold text-slate-800">App Atmosphere</h3>
            </div>
            <div class="p-5">
                <p class="text-slate-400 text-xs mb-3">Control the animated header in the resident app. Set weather effects, celebrations, or let it auto-adjust by time of day.</p>
                <form method="POST" class="space-y-3">
                    <input type="hidden" name="action" value="update_atmosphere">
                    <div>
                        <label class="block text-xs font-semibold text-slate-600 mb-1">Atmosphere Type</label>
                        <select name="atmosphere_type" class="w-full border border-slate-200 rounded-lg px-2.5 py-1.5 text-xs outline-none focus:border-indigo-400">
                            <option value="auto" <?php echo ($society['atmosphere_type'] ?? 'auto') === 'auto' ? 'selected' : ''; ?>>Auto (Time-based)</option>
                            <optgroup label="Weather">
                                <option value="rain" <?php echo ($society['atmosphere_type'] ?? '') === 'rain' ? 'selected' : ''; ?>>Rain</option>
                                <option value="heat_wave" <?php echo ($society['atmosphere_type'] ?? '') === 'heat_wave' ? 'selected' : ''; ?>>Extreme Heat</option>
                                <option value="snow" <?php echo ($society['atmosphere_type'] ?? '') === 'snow' ? 'selected' : ''; ?>>Snow</option>
                            </optgroup>
                            <optgroup label="Celebrations">
                                <option value="party" <?php echo ($society['atmosphere_type'] ?? '') === 'party' ? 'selected' : ''; ?>>Party / Celebration</option>
                                <option value="festival" <?php echo ($society['atmosphere_type'] ?? '') === 'festival' ? 'selected' : ''; ?>>Festival</option>
                                <option value="diwali" <?php echo ($society['atmosphere_type'] ?? '') === 'diwali' ? 'selected' : ''; ?>>Diwali</option>
                                <option value="holi" <?php echo ($society['atmosphere_type'] ?? '') === 'holi' ? 'selected' : ''; ?>>Holi</option>
                                <option value="christmas" <?php echo ($society['atmosphere_type'] ?? '') === 'christmas' ? 'selected' : ''; ?>>Christmas</option>
                                <option value="newyear" <?php echo ($society['atmosphere_type'] ?? '') === 'newyear' ? 'selected' : ''; ?>>New Year</option>
                                <option value="independence_day" <?php echo ($society['atmosphere_type'] ?? '') === 'independence_day' ? 'selected' : ''; ?>>Independence Day</option>
                                <option value="eid" <?php echo ($society['atmosphere_type'] ?? '') === 'eid' ? 'selected' : ''; ?>>Eid</option>
                            </optgroup>
                        </select>
                    </div>
                    <div>
                        <label class="block text-xs font-semibold text-slate-600 mb-1">Intensity</label>
                        <select name="atmosphere_intensity" class="w-full border border-slate-200 rounded-lg px-2.5 py-1.5 text-xs outline-none focus:border-indigo-400">
                            <option value="light" <?php echo ($society['atmosphere_intensity'] ?? '') === 'light' ? 'selected' : ''; ?>>Light</option>
                            <option value="normal" <?php echo ($society['atmosphere_intensity'] ?? 'normal') === 'normal' ? 'selected' : ''; ?>>Normal</option>
                            <option value="heavy" <?php echo ($society['atmosphere_intensity'] ?? '') === 'heavy' ? 'selected' : ''; ?>>Heavy</option>
                        </select>
                    </div>
                    <div>
                        <label class="block text-xs font-semibold text-slate-600 mb-1">Banner Message (optional)</label>
                        <input type="text" name="atmosphere_message" class="w-full border border-slate-200 rounded-lg px-2.5 py-1.5 text-xs outline-none focus:border-indigo-400"
                               value="<?php echo htmlspecialchars($society['atmosphere_message'] ?? ''); ?>"
                               placeholder="e.g. Happy Diwali!">
                    </div>
                    <div>
                        <label class="block text-xs font-semibold text-slate-600 mb-1">Duration (hours)</label>
                        <input type="number" name="duration_hours" class="w-full border border-slate-200 rounded-lg px-2.5 py-1.5 text-xs outline-none focus:border-indigo-400"
                               value="24" min="1" max="168">
                    </div>
                    <button type="submit" class="w-full px-3 py-2 rounded-xl bg-indigo-500 text-white text-sm font-semibold hover:bg-indigo-600">
                        <i class="fas fa-magic mr-1.5"></i>Set Atmosphere
                    </button>
                </form>
            </div>
        </div>

        <div class="bg-white rounded-xl border border-slate-100 overflow-hidden">
            <div class="px-5 py-3.5 border-b border-slate-100">
                <h3 class="text-sm font-semibold text-slate-800">Society Info</h3>
            </div>
            <div class="p-5 space-y-3">
                <div class="flex justify-between text-sm">
                    <span class="text-slate-400">Plan</span>
                    <span class="inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-semibold bg-indigo-50 text-indigo-700"><?php echo ucfirst($society['subscription_plan'] ?? 'free'); ?></span>
                </div>
                <div class="flex justify-between text-sm">
                    <span class="text-slate-400">Status</span>
                    <?php
                    $soc_colors = ['active' => 'bg-emerald-50 text-emerald-700', 'inactive' => 'bg-red-50 text-red-700', 'suspended' => 'bg-amber-50 text-amber-700'];
                    $socc = $soc_colors[$society['status']] ?? 'bg-slate-100 text-slate-500';
                    ?>
                    <span class="inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-semibold <?php echo $socc; ?>"><?php echo ucfirst($society['status']); ?></span>
                </div>
                <div class="flex justify-between text-sm">
                    <span class="text-slate-400">Created</span>
                    <span class="text-slate-700"><?php echo formatDate($society['created_at']); ?></span>
                </div>
            </div>
        </div>
    </div>
</div>

<?php require_once 'includes/footer.php'; ?>