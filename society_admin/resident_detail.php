<?php
require_once 'includes/auth_check.php';
require_once __DIR__ . '/../include/dbconfig.php';
require_once __DIR__ . '/../include/helpers.php';
require_once __DIR__ . '/../include/security.php';

$resident_id = intval($_GET['id'] ?? 0);
if ($resident_id <= 0) { $_SESSION['flash_error'] = 'Invalid resident ID.'; header('Location: residents.php'); exit; }

// Pet photo storage: same convention as facilities.php - a folder next to this script.
define('PET_UPLOAD_DIR', __DIR__ . '/uploads/pets/');
define('PET_UPLOAD_URL', 'uploads/pets/');
if (!is_dir(PET_UPLOAD_DIR)) {
    @mkdir(PET_UPLOAD_DIR, 0775, true);
}

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $action = $_POST['action'] ?? '';
    if ($action === 'update') {
        $name = trim($_POST['name'] ?? '');
        $email = trim($_POST['email'] ?? '');
        $resident_type = $_POST['resident_type'] ?? 'owner';
        $status = $_POST['status'] ?? 'approved';
        if ($name !== '') {
            $stmt = $conn->prepare("UPDATE tbl_user u JOIN tbl_resident r ON r.user_id = u.id SET u.name = ?, u.email = ? WHERE r.id = ? AND r.society_id = ?");
            $stmt->bind_param('ssii', $name, $email, $resident_id, $society_id); $stmt->execute(); $stmt->close();
            $stmt = $conn->prepare("UPDATE tbl_resident SET resident_type = ?, status = ?, updated_at = NOW() WHERE id = ? AND society_id = ?");
            $stmt->bind_param('ssii', $resident_type, $status, $resident_id, $society_id); $stmt->execute(); $stmt->close();
            $_SESSION['flash_success'] = 'Resident updated.';
        }
    }

    if ($action === 'add_family') {
        $f_name = trim($_POST['name'] ?? '');
        $f_relation = trim($_POST['relation'] ?? '');
        $f_phone = preg_replace('/\D/', '', trim($_POST['phone'] ?? ''));
$f_age = intval($_POST['age'] ?? 0);

if ($f_name === '' || $f_relation === '') {

    $_SESSION['flash_error'] = 'Name and relation are required.';

} elseif ($f_phone !== '' && strlen($f_phone) != 10) {

    $_SESSION['flash_error'] = 'Phone number must be exactly 10 digits.';

} else {

    $stmt = $conn->prepare("INSERT INTO tbl_family_member (resident_id, name, relation, phone, age, created_at) VALUES (?, ?, ?, ?, ?, NOW())");
    $stmt->bind_param('isssi', $resident_id, $f_name, $f_relation, $f_phone, $f_age);
    $stmt->execute();
    $stmt->close();

    $_SESSION['flash_success'] = 'Family member added.';
}
        header('Location: resident_detail.php?id=' . $resident_id . '&tab=family'); exit;
    }

    if ($action === 'add_vehicle') {
        $v_type = trim($_POST['vehicle_type'] ?? '');
        $v_number = trim($_POST['vehicle_number'] ?? '');
        $v_model = trim($_POST['model'] ?? '');
        $v_color = trim($_POST['color'] ?? '');
        if ($v_type !== '' && $v_number !== '') {
            $stmt = $conn->prepare("INSERT INTO tbl_vehicle (resident_id, vehicle_type, vehicle_number, model, color, created_at) VALUES (?, ?, ?, ?, ?, NOW())");
            $stmt->bind_param('issss', $resident_id, $v_type, $v_number, $v_model, $v_color);
            $stmt->execute(); $stmt->close();
            $_SESSION['flash_success'] = 'Vehicle added.';
        } else {
            $_SESSION['flash_error'] = 'Vehicle type and number are required.';
        }
        header('Location: resident_detail.php?id=' . $resident_id . '&tab=vehicles'); exit;
    }

    if ($action === 'add_pet') {
        $p_name = trim($_POST['name'] ?? '');
        $p_species = trim($_POST['species'] ?? '');
        $p_breed = trim($_POST['breed'] ?? '');
        $p_age = intval($_POST['age_years'] ?? 0);
        $p_color = trim($_POST['color'] ?? '');
        $p_reg = trim($_POST['registration_number'] ?? '');
        $p_neutered = isset($_POST['is_neutered']) ? 1 : 0;
        $p_notes = trim($_POST['notes'] ?? '');
        $p_photo = null;
        $upload_error = null;

        if (!empty($_FILES['photo']['name'])) {

            if ($_FILES['photo']['error'] !== UPLOAD_ERR_OK) {
                $upload_error = 'Photo upload failed (error code ' . $_FILES['photo']['error'] . '). Check your server\'s upload_max_filesize / post_max_size.';
            } else {
                $extension = strtolower(pathinfo($_FILES['photo']['name'], PATHINFO_EXTENSION));
                $allowed = ['jpg', 'jpeg', 'png', 'webp'];

                if (!in_array($extension, $allowed)) {
                    $upload_error = 'Photo must be a JPG, PNG, or WEBP file.';
                } elseif ($_FILES['photo']['size'] > 5 * 1024 * 1024) {
                    $upload_error = 'Photo must be under 5MB.';
                } elseif (@getimagesize($_FILES['photo']['tmp_name']) === false) {
                    $upload_error = 'The uploaded file is not a valid image.';
                } else {
                    $filename = uniqid('pet_', true) . '.' . $extension;
                    if (move_uploaded_file($_FILES['photo']['tmp_name'], PET_UPLOAD_DIR . $filename)) {
                        $p_photo = PET_UPLOAD_URL . $filename;
                    } else {
                        $upload_error = 'Could not save the uploaded photo. Check folder permissions on ' . PET_UPLOAD_DIR;
                    }
                }
            }
        }

        if ($upload_error) {
            $_SESSION['flash_error'] = $upload_error;
        } elseif ($p_name !== '' && $p_species !== '') {

            $stmt = $conn->prepare("INSERT INTO tbl_pets (resident_id, name, species, breed, age_years, color, photo, registration_number, is_neutered, notes, created_at)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, NOW())");

            $stmt->bind_param(
            'isssisssis',
                $resident_id,
                $p_name,
                $p_species,
                $p_breed,
                $p_age,
                $p_color,
                $p_photo,
                $p_reg,
                $p_neutered,
                $p_notes
            );

            $stmt->execute();
            $stmt->close();

            $_SESSION['flash_success'] = 'Pet added.';
        } else {
            $_SESSION['flash_error'] = 'Pet name and species are required.';
        }
        header('Location: resident_detail.php?id=' . $resident_id . '&tab=pets'); exit;
    }

    header('Location: resident_detail.php?id=' . $resident_id); exit;
}

$stmt = $conn->prepare("SELECT r.*, u.name, u.phone, u.email, u.avatar, f.id AS flat_id, f.flat_number, tw.name AS tower_name FROM tbl_resident r JOIN tbl_user u ON r.user_id = u.id JOIN tbl_flat f ON r.flat_id = f.id JOIN tbl_tower tw ON f.tower_id = tw.id WHERE r.id = ? AND r.society_id = ?");
$stmt->bind_param('ii', $resident_id, $society_id); $stmt->execute(); $r = $stmt->get_result()->fetch_assoc(); $stmt->close();
if (!$r) { $_SESSION['flash_error'] = 'Not found.'; header('Location: residents.php'); exit; }

$stmt = $conn->prepare("SELECT id, month, year, total_amount, status, due_date, paid_at FROM tbl_maintenance_bill WHERE flat_id = ? AND society_id = ? ORDER BY year DESC, month DESC LIMIT 12");
$stmt->bind_param('ii', $r['flat_id'], $society_id); $stmt->execute(); $bills = $stmt->get_result()->fetch_all(MYSQLI_ASSOC); $stmt->close();

$total_paid = 0; $total_pending = 0;
foreach ($bills as $b) { if ($b['status'] === 'paid') $total_paid += $b['total_amount']; else $total_pending += $b['total_amount']; }

$stmt = $conn->prepare("SELECT id, name, relation, phone, age, created_at FROM tbl_family_member WHERE resident_id = ? ORDER BY created_at DESC");
$stmt->bind_param('i', $resident_id); $stmt->execute(); $family_members = $stmt->get_result()->fetch_all(MYSQLI_ASSOC); $stmt->close();

$stmt = $conn->prepare("SELECT id, vehicle_type, vehicle_number, model, color, created_at FROM tbl_vehicle WHERE resident_id = ? ORDER BY created_at DESC");
$stmt->bind_param('i', $resident_id); $stmt->execute(); $vehicles = $stmt->get_result()->fetch_all(MYSQLI_ASSOC); $stmt->close();

$stmt = $conn->prepare("SELECT id, name, species, breed, age_years, color, photo, registration_number, is_neutered, notes, created_at FROM tbl_pets WHERE resident_id = ? ORDER BY created_at ASC");
$stmt->bind_param('i', $resident_id); $stmt->execute(); $pets = $stmt->get_result()->fetch_all(MYSQLI_ASSOC); $stmt->close();

require_once 'includes/header.php';
require_once 'includes/sidebar.php';

$initials = strtoupper(substr($r['name'], 0, 1));
$sc = ['approved'=>'badge-status-approved','pending'=>'badge-status-pending','rejected'=>'badge-status-rejected'];
$tc = ['owner'=>'badge-type-owner','tenant'=>'badge-type-tenant','family'=>'badge-type-family'];

$vehicleIcons = ['car'=>'fa-car','scooter'=>'fa-motorcycle','bike'=>'fa-motorcycle','bicycle'=>'fa-bicycle','motorcycle'=>'fa-motorcycle'];
$petIcons = ['dog'=>'fa-dog','cat'=>'fa-cat','bird'=>'fa-dove','fish'=>'fa-fish','rabbit'=>'fa-paw'];
$activeTab = $_GET['tab'] ?? 'bills';
?>

<style>
/* ===== Layout ===== */
.rd-back-link {
    display: inline-flex;
    align-items: center;
    gap: 0.375rem;
    font-size: 0.875rem;
    color: #94a3b8;
    text-decoration: none;
    margin-bottom: 1rem;
    transition: color 0.15s ease;
}
.rd-back-link:hover { color: #475569; }
.rd-back-link i { font-size: 0.75rem; }

.rd-container {
    max-width: 56rem;
    margin: 0 auto;
}

/* ===== Profile Hero ===== */
.rd-hero {
    position: relative;
    border-radius: 1rem;
    background: linear-gradient(to bottom right, #1e293b, #1e293b, #0f172a);
    padding: 1.5rem;
    color: #fff;
    margin-bottom: 1.25rem;
    overflow: hidden;
    box-shadow: 0 10px 15px -3px rgba(15, 23, 42, 0.1);
}
@media (min-width: 640px) { .rd-hero { padding: 1.75rem; } }

.rd-hero-circle-1 {
    position: absolute;
    right: -2.5rem;
    top: -2.5rem;
    width: 13rem;
    height: 13rem;
    border-radius: 9999px;
    background: rgba(255, 255, 255, 0.04);
}
.rd-hero-circle-2 {
    position: absolute;
    right: 5rem;
    bottom: 0;
    width: 8rem;
    height: 8rem;
    border-radius: 9999px;
    background: rgba(255, 255, 255, 0.03);
}

.rd-hero-content {
    position: relative;
    display: flex;
    flex-direction: column;
    align-items: flex-start;
    gap: 1.25rem;
}
@media (min-width: 640px) {
    .rd-hero-content { flex-direction: row; align-items: center; }
}

.rd-avatar {
    width: 4rem;
    height: 4rem;
    border-radius: 1rem;
    background: rgba(255, 255, 255, 0.1);
    border: 1px solid rgba(255, 255, 255, 0.15);
    display: flex;
    align-items: center;
    justify-content: center;
    font-size: 1.5rem;
    font-weight: 700;
    flex-shrink: 0;
}
.rd-avatar-img {
    width: 4rem;
    height: 4rem;
    border-radius: 1rem;
    object-fit: cover;
    border: 1px solid rgba(255, 255, 255, 0.15);
    flex-shrink: 0;
}

.rd-hero-info { flex: 1; min-width: 0; }
.rd-hero-name { font-size: 1.125rem; font-weight: 700; letter-spacing: -0.01em; margin: 0; }

.rd-hero-meta {
    display: flex;
    flex-wrap: wrap;
    align-items: center;
    column-gap: 1rem;
    row-gap: 0.25rem;
    color: rgba(255, 255, 255, 0.5);
    font-size: 0.75rem;
    margin-top: 0.375rem;
}
.rd-hero-meta i { font-size: 10px; margin-right: 0.375rem; }

.rd-hero-badges { display: flex; flex-wrap: wrap; gap: 0.375rem; margin-top: 0.75rem; }

.rd-badge {
    padding: 0.25rem 0.625rem;
    border-radius: 0.5rem;
    font-size: 10px;
    font-weight: 700;
    text-transform: uppercase;
    letter-spacing: 0.05em;
}
.badge-status-approved { background: #10b981; color: #fff; }
.badge-status-pending { background: #f59e0b; color: #fff; }
.badge-status-rejected { background: #ef4444; color: #fff; }
.badge-status-default { background: #64748b; color: #fff; }
.rd-badge-type { background: rgba(255, 255, 255, 0.1); color: rgba(255, 255, 255, 0.8); }

.rd-edit-btn {
    align-self: flex-start;
    padding: 0.5rem 1rem;
    border-radius: 0.75rem;
    background: rgba(255, 255, 255, 0.1);
    border: 1px solid rgba(255, 255, 255, 0.1);
    color: #fff;
    font-size: 0.875rem;
    font-weight: 600;
    flex-shrink: 0;
    cursor: pointer;
    transition: background 0.15s ease;
}
@media (min-width: 640px) { .rd-edit-btn { align-self: center; } }
.rd-edit-btn:hover { background: rgba(255, 255, 255, 0.2); }
.rd-edit-btn i { margin-right: 0.375rem; }

/* Quick stats strip */
.rd-stats-grid {
    position: relative;
    display: grid;
    grid-template-columns: repeat(2, 1fr);
    gap: 1px;
    margin-top: 1.5rem;
    border-radius: 0.75rem;
    overflow: hidden;
    background: rgba(255, 255, 255, 0.1);
}
@media (min-width: 640px) { .rd-stats-grid { grid-template-columns: repeat(5, 1fr); } }

.rd-stat-cell { background: rgba(15, 23, 42, 0.4); padding: 0.75rem 1rem; }
.rd-stat-label {
    font-size: 10px;
    font-weight: 600;
    color: rgba(255, 255, 255, 0.4);
    text-transform: uppercase;
    letter-spacing: 0.05em;
}
.rd-stat-value { font-size: 1rem; font-weight: 700; margin-top: 0.125rem; color: #fff; }
.rd-stat-value-emerald { color: #34d399; }
.rd-stat-value-amber { color: #fbbf24; }

/* ===== Tabs ===== */
.rd-tabs {
    display: inline-flex;
    padding: 0.25rem;
    border-radius: 0.75rem;
    background: #f1f5f9;
    margin-bottom: 1rem;
    gap: 0.25rem;
    flex-wrap: wrap;
}

.rd-tab-link {
    padding: 0.5rem 1rem;
    border-radius: 0.5rem;
    font-size: 0.75rem;
    font-weight: 600;
    text-decoration: none;
    color: #64748b;
    transition: all 0.15s ease;
}
.rd-tab-link:hover { color: #334155; }
.rd-tab-link.active { background: #fff; color: #1e293b; box-shadow: 0 1px 2px 0 rgba(0,0,0,0.05); }
.rd-tab-link i { margin-right: 0.375rem; }
.rd-tab-link.active i { color: #9333ea; }
.rd-tab-count { margin-left: 0.25rem; color: #94a3b8; }

/* ===== Content card ===== */
.rd-content-card {
    background: #fff;
    border-radius: 1rem;
    border: 1px solid #f1f5f9;
    box-shadow: 0 1px 2px 0 rgba(0,0,0,0.05);
    overflow: hidden;
}

.rd-section-header {
    display: flex;
    align-items: center;
    justify-content: space-between;
    padding: 1rem 1.5rem;
    border-bottom: 1px solid #f1f5f9;
}
.rd-section-title { font-size: 0.875rem; font-weight: 700; color: #1e293b; margin: 0; }
.rd-section-title i { color: #cbd5e1; margin-right: 0.5rem; }

.rd-add-btn {
    display: inline-flex;
    align-items: center;
    gap: 0.375rem;
    padding: 0.5rem 0.875rem;
    border-radius: 0.5rem;
    color: #fff;
    font-size: 0.75rem;
    font-weight: 600;
    border: none;
    cursor: pointer;
    box-shadow: 0 1px 2px 0 rgba(0,0,0,0.05);
    transition: background 0.15s ease;
    text-decoration: none;
}
.rd-add-btn-brand { background: #22c55e; }
.rd-add-btn-brand:hover { background: #16a34a; }
.rd-add-btn-purple { background: #9333ea; }
.rd-add-btn-purple:hover { background: #7e22ce; }
.rd-add-btn-indigo { background: #4f46e5; }
.rd-add-btn-indigo:hover { background: #4338ca; }
.rd-add-btn-orange { background: #f97316; }
.rd-add-btn-orange:hover { background: #ea580c; }

/* Empty state */
.rd-empty-state { text-align: center; padding: 4rem 0; color: #94a3b8; }
.rd-empty-icon { font-size: 1.875rem; margin-bottom: 0.75rem; display: block; opacity: 0.2; }
.rd-empty-title { font-size: 0.875rem; font-weight: 500; color: #64748b; margin: 0; }
.rd-empty-desc { font-size: 0.75rem; color: #94a3b8; margin-top: 0.25rem; margin-bottom: 1rem; }

/* Table */
.rd-table-wrap { overflow-x: auto; }
.rd-table { width: 100%; border-collapse: collapse; }
.rd-table thead tr { background: rgba(248, 250, 252, 0.6); }
.rd-table th {
    text-align: left;
    font-size: 11px;
    font-weight: 600;
    color: #94a3b8;
    text-transform: uppercase;
    letter-spacing: 0.05em;
    padding: 0.75rem 0.75rem;
}
.rd-table th:first-child { padding-left: 1.5rem; }
.rd-table td { padding: 0.875rem 0.75rem; }
.rd-table td:first-child { padding-left: 1.5rem; }
.rd-table tbody tr { border-top: 1px solid #f8fafc; transition: background 0.15s ease; }
.rd-table tbody tr:hover { background: rgba(248, 250, 252, 0.6); }

/* Bills */
.rd-cell-month { font-size: 0.875rem; font-weight: 600; color: #334155; }
.rd-cell-amount { font-size: 0.875rem; font-weight: 700; color: #1e293b; }
.rd-cell-muted { font-size: 0.75rem; color: #94a3b8; }

.rd-status-pill {
    display: inline-flex;
    align-items: center;
    gap: 0.375rem;
    padding: 0.25rem 0.625rem;
    border-radius: 9999px;
    font-size: 0.75rem;
    font-weight: 600;
}
.rd-status-dot { width: 0.375rem; height: 0.375rem; border-radius: 9999px; }

.status-pill-paid { background: #ecfdf5; color: #047857; }
.status-pill-paid .rd-status-dot { background: #10b981; }
.status-pill-pending { background: #fffbeb; color: #b45309; }
.status-pill-pending .rd-status-dot { background: #f59e0b; }
.status-pill-overdue { background: #fef2f2; color: #b91c1c; }
.status-pill-overdue .rd-status-dot { background: #ef4444; }
.status-pill-default { background: #f1f5f9; color: #64748b; }
.status-pill-default .rd-status-dot { background: #94a3b8; }

/* Family */
.rd-person-cell { display: flex; align-items: center; gap: 0.75rem; }
.rd-family-avatar {
    width: 2rem;
    height: 2rem;
    border-radius: 9999px;
    background: #faf5ff;
    color: #9333ea;
    display: flex;
    align-items: center;
    justify-content: center;
    font-size: 0.75rem;
    font-weight: 700;
    flex-shrink: 0;
}
.rd-person-name { font-size: 0.875rem; font-weight: 600; color: #334155; }
.rd-relation-badge {
    display: inline-flex;
    align-items: center;
    padding: 0.25rem 0.625rem;
    border-radius: 9999px;
    font-size: 0.75rem;
    font-weight: 600;
    background: #faf5ff;
    color: #7e22ce;
}

/* Vehicles */
.rd-vehicle-icon-box {
    width: 2rem;
    height: 2rem;
    border-radius: 0.5rem;
    background: #faf5ff;
    color: #9333ea;
    display: flex;
    align-items: center;
    justify-content: center;
    flex-shrink: 0;
}
.rd-vehicle-icon-box i { font-size: 0.75rem; }
.rd-vehicle-number {
    display: inline-block;
    padding: 0.25rem 0.5rem;
    border-radius: 0.375rem;
    background: #f1f5f9;
    font-size: 0.75rem;
    font-family: 'Space Mono', monospace;
    font-weight: 700;
    color: #334155;
    letter-spacing: 0.05em;
}

/* Pets */
.rd-pet-icon-box {
    width: 2rem;
    height: 2rem;
    border-radius: 9999px;
    background: #fff7ed;
    color: #f97316;
    display: flex;
    align-items: center;
    justify-content: center;
    flex-shrink: 0;
}
.rd-pet-icon-box i { font-size: 0.75rem; }
.rd-pet-species-badge {
    display: inline-flex;
    align-items: center;
    padding: 0.25rem 0.625rem;
    border-radius: 9999px;
    font-size: 0.75rem;
    font-weight: 600;
}
.rd-pet-breed { font-size: 0.75rem; color: #94a3b8; margin-left: 0.375rem; }

.rd-neutered-yes { display: inline-flex; align-items: center; gap: 0.25rem; font-size: 0.75rem; font-weight: 600; color: #047857; }
.rd-neutered-yes i { color: #10b981; }
.rd-neutered-no { display: inline-flex; align-items: center; gap: 0.25rem; font-size: 0.75rem; font-weight: 600; color: #94a3b8; }

.rd-pet-notes-row td {
    padding: 0 1.5rem 0.75rem 1.5rem;
    margin-top: -0.5rem;
    font-size: 0.75rem;
    color: #94a3b8;
    font-style: italic;
    border-top: none;
}
.rd-pet-notes-row td i { margin-right: 0.25rem; }

/* ===== Modals ===== */
.rd-modal-overlay {
    position: fixed;
    inset: 0;
    z-index: 9999;
    display: flex;
    align-items: center;
    justify-content: center;
}
.rd-modal-overlay.hidden { display: none; }

.rd-modal-backdrop {
    position: absolute;
    inset: 0;
    background: rgba(15, 23, 42, 0.5);
    backdrop-filter: blur(4px);
}

.rd-modal-box {
    position: relative;
    background: #fff;
    border-radius: 1rem;
    box-shadow: 0 25px 50px -12px rgba(0,0,0,0.25);
    width: 100%;
    max-width: 28rem;
    margin: 0 1rem;
    overflow: hidden;
}
.rd-modal-box.scrollable { max-height: 90vh; overflow-y: auto; }

.rd-modal-header {
    padding: 1rem 1.5rem;
    color: #fff;
    display: flex;
    align-items: center;
    justify-content: space-between;
}
.rd-modal-header.sticky { position: sticky; top: 0; }
.rd-modal-header-slate { background: linear-gradient(to right, #1e293b, #0f172a); }
.rd-modal-header-purple { background: linear-gradient(to right, #9333ea, #7e22ce); }
.rd-modal-header-indigo { background: linear-gradient(to right, #4f46e5, #4338ca); }
.rd-modal-header-orange { background: linear-gradient(to right, #f97316, #ea580c); }

.rd-modal-title { font-size: 0.875rem; font-weight: 700; margin: 0; }
.rd-modal-title i { margin-right: 0.5rem; }
.rd-modal-close {
    background: none;
    border: none;
    color: rgba(255, 255, 255, 0.5);
    cursor: pointer;
    font-size: 1rem;
    line-height: 1;
}
.rd-modal-close:hover { color: #fff; }

.rd-modal-form { padding: 1.5rem; display: flex; flex-direction: column; gap: 1rem; }

.rd-form-row { display: grid; grid-template-columns: repeat(2, 1fr); gap: 0.75rem; }

.rd-form-label { display: block; font-size: 0.75rem; font-weight: 600; color: #64748b; margin-bottom: 0.25rem; }
.rd-form-label .optional { font-weight: 400; color: #94a3b8; }

.rd-form-input,
.rd-form-select,
.rd-form-textarea {
    width: 100%;
    border: 1px solid #e2e8f0;
    border-radius: 0.75rem;
    padding: 0.625rem 0.875rem;
    font-size: 0.875rem;
    outline: none;
    font-family: inherit;
    color: #1e293b;
    background: #fff;
}
.rd-form-select { padding: 0.625rem 0.75rem; }
.rd-form-textarea { resize: none; }
.rd-form-input:focus,
.rd-form-select:focus,
.rd-form-textarea:focus {
    border-color: #9333ea;
    box-shadow: 0 0 0 3px rgba(147, 51, 234, 0.15);
}
.rd-form-input.uppercase { text-transform: uppercase; }

.rd-checkbox-label { display: flex; align-items: center; gap: 0.5rem; cursor: pointer; user-select: none; }
.rd-checkbox-label input[type="checkbox"] {
    width: 1rem;
    height: 1rem;
    border-radius: 0.25rem;
    border: 1px solid #cbd5e1;
}
.rd-checkbox-label span { font-size: 0.75rem; font-weight: 600; color: #475569; }

.rd-modal-actions { display: flex; gap: 0.5rem; padding-top: 0.5rem; }
.rd-btn-cancel {
    flex: 1;
    padding: 0.625rem 0;
    border-radius: 0.75rem;
    border: 1px solid #e2e8f0;
    background: #fff;
    font-size: 0.875rem;
    font-weight: 600;
    color: #475569;
    cursor: pointer;
}
.rd-btn-cancel:hover { background: #f8fafc; }

.rd-btn-submit {
    flex: 1;
    padding: 0.625rem 0;
    border-radius: 0.75rem;
    border: none;
    color: #fff;
    font-size: 0.875rem;
    font-weight: 600;
    cursor: pointer;
}
.rd-btn-submit i { margin-right: 0.375rem; }
.rd-btn-submit-brand { background: #22c55e; }
.rd-btn-submit-brand:hover { background: #16a34a; }
.rd-btn-submit-purple { background: #9333ea; }
.rd-btn-submit-purple:hover { background: #7e22ce; }
.rd-btn-submit-indigo { background: #4f46e5; }
.rd-btn-submit-indigo:hover { background: #4338ca; }
.rd-btn-submit-orange { background: #f97316; }
.rd-btn-submit-orange:hover { background: #ea580c; }
/* Dog */
.pet-dog{
    background:#DBEAFE;
    color:#2563EB;
}

/* Cat */
.pet-cat{
    background:#FCE7F3;
    color:#DB2777;
}

/* Bird */
.pet-bird{
    background:#FEF3C7;
    color:#D97706;
}

/* Fish */
.pet-fish{
    background:#CFFAFE;
    color:#0891B2;
}

/* Rabbit */
.pet-rabbit{
    background:#ECFCCB;
    color:#65A30D;
}

/* Other */
.pet-other{
    background:#EDE9FE;
    color:#7C3AED;
}
.avatar-modal{
    display:none;
    position:fixed;
    inset:0;
    background:rgba(0,0,0,.85);
    z-index:99999;
    justify-content:center;
    align-items:center;
}
.avatar-preview{
    max-width:90%;
    max-height:90%;
    border-radius:12px;
}
.avatar-close{
    position:absolute;
    top:20px;
    right:35px;
    color:#fff;
    font-size:45px;
    font-weight:bold;
    cursor:pointer;
}
</style>

<!-- Back -->
<a href="residents.php" class="rd-back-link">
    <i class="fa-solid fa-arrow-left"></i>Back to Residents
</a>

<div class="rd-container">

    <!-- Profile Hero -->
    <div class="rd-hero">
        <div class="rd-hero-circle-1"></div>
        <div class="rd-hero-circle-2"></div>

        <div class="rd-hero-content">
<?php if (!empty($r['avatar'])): ?>
    <img src="/community/<?php echo htmlspecialchars($r['avatar']); ?>"
         class="rd-avatar-img"
         style="cursor:pointer"
         onclick="openAvatar('/community/<?php echo htmlspecialchars($r['avatar']); ?>')">
<?php else: ?>
    <div class="rd-avatar">
        <?php echo $initials; ?>
    </div>
<?php endif; ?>
            <div class="rd-hero-info">
                <h2 class="rd-hero-name"><?php echo htmlspecialchars($r['name']); ?></h2>
                <div class="rd-hero-meta">
                    <span><i class="fa-solid fa-phone"></i><?php echo htmlspecialchars($r['phone']); ?></span>
                    <?php if ($r['email']): ?><span><i class="fa-solid fa-envelope"></i><?php echo htmlspecialchars($r['email']); ?></span><?php endif; ?>
                    <span><i class="fa-solid fa-building"></i><?php echo htmlspecialchars($r['tower_name'] . ' · ' . $r['flat_number']); ?></span>
                </div>
                <div class="rd-hero-badges">
                    <span class="rd-badge <?php echo $sc[$r['status']] ?? 'badge-status-default'; ?>"><?php echo ucfirst($r['status']); ?></span>
                    <span class="rd-badge rd-badge-type"><?php echo ucfirst($r['resident_type']); ?></span>
                </div>
            </div>
            <button onclick="document.getElementById('editModal').classList.remove('hidden')" class="rd-edit-btn">
                <i class="fa-solid fa-pen-to-square"></i>Edit
            </button>
        </div>

        <!-- Quick stats strip -->
        <div class="rd-stats-grid">
            <div class="rd-stat-cell">
                <div class="rd-stat-label">Paid</div>
                <div class="rd-stat-value rd-stat-value-emerald">₹<?php echo number_format($total_paid); ?></div>
            </div>
            <div class="rd-stat-cell">
                <div class="rd-stat-label">Pending</div>
                <div class="rd-stat-value rd-stat-value-amber">₹<?php echo number_format($total_pending); ?></div>
            </div>
            <div class="rd-stat-cell">
                <div class="rd-stat-label">Family</div>
                <div class="rd-stat-value"><?php echo count($family_members); ?></div>
            </div>
            <div class="rd-stat-cell">
                <div class="rd-stat-label">Vehicles</div>
                <div class="rd-stat-value"><?php echo count($vehicles); ?></div>
            </div>
            <div class="rd-stat-cell">
                <div class="rd-stat-label">Pets</div>
                <div class="rd-stat-value"><?php echo count($pets); ?></div>
            </div>
        </div>
    </div>

    <!-- Segmented Tabs -->
    <div class="rd-tabs">
        <?php
        $tabItems = [
            ['bills', 'Bills', count($bills), 'fa-receipt'],
            ['family', 'Family Members', count($family_members), 'fa-people-roof'],
            ['vehicles', 'Vehicles', count($vehicles), 'fa-car'],
            ['pets', 'Pets', count($pets), 'fa-paw'],
        ];
        foreach ($tabItems as $t):
            $isActive = $activeTab === $t[0];
        ?>
        <a href="?id=<?php echo $resident_id; ?>&tab=<?php echo $t[0]; ?>" class="rd-tab-link<?php echo $isActive ? ' active' : ''; ?>">
            <i class="fa-solid <?php echo $t[3]; ?>"></i><?php echo $t[1]; ?>
            <span class="rd-tab-count">(<?php echo $t[2]; ?>)</span>
        </a>
        <?php endforeach; ?>
    </div>

    <!-- Content Card -->
    <div class="rd-content-card">

    <?php if ($activeTab === 'bills'): ?>
        <div class="rd-section-header">
            <h3 class="rd-section-title"><i class="fa-solid fa-receipt"></i>Maintenance Bills</h3>
        </div>
        <?php if (empty($bills)): ?>
            <div class="rd-empty-state">
                <i class="fa-solid fa-receipt rd-empty-icon"></i>
                <p class="rd-empty-title">No bills yet</p>
                <p class="rd-empty-desc">Bills raised for this flat will appear here.</p>
            </div>
        <?php else: ?>
        <div class="rd-table-wrap">
            <table class="rd-table">
                <thead><tr>
                    <th>Month</th>
                    <th>Amount</th>
                    <th>Due</th>
                    <th>Status</th>
                    <th>Paid On</th>
                </tr></thead>
                <tbody>
                <?php foreach ($bills as $b):
                    $bsc = ['paid'=>'status-pill-paid','pending'=>'status-pill-pending','overdue'=>'status-pill-overdue'];
                    $bs = $bsc[$b['status']] ?? 'status-pill-default';
                ?>
                    <tr>
                        <td class="rd-cell-month"><?php echo date('M Y', mktime(0,0,0,$b['month'],1,$b['year'])); ?></td>
                        <td class="rd-cell-amount">₹<?php echo number_format($b['total_amount'],2); ?></td>
                        <td class="rd-cell-muted"><?php echo $b['due_date'] ? formatDate($b['due_date']) : '-'; ?></td>
                        <td><span class="rd-status-pill <?php echo $bs; ?>"><span class="rd-status-dot"></span><?php echo ucfirst($b['status']); ?></span></td>
                        <td class="rd-cell-muted"><?php echo $b['paid_at'] ? formatDate($b['paid_at']) : '-'; ?></td>
                    </tr>
                <?php endforeach; ?>
                </tbody>
            </table>
        </div>
        <?php endif; ?>

    <?php elseif ($activeTab === 'family'): ?>
        <div class="rd-section-header">
            <h3 class="rd-section-title"><i class="fa-solid fa-people-roof"></i>Family Members</h3>
            <button type="button" onclick="document.getElementById('addFamilyModal').classList.remove('hidden')" class="rd-add-btn rd-add-btn-purple">
                <i class="fa-solid fa-plus"></i>Add Family Member
            </button>
        </div>
        <?php if (empty($family_members)): ?>
            <div class="rd-empty-state">
                <i class="fa-solid fa-people-roof rd-empty-icon"></i>
                <p class="rd-empty-title">No family members added</p>
                <p class="rd-empty-desc">Add family members living in this flat.</p>
                <button type="button" onclick="document.getElementById('addFamilyModal').classList.remove('hidden')" class="rd-add-btn rd-add-btn-purple">
                    <i class="fa-solid fa-plus"></i>Add Family Member
                </button>
            </div>
        <?php else: ?>
        <div class="rd-table-wrap">
            <table class="rd-table">
                <thead><tr>
                    <th>Name</th>
                    <th>Relation</th>
                    <th>Phone</th>
                    <th>Age</th>
                    <th>Added On</th>
                </tr></thead>
                <tbody>
                <?php foreach ($family_members as $f): ?>
                    <tr>
                        <td>
                            <div class="rd-person-cell">
                                <div class="rd-family-avatar"><?php echo strtoupper(substr($f['name'],0,1)); ?></div>
                                <span class="rd-person-name"><?php echo htmlspecialchars($f['name']); ?></span>
                            </div>
                        </td>
                        <td><span class="rd-relation-badge"><?php echo htmlspecialchars(ucfirst($f['relation'])); ?></span></td>
                        <td class="rd-cell-muted" style="color:#64748b;font-size:0.875rem;"><?php echo htmlspecialchars($f['phone'] ?: '-'); ?></td>
                        <td class="rd-cell-muted" style="color:#64748b;font-size:0.875rem;"><?php echo htmlspecialchars($f['age'] ?: '-'); ?></td>
                        <td class="rd-cell-muted"><?php echo formatDate($f['created_at']); ?></td>
                    </tr>
                <?php endforeach; ?>
                </tbody>
            </table>
        </div>
        <?php endif; ?>

    <?php elseif ($activeTab === 'vehicles'): ?>
        <div class="rd-section-header">
            <h3 class="rd-section-title"><i class="fa-solid fa-car"></i>Vehicles</h3>
            <button type="button" onclick="document.getElementById('addVehicleModal').classList.remove('hidden')" class="rd-add-btn rd-add-btn-purple">
                <i class="fa-solid fa-plus"></i>Add Vehicle
            </button>
        </div>
        <?php if (empty($vehicles)): ?>
            <div class="rd-empty-state">
                <i class="fa-solid fa-car rd-empty-icon"></i>
                <p class="rd-empty-title">No vehicles added</p>
                <p class="rd-empty-desc">Register vehicles owned by this resident.</p>
                <button type="button" onclick="document.getElementById('addVehicleModal').classList.remove('hidden')" class="rd-add-btn rd-add-btn-purple">
                    <i class="fa-solid fa-plus"></i>Add Vehicle
                </button>
            </div>
        <?php else: ?>
        <div class="rd-table-wrap">
            <table class="rd-table">
                <thead><tr>
                    <th>Type</th>
                    <th>Number</th>
                    <th>Model</th>
                    <th>Color</th>
                    <th>Added On</th>
                </tr></thead>
                <tbody>
                <?php foreach ($vehicles as $v):
                    $vIcon = $vehicleIcons[strtolower($v['vehicle_type'])] ?? 'fa-car-side';
                ?>
                    <tr>
                        <td>
                            <div class="rd-person-cell">
                                <div class="rd-vehicle-icon-box"><i class="fa-solid <?php echo $vIcon; ?>"></i></div>
                                <span class="rd-person-name"><?php echo htmlspecialchars(ucfirst($v['vehicle_type'])); ?></span>
                            </div>
                        </td>
                        <td>
                            <span class="rd-vehicle-number"><?php echo htmlspecialchars(strtoupper($v['vehicle_number'])); ?></span>
                        </td>
                        <td class="rd-cell-muted" style="color:#64748b;font-size:0.875rem;"><?php echo htmlspecialchars($v['model'] ?: '-'); ?></td>
                        <td class="rd-cell-muted" style="color:#64748b;font-size:0.875rem;"><?php echo htmlspecialchars(ucfirst($v['color'] ?: '-')); ?></td>
                        <td class="rd-cell-muted"><?php echo formatDate($v['created_at']); ?></td>
                    </tr>
                <?php endforeach; ?>
                </tbody>
            </table>
        </div>
        <?php endif; ?>

    <?php elseif ($activeTab === 'pets'): ?>
        <div class="rd-section-header">
            <h3 class="rd-section-title"><i class="fa-solid fa-paw"></i>Pets</h3>
            <button type="button" onclick="document.getElementById('addPetModal').classList.remove('hidden')" class="rd-add-btn rd-add-btn-purple">
                <i class="fa-solid fa-plus"></i>Add Pet
            </button>
        </div>
        <?php if (empty($pets)): ?>
            <div class="rd-empty-state">
                <i class="fa-solid fa-paw rd-empty-icon"></i>
                <p class="rd-empty-title">No pets added</p>
                <p class="rd-empty-desc">Register pets living in this flat.</p>
                <button type="button" onclick="document.getElementById('addPetModal').classList.remove('hidden')" class="rd-add-btn rd-add-btn-purple">
                    <i class="fa-solid fa-plus"></i>Add Pet
                </button>
            </div>
        <?php else: ?>
        <div class="rd-table-wrap">
            <table class="rd-table">
                <thead><tr>
                    <th>Name</th>
                    <th>Species / Breed</th>
                    <th>Age</th>
                    <th>Color</th>
                    <th>Neutered</th>
                    <th>Added On</th>
                </tr></thead>
                <tbody>
                <?php foreach ($pets as $p):
                    $pIcon = $petIcons[strtolower($p['species'])] ?? 'fa-paw';

$petClass = [
    'dog'    => 'pet-dog',
    'cat'    => 'pet-cat',
    'bird'   => 'pet-bird',
    'fish'   => 'pet-fish',
    'rabbit' => 'pet-rabbit',
    'other'  => 'pet-other'
];

$class = $petClass[strtolower($p['species'])] ?? 'pet-other';
                ?>
                    <tr>
                        <td>
                            <div class="rd-person-cell">
                              <?php if (!empty($p['photo'])): ?>
    <a href="<?php echo htmlspecialchars($p['photo']); ?>" target="_blank" class="no-underline">
        <img src="<?php echo htmlspecialchars($p['photo']); ?>"
             class="w-8 h-8 rounded-full object-cover border border-slate-200 hover:scale-110 transition cursor-pointer"
             style="width:2rem;height:2rem;"
             alt="Pet Image"
             onerror="this.onerror=null; this.closest('a').style.display='none'; this.closest('a').nextElementSibling.style.display='flex';">
    </a>
    <div class="rd-pet-icon-box <?php echo $class; ?>" style="display:none;">
        <i class="fa-solid <?php echo $pIcon; ?>"></i>
    </div>
<?php else: ?>
    <div class="rd-pet-icon-box <?php echo $class; ?>">
        <i class="fa-solid <?php echo $pIcon; ?>"></i>
    </div>
<?php endif; ?>
                                <span class="rd-person-name"><?php echo htmlspecialchars($p['name']); ?></span>
                            </div>
                        </td>
                        <td>
                            <span class="rd-pet-species-badge <?php echo $class; ?>">
    <?php echo htmlspecialchars(ucfirst($p['species'])); ?>
</span>
                            <?php if ($p['breed'] && strtolower($p['breed']) !== strtolower($p['species'])): ?>
                                <span class="rd-pet-breed"><?php echo htmlspecialchars(ucfirst($p['breed'])); ?></span>
                            <?php endif; ?>
                        </td>
                        <td class="rd-cell-muted" style="color:#64748b;font-size:0.875rem;"><?php echo $p['age_years'] ? htmlspecialchars($p['age_years']) . ' yr' : '-'; ?></td>
                        <td class="rd-cell-muted" style="color:#64748b;font-size:0.875rem;"><?php echo htmlspecialchars(ucfirst($p['color'] ?: '-')); ?></td>
                        <td>
                            <?php if ($p['is_neutered']): ?>
                                <span class="rd-neutered-yes"><i class="fa-solid fa-circle-check"></i>Yes</span>
                            <?php else: ?>
                                <span class="rd-neutered-no"><i class="fa-solid fa-circle-xmark"></i>No</span>
                            <?php endif; ?>
                        </td>
                        <td class="rd-cell-muted"><?php echo formatDate($p['created_at']); ?></td>
                    </tr>
                    <?php if (!empty($p['notes'])): ?>
                    <tr class="rd-pet-notes-row">
                        <td colspan="6"><i class="fa-solid fa-note-sticky"></i><?php echo htmlspecialchars($p['notes']); ?></td>
                    </tr>
                    <?php endif; ?>
                <?php endforeach; ?>
                </tbody>
            </table>
        </div>
        <?php endif; ?>
    <?php endif; ?>
    </div>
</div>

<!-- Edit Modal -->
<div id="editModal" class="rd-modal-overlay hidden">
    <div class="rd-modal-backdrop" onclick="this.parentElement.classList.add('hidden')"></div>
    <div class="rd-modal-box">
        <div class="rd-modal-header rd-modal-header-slate">
            <h3 class="rd-modal-title"><i class="fa-solid fa-pen-to-square"></i>Edit Resident</h3>
            <button onclick="this.closest('#editModal').classList.add('hidden')" class="rd-modal-close"><i class="fa-solid fa-xmark"></i></button>
        </div>
<form method="POST" enctype="multipart/form-data" class="rd-modal-form">
            <input type="hidden" name="action" value="update">
            <div>
                <label class="rd-form-label">Name</label>
                <input type="text" name="name" value="<?php echo htmlspecialchars($r['name']); ?>" required class="rd-form-input">
            </div>
            <div>
                <label class="rd-form-label">Email</label>
                <input type="email" name="email" value="<?php echo htmlspecialchars($r['email'] ?? ''); ?>" class="rd-form-input">
            </div>
            <div class="rd-form-row">
                <div>
                    <label class="rd-form-label">Type</label>
                    <select name="resident_type" class="rd-form-select">
                        <option value="owner" <?php echo $r['resident_type']==='owner'?'selected':''; ?>>Owner</option>
                        <option value="tenant" <?php echo $r['resident_type']==='tenant'?'selected':''; ?>>Tenant</option>
                        <option value="family" <?php echo $r['resident_type']==='family'?'selected':''; ?>>Family</option>
                    </select>
                </div>
                <div>
                    <label class="rd-form-label">Status</label>
                    <select name="status" class="rd-form-select">
                        <option value="approved" <?php echo $r['status']==='approved'?'selected':''; ?>>Approved</option>
                        <option value="pending" <?php echo $r['status']==='pending'?'selected':''; ?>>Pending</option>
                        <option value="rejected" <?php echo $r['status']==='rejected'?'selected':''; ?>>Rejected</option>
                    </select>
                </div>
            </div>
            <div class="rd-modal-actions">
                <button type="button" onclick="this.closest('#editModal').classList.add('hidden')" class="rd-btn-cancel">Cancel</button>
                <button type="submit" class="rd-btn-submit rd-btn-submit-brand"><i class="fa-solid fa-save"></i>Save</button>
            </div>
        </form>
    </div>
</div>

<!-- Add Family Member Modal -->
<div id="addFamilyModal" class="rd-modal-overlay hidden">
    <div class="rd-modal-backdrop" onclick="this.parentElement.classList.add('hidden')"></div>
    <div class="rd-modal-box">
        <div class="rd-modal-header rd-modal-header-purple">
            <h3 class="rd-modal-title"><i class="fa-solid fa-people-roof"></i>Add Family Member</h3>
            <button onclick="this.closest('#addFamilyModal').classList.add('hidden')" class="rd-modal-close"><i class="fa-solid fa-xmark"></i></button>
        </div>
        <form method="POST" class="rd-modal-form">
            <input type="hidden" name="action" value="add_family">
            <div>
                <label class="rd-form-label">Name</label>
                <input type="text" name="name" required placeholder="Enter full name" class="rd-form-input">
            </div>
            <div class="rd-form-row">
                <div>
                    <label class="rd-form-label">Relation</label>
                    <input type="text" name="relation" required placeholder="e.g. Sister, Child" class="rd-form-input">
                </div>
                <div>
                    <label class="rd-form-label">Age</label>
                    <input type="number" name="age" min="0" max="120" placeholder="Age" class="rd-form-input">
                </div>
            </div>
            <div>
                <label class="rd-form-label">Phone</label>
<input type="text"
       name="phone"
       maxlength="10"
       pattern="[0-9]{10}"
       oninput="this.value=this.value.replace(/[^0-9]/g,'').slice(0,10)"
       placeholder="Enter 10-digit phone number"
       class="rd-form-input">
            </div>
            <div class="rd-modal-actions">
                <button type="button" onclick="this.closest('#addFamilyModal').classList.add('hidden')" class="rd-btn-cancel">Cancel</button>
                <button type="submit" class="rd-btn-submit rd-btn-submit-purple"><i class="fa-solid fa-plus"></i>Add</button>
            </div>
        </form>
    </div>
</div>

<!-- Add Vehicle Modal -->
<div id="addVehicleModal" class="rd-modal-overlay hidden">
    <div class="rd-modal-backdrop" onclick="this.parentElement.classList.add('hidden')"></div>
    <div class="rd-modal-box">
        <div class="rd-modal-header rd-modal-header-purple">
            <h3 class="rd-modal-title"><i class="fa-solid fa-car"></i>Add Vehicle</h3>
            <button onclick="this.closest('#addVehicleModal').classList.add('hidden')" class="rd-modal-close"><i class="fa-solid fa-xmark"></i></button>
        </div>
        <form method="POST" class="rd-modal-form">
            <input type="hidden" name="action" value="add_vehicle">
            <div class="rd-form-row">
                <div>
                    <label class="rd-form-label">Vehicle Type</label>
                    <select name="vehicle_type" required class="rd-form-select">
                        <option value="">Select</option>
                        <option value="car">Car</option>
                        <option value="scooter">Scooter</option>
                        <option value="bike">Bike</option>
                        <option value="bicycle">Bicycle</option>
                    </select>
                </div>
                <div>
                    <label class="rd-form-label">Number</label>
                    <input type="text" name="vehicle_number" required placeholder="e.g. MH12AB1234" class="rd-form-input uppercase">
                </div>
            </div>
            <div class="rd-form-row">
                <div>
                    <label class="rd-form-label">Model</label>
                    <input type="text" name="model" placeholder="e.g. Honda" class="rd-form-input">
                </div>
                <div>
                    <label class="rd-form-label">Color</label>
                    <input type="text" name="color" placeholder="e.g. Black" class="rd-form-input">
                </div>
            </div>
            <div class="rd-modal-actions">
                <button type="button" onclick="this.closest('#addVehicleModal').classList.add('hidden')" class="rd-btn-cancel">Cancel</button>
                <button type="submit" class="rd-btn-submit rd-btn-submit-purple"><i class="fa-solid fa-plus"></i>Add</button>
            </div>
        </form>
    </div>
</div>

<!-- Add Pet Modal -->
<div id="addPetModal" class="rd-modal-overlay hidden">
    <div class="rd-modal-backdrop" onclick="this.parentElement.classList.add('hidden')"></div>
    <div class="rd-modal-box scrollable">
        <div class="rd-modal-header rd-modal-header-purple sticky">
            <h3 class="rd-modal-title"><i class="fa-solid fa-paw"></i>Add Pet</h3>
            <button onclick="this.closest('#addPetModal').classList.add('hidden')" class="rd-modal-close"><i class="fa-solid fa-xmark"></i></button>
        </div>
<form method="POST" enctype="multipart/form-data" class="rd-modal-form">
    <input type="hidden" name="action" value="add_pet">
            <div>
                <label class="rd-form-label">Pet Name</label>
                <input type="text" name="name" required placeholder="Enter pet's name" class="rd-form-input">
            </div>
            <div class="rd-form-row">
                <div>
                    <label class="rd-form-label">Species</label>
                    <select name="species" required class="rd-form-select">
                        <option value="">Select</option>
                        <option value="dog">Dog</option>
                        <option value="cat">Cat</option>
                        <option value="bird">Bird</option>
                        <option value="fish">Fish</option>
                        <option value="rabbit">Rabbit</option>
                        <option value="other">Other</option>
                    </select>
                </div>
                <div>
                    <label class="rd-form-label">Breed</label>
                    <input type="text" name="breed" placeholder="e.g. Labrador" class="rd-form-input">
                </div>
            </div>
            <div class="rd-form-row">
                <div>
                    <label class="rd-form-label">Age (years)</label>
                    <input type="number" name="age_years" min="0" max="40" placeholder="Age" class="rd-form-input">
                </div>
                <div>
                    <label class="rd-form-label">Color</label>
                    <input type="text" name="color" placeholder="e.g. Brown" class="rd-form-input">
                </div>
            </div>
           
           <div>
    <label class="rd-form-label">Pet Photo <span class="optional">(optional)</span></label>
    <input type="file"
           name="photo"
           accept="image/*"
           class="rd-form-input">
</div>

<div>
    <label class="rd-form-label">Notes <span class="optional">(optional)</span></label>
    <textarea name="notes" rows="2" placeholder="Any additional notes" class="rd-form-textarea"></textarea>
</div>
            <label class="rd-checkbox-label">
                <input type="checkbox" name="is_neutered" value="1">
                <span>Neutered / Spayed</span>
            </label>
            <div class="rd-modal-actions">
                <button type="button" onclick="this.closest('#addPetModal').classList.add('hidden')" class="rd-btn-cancel">Cancel</button>
                <button type="submit" class="rd-btn-submit rd-btn-submit-purple"><i class="fa-solid fa-plus"></i>Add</button>
            </div>
        </form>
    </div>
</div>
<div id="avatarModal" class="avatar-modal">
    <span class="avatar-close" onclick="closeAvatar()">&times;</span>

    <img id="avatarPreview" class="avatar-preview">

</div>
<script>
function openAvatar(src){
    document.getElementById("avatarPreview").src = src;
    document.getElementById("avatarModal").style.display = "flex";
}

function closeAvatar(){
    document.getElementById("avatarModal").style.display = "none";
}
</script>
<?php require_once 'includes/footer.php'; ?>