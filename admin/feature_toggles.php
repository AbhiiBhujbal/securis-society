<?php
require_once 'includes/auth_check.php';
require_once __DIR__ . '/../include/dbconfig.php';

// Handle toggle update
if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $action = $_POST['action'] ?? '';

    if ($action === 'toggle') {
        $featureId = intval($_POST['feature_id'] ?? 0);
        $newValue = intval($_POST['new_value'] ?? 0);
        if ($featureId > 0) {
            $stmt = $conn->prepare("UPDATE tbl_feature_toggle SET is_enabled = ?, updated_by = ? WHERE id = ?");
            $stmt->bind_param('iii', $newValue, $_SESSION['admin_id'], $featureId);
            $stmt->execute();
            $stmt->close();
            $_SESSION['flash_success'] = 'Feature toggle updated.';
        }
    } elseif ($action === 'add_override') {
        $societyId = intval($_POST['society_id'] ?? 0);
        $featureKey = trim($_POST['feature_key'] ?? '');
        $isEnabled = intval($_POST['is_enabled'] ?? 0);
        if ($societyId > 0 && $featureKey !== '') {
            $stmt = $conn->prepare(
                "INSERT INTO tbl_feature_toggle (society_id, feature_key, is_enabled, updated_by)
                 VALUES (?, ?, ?, ?)
                 ON DUPLICATE KEY UPDATE is_enabled = ?, updated_by = ?"
            );
           $adminId = (int)($_SESSION['admin_id'] ?? 0);
$stmt->bind_param('isiiii', $societyId, $featureKey, $isEnabled, $adminId, $isEnabled, $adminId);
            $stmt->execute();
            $stmt->close();
            $_SESSION['flash_success'] = "Override added for society #$societyId.";
        }
    } elseif ($action === 'delete_override') {
        $featureId = intval($_POST['feature_id'] ?? 0);
        if ($featureId > 0) {
            $stmt = $conn->prepare("DELETE FROM tbl_feature_toggle WHERE id = ? AND society_id IS NOT NULL");
            $stmt->bind_param('i', $featureId);
            $stmt->execute();
            $stmt->close();
            $_SESSION['flash_success'] = 'Override removed.';
        }
    }

    header('Location: feature_toggles.php');
    exit;
}

// Fetch global toggles
$globals = $conn->query(
    "SELECT ft.*, a.name AS updated_by_name
     FROM tbl_feature_toggle ft
     LEFT JOIN tbl_admin a ON ft.updated_by = a.id
     WHERE ft.society_id IS NULL
     ORDER BY ft.feature_key"
)->fetch_all(MYSQLI_ASSOC);

// Fetch society overrides
$overrides = $conn->query(
    "SELECT ft.*, s.name AS society_name, a.name AS updated_by_name
     FROM tbl_feature_toggle ft
     JOIN tbl_society s ON ft.society_id = s.id
     LEFT JOIN tbl_admin a ON ft.updated_by = a.id
     WHERE ft.society_id IS NOT NULL
     ORDER BY s.name, ft.feature_key"
)->fetch_all(MYSQLI_ASSOC);

// Fetch societies for override dropdown
$societies = $conn->query("SELECT id, name FROM tbl_society WHERE status = 'active' ORDER BY name")->fetch_all(MYSQLI_ASSOC);

// Feature key labels
$featureLabels = [
    'fcm' => ['Firebase Push Notifications', 'fas fa-bell', 'Requires FCM Server Key'],
    'razorpay' => ['Razorpay Online Payments', 'fas fa-credit-card', 'Requires Razorpay API keys'],
    'whatsapp' => ['WhatsApp Notifications', 'fab fa-whatsapp', 'Requires Gupshup/Twilio API key'],
    'dark_mode' => ['Dark Mode', 'fas fa-moon', 'App dark theme support'],
    'multi_language' => ['Multi-Language (Hindi)', 'fas fa-language', 'Hindi language option in app'],
    'visitor_analytics' => ['Visitor Analytics', 'fas fa-chart-bar', 'Visitor statistics & charts'],
    'auto_billing' => ['Auto Bill Generation', 'fas fa-file-invoice', 'Monthly auto-generate via cron'],
    'guard_shifts' => ['Guard Shift Management', 'fas fa-user-shield', 'Guard schedule & handover'],
];

require_once 'includes/header.php';
require_once 'includes/sidebar.php';
?>
<style>
.table-card thead th,
.table thead th {
    font-size: 11px !important;
    font-weight: 700 !important;
    color: #202122 !important;
    text-transform: uppercase;
    letter-spacing: 0.5px;
    padding: 9px 18px !important;
    background: #f9fafb !important;
    border-bottom: 1px solid #e9ecef !important;
    white-space: nowrap;
}

.table-card tbody td,
.table tbody td {
    font-size: 14px !important;
    color: #141c23 !important;
    padding: 11px 18px !important;
    border-bottom: 1px solid #f3f4f6 !important;
    vertical-align: middle;
    background: #fff !important;
}

.table-hover tbody tr:hover td {
    background: #f9fafb !important;
}
</style>
<div class="flex items-center justify-between mb-8 -mt-4">
    <div>
        <h1 class="text-xl font-bold text-slate-800">Feature Toggle</h1>
        <p class="text-sm text-slate-500 mt-0.5"> Feature Control & Management</p>
    </div>
</div>

<!-- Global Defaults -->
<div class="card mb-4">
    <div class="card-header bg-dark text-white">
        <h6 class="mb-0"><i class="fas fa-globe me-2"></i>Global Defaults</h6>
        <small class="text-white-50">These apply to all societies unless overridden</small>
    </div>
    <div class="card-body p-0">
        <div class="table-responsive">
           <table class="table table-hover table-card mb-0">
                <thead>
                    <tr>
                        <th style="width:40%">Feature</th>
                        <th>Status</th>
                        <th>Note</th>
                        <th>Last Updated</th>
                        <th>Actions</th>
                    </tr>
                </thead>
                <tbody>
                    <?php foreach ($globals as $g):
                        $label = $featureLabels[$g['feature_key']] ?? [$g['feature_key'], 'fas fa-cog', ''];
                    ?>
                        <tr>
                            <td>
                                <i class="<?php echo $label[1]; ?> me-2 text-primary"></i>
                                <strong><?php echo htmlspecialchars($label[0]); ?></strong>
                                <br><small class="text-muted"><?php echo $g['feature_key']; ?></small>
                            </td>
                            <td>
                                <?php if ($g['is_enabled']): ?>
                                    <span class="badge bg-success"><i class="fas fa-check me-1"></i>Enabled</span>
                                <?php else: ?>
                                    <span class="badge bg-secondary"><i class="fas fa-times me-1"></i>Disabled</span>
                                <?php endif; ?>
                            </td>
                            <td><small class="text-muted"><?php echo $label[2]; ?></small></td>
                            <td>
                                <small class="text-muted">
                                    <?php echo $g['updated_by_name'] ? htmlspecialchars($g['updated_by_name']) : '-'; ?>
                                    <br><?php echo $g['updated_at']; ?>
                                </small>
                            </td>
                            <td>
                                <form method="POST" class="d-inline">
                                    <input type="hidden" name="action" value="toggle">
                                    <input type="hidden" name="feature_id" value="<?php echo $g['id']; ?>">
                                    <input type="hidden" name="new_value" value="<?php echo $g['is_enabled'] ? 0 : 1; ?>">
                                    <button type="submit" class="btn btn-sm <?php echo $g['is_enabled'] ? 'btn-outline-danger' : 'btn-outline-success'; ?>">
                                        <?php echo $g['is_enabled'] ? 'Disable' : 'Enable'; ?>
                                    </button>
                                </form>
                            </td>
                        </tr>
                    <?php endforeach; ?>
                </tbody>
            </table>
        </div>
    </div>
</div>

<!-- Society Overrides -->
<div class="card mb-4">
    <div class="card-header d-flex justify-content-between align-items-center">
        <div>
            <h6 class="mb-0"><i class="fas fa-building me-2"></i>Society Overrides</h6>
            <small class="text-muted">Override global defaults for specific societies</small>
        </div>
        <button class="btn btn-primary btn-sm" data-bs-toggle="modal" data-bs-target="#addOverrideModal">
            <i class="fas fa-plus me-1"></i>Add Override
        </button>
    </div>
    <div class="card-body p-0">
        <div class="table-responsive">
            <table class="table table-hover table-card mb-0">
                <thead>
                    <tr>
                        <th>Society</th>
                        <th>Feature</th>
                        <th>Status</th>
                        <th>Actions</th>
                    </tr>
                </thead>
                <tbody>
                    <?php if (empty($overrides)): ?>
                        <tr><td colspan="4" class="text-center text-muted py-4">No society-specific overrides. All societies use global defaults.</td></tr>
                    <?php else: ?>
                        <?php foreach ($overrides as $o):
                            $label = $featureLabels[$o['feature_key']] ?? [$o['feature_key'], 'fas fa-cog', ''];
                        ?>
                            <tr>
                                <td><strong><?php echo htmlspecialchars($o['society_name']); ?></strong></td>
                                <td>
                                    <i class="<?php echo $label[1]; ?> me-2"></i>
                                    <?php echo htmlspecialchars($label[0]); ?>
                                </td>
                                <td>
                                    <form method="POST" class="d-inline">
                                        <input type="hidden" name="action" value="toggle">
                                        <input type="hidden" name="feature_id" value="<?php echo $o['id']; ?>">
                                        <input type="hidden" name="new_value" value="<?php echo $o['is_enabled'] ? 0 : 1; ?>">
                                        <button type="submit" class="btn btn-sm <?php echo $o['is_enabled'] ? 'btn-success' : 'btn-secondary'; ?>">
                                            <?php echo $o['is_enabled'] ? 'Enabled' : 'Disabled'; ?>
                                        </button>
                                    </form>
                                </td>
                                <td>
                                    <form method="POST" class="d-inline">
                                        <input type="hidden" name="action" value="delete_override">
                                        <input type="hidden" name="feature_id" value="<?php echo $o['id']; ?>">
                                        <button type="submit" class="btn btn-sm btn-outline-danger" onclick="return confirm('Remove this override? Society will use global default.')">
                                            <i class="fas fa-trash"></i>
                                        </button>
                                    </form>
                                </td>
                            </tr>
                        <?php endforeach; ?>
                    <?php endif; ?>
                </tbody>
            </table>
        </div>
    </div>
</div>

<!-- Add Override Modal -->
<div class="modal fade" id="addOverrideModal" tabindex="-1">
    <div class="modal-dialog">
        <div class="modal-content">
            <form method="POST">
                <input type="hidden" name="action" value="add_override">
                <div class="modal-header">
                    <h5 class="modal-title">Add Society Override</h5>
                    <button type="button" class="btn-close" data-bs-dismiss="modal"></button>
                </div>
                <div class="modal-body">
                    <div class="mb-3">
                        <label class="form-label">Society</label>
                        <select name="society_id" class="form-select" required>
                            <option value="">Select Society...</option>
                            <?php foreach ($societies as $s): ?>
                                <option value="<?php echo $s['id']; ?>"><?php echo htmlspecialchars($s['name']); ?></option>
                            <?php endforeach; ?>
                        </select>
                    </div>
                    <div class="mb-3">
                        <label class="form-label">Feature</label>
                        <select name="feature_key" class="form-select" required>
                            <?php foreach ($featureLabels as $key => $info): ?>
                                <option value="<?php echo $key; ?>"><?php echo htmlspecialchars($info[0]); ?></option>
                            <?php endforeach; ?>
                        </select>
                    </div>
                    <div class="mb-3">
                        <label class="form-label">Status</label>
                        <select name="is_enabled" class="form-select">
                            <option value="1">Enabled</option>
                            <option value="0">Disabled</option>
                        </select>
                    </div>
                </div>
                <div class="modal-footer">
                    <button type="button" class="btn btn-secondary" data-bs-dismiss="modal">Cancel</button>
                    <button type="submit" class="btn btn-primary">Save Override</button>
                </div>
            </form>
        </div>
    </div>
</div>

<?php require_once 'includes/footer.php'; ?>
