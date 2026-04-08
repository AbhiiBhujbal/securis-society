<?php
require_once __DIR__ . '/includes/auth_check.php';
require_once __DIR__ . '/../include/dbconfig.php';

$pageTitle = 'Dashboard';

// Total Societies
$res = $conn->query("SELECT COUNT(*) AS cnt FROM tbl_society");
$totalSocieties = $res->fetch_assoc()['cnt'];

// Active Societies
$res = $conn->query("SELECT COUNT(*) AS cnt FROM tbl_society WHERE status = 'active'");
$activeSocieties = $res->fetch_assoc()['cnt'];

// Total Residents (across all societies)
$res = $conn->query("SELECT COUNT(*) AS cnt FROM tbl_resident WHERE status = 'approved'");
$totalResidents = $res->fetch_assoc()['cnt'];

// Total Flats
$res = $conn->query("SELECT COUNT(*) AS cnt FROM tbl_flat");
$totalFlats = $res->fetch_assoc()['cnt'];

// Active Subscriptions
$res = $conn->query("SELECT COUNT(*) AS cnt FROM tbl_subscription WHERE status = 'active'");
$activeSubscriptions = $res->fetch_assoc()['cnt'];

// Revenue
$res = $conn->query("SELECT COALESCE(SUM(amount), 0) AS total FROM tbl_subscription WHERE status IN ('active', 'expired')");
$totalRevenue = $res->fetch_assoc()['total'];

// Recent societies
$recentSocieties = $conn->query("SELECT s.*,
    (SELECT COUNT(*) FROM tbl_flat f JOIN tbl_tower t ON f.tower_id = t.id WHERE t.society_id = s.id) AS flat_count,
    (SELECT COUNT(*) FROM tbl_resident r WHERE r.society_id = s.id AND r.status = 'approved') AS resident_count
    FROM tbl_society s ORDER BY s.created_at DESC LIMIT 10");

include __DIR__ . '/includes/header.php';
include __DIR__ . '/includes/sidebar.php';
?>

<div class="page-header d-flex justify-content-between align-items-center">
    <div>
        <h1><i class="fas fa-tachometer-alt me-2"></i>Dashboard</h1>
        <nav aria-label="breadcrumb">
            <ol class="breadcrumb">
                <li class="breadcrumb-item active">Platform Overview</li>
            </ol>
        </nav>
    </div>
</div>

<!-- Stats Cards -->
<div class="row g-3 mb-4">
    <div class="col-xxl-2 col-lg-4 col-md-4 col-sm-6">
        <div class="card stat-card">
            <div class="card-body">
                <div class="stat-icon bg-primary bg-opacity-10 text-primary mb-3">
                    <i class="fas fa-building"></i>
                </div>
                <div class="stat-value"><?php echo (int)$totalSocieties; ?></div>
                <div class="stat-label">Total Societies</div>
            </div>
        </div>
    </div>
    <div class="col-xxl-2 col-lg-4 col-md-4 col-sm-6">
        <div class="card stat-card">
            <div class="card-body">
                <div class="stat-icon bg-success bg-opacity-10 text-success mb-3">
                    <i class="fas fa-check-circle"></i>
                </div>
                <div class="stat-value"><?php echo (int)$activeSocieties; ?></div>
                <div class="stat-label">Active Societies</div>
            </div>
        </div>
    </div>
    <div class="col-xxl-2 col-lg-4 col-md-4 col-sm-6">
        <div class="card stat-card">
            <div class="card-body">
                <div class="stat-icon bg-info bg-opacity-10 text-info mb-3">
                    <i class="fas fa-users"></i>
                </div>
                <div class="stat-value"><?php echo (int)$totalResidents; ?></div>
                <div class="stat-label">Total Residents</div>
            </div>
        </div>
    </div>
    <div class="col-xxl-2 col-lg-4 col-md-4 col-sm-6">
        <div class="card stat-card">
            <div class="card-body">
                <div class="stat-icon bg-warning bg-opacity-10 text-warning mb-3">
                    <i class="fas fa-door-open"></i>
                </div>
                <div class="stat-value"><?php echo (int)$totalFlats; ?></div>
                <div class="stat-label">Total Flats</div>
            </div>
        </div>
    </div>
    <div class="col-xxl-2 col-lg-4 col-md-4 col-sm-6">
        <div class="card stat-card">
            <div class="card-body">
                <div class="stat-icon bg-danger bg-opacity-10 text-danger mb-3">
                    <i class="fas fa-credit-card"></i>
                </div>
                <div class="stat-value"><?php echo (int)$activeSubscriptions; ?></div>
                <div class="stat-label">Active Subs</div>
            </div>
        </div>
    </div>
    <div class="col-xxl-2 col-lg-4 col-md-4 col-sm-6">
        <div class="card stat-card">
            <div class="card-body">
                <div class="stat-icon mb-3" style="background: rgba(233,69,96,0.1); color: var(--highlight);">
                    <i class="fas fa-indian-rupee-sign"></i>
                </div>
                <div class="stat-value"><?php echo number_format($totalRevenue, 0); ?></div>
                <div class="stat-label">Revenue (INR)</div>
            </div>
        </div>
    </div>
</div>

<!-- Recent Societies -->
<div class="card table-card">
    <div class="card-header d-flex justify-content-between align-items-center">
        <span><i class="fas fa-building me-2"></i>Recent Societies</span>
        <a href="societies" class="btn btn-sm btn-xrda3-primary">View All</a>
    </div>
    <div class="card-body p-0">
        <div class="table-responsive">
            <table class="table table-hover mb-0">
                <thead>
                    <tr>
                        <th>#</th>
                        <th>Name</th>
                        <th>City</th>
                        <th>Flats</th>
                        <th>Residents</th>
                        <th>Status</th>
                        <th>Created</th>
                    </tr>
                </thead>
                <tbody>
                    <?php if ($recentSocieties->num_rows > 0): ?>
                        <?php $i = 1; while ($row = $recentSocieties->fetch_assoc()): ?>
                        <tr>
                            <td><?php echo $i++; ?></td>
                            <td>
                                <a href="society_detail?id=<?php echo (int)$row['id']; ?>" class="text-decoration-none fw-semibold">
                                    <?php echo htmlspecialchars($row['name']); ?>
                                </a>
                            </td>
                            <td><?php echo htmlspecialchars($row['city'] ?? '-'); ?></td>
                            <td><?php echo (int)$row['flat_count']; ?></td>
                            <td><?php echo (int)$row['resident_count']; ?></td>
                            <td>
                                <span class="badge badge-<?php echo $row['status']; ?>">
                                    <?php echo ucfirst(htmlspecialchars($row['status'])); ?>
                                </span>
                            </td>
                            <td><?php echo date('d M Y', strtotime($row['created_at'])); ?></td>
                        </tr>
                        <?php endwhile; ?>
                    <?php else: ?>
                        <tr><td colspan="7" class="text-center text-muted py-4">No societies found.</td></tr>
                    <?php endif; ?>
                </tbody>
            </table>
        </div>
    </div>
</div>

<?php
$conn->close();
include __DIR__ . '/includes/footer.php';
?>
