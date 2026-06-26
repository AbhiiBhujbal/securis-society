<?php
session_start();

if (isset($_SESSION['admin_id']) && isset($_SESSION['society_id'])) {
    header('Location: dashboard.php');
    exit;
}

require_once __DIR__ . '/../include/dbconfig.php';
require_once __DIR__ . '/../include/security.php';

$error = '';

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $email = trim($_POST['email'] ?? '');
    $password = $_POST['password'] ?? '';

    if (empty($email) || empty($password)) {
        $error = 'Please enter both email and password.';
    } else {
        $stmt = $conn->prepare(
            "SELECT a.id, a.name, a.email, a.password_hash, a.role, a.society_id, a.status, s.name as society_name
             FROM tbl_admin a
             LEFT JOIN tbl_society s ON a.society_id = s.id
             WHERE a.email = ? AND a.role IN ('society_admin','committee_member') AND a.society_id IS NOT NULL"
        );
        $stmt->bind_param('s', $email);
        $stmt->execute();
        $result = $stmt->get_result();

        if ($row = $result->fetch_assoc()) {
            if ($row['status'] !== 'active') {
                $error = 'Your account is inactive. Please contact support.';
            } elseif (verifyPassword($password, $row['password_hash'])) {
                $_SESSION['admin_id'] = $row['id'];
                $_SESSION['admin_name'] = $row['name'];
                $_SESSION['admin_role'] = $row['role'];
                $_SESSION['society_id'] = $row['society_id'];
                $_SESSION['society_name'] = $row['society_name'];

                $update = $conn->prepare("UPDATE tbl_admin SET last_login = NOW() WHERE id = ?");
                $update->bind_param('i', $row['id']);
                $update->execute();
                $update->close();

                header('Location: dashboard.php');
                exit;
            } else {
                $error = 'Invalid email or password.';
            }
        } else {
            $error = 'Invalid email or password.';
        }
        $stmt->close();
    }
}

$flash_error = '';
if (isset($_SESSION['flash_error'])) {
    $flash_error = $_SESSION['flash_error'];
    unset($_SESSION['flash_error']);
}
?>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Securis — Society Admin</title>
    <script src="https://cdn.tailwindcss.com"></script>
    <script>
    tailwind.config = {
        theme: { extend: { colors: { brand: { 500:'#6366f1',600:'#4f46e5',700:'#4338ca' } } } }
    }
    </script>
    <link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700;800&display=swap" rel="stylesheet">
    <link href="https://cdnjs.cloudflare.com/ajax/libs/font-awesome/6.5.1/css/all.min.css" rel="stylesheet">
    <style>body{font-family:'Inter',sans-serif;}</style>
</head>
<body class="min-h-screen flex items-center justify-center bg-slate-900 relative overflow-hidden">
    <!-- Bg effects -->
    <div class="absolute inset-0">
        <div class="absolute top-1/4 left-1/4 w-96 h-96 bg-brand-600/20 rounded-full blur-3xl"></div>
        <div class="absolute bottom-1/4 right-1/4 w-80 h-80 bg-brand-500/15 rounded-full blur-3xl"></div>
        <div class="absolute top-1/2 left-1/2 -translate-x-1/2 -translate-y-1/2 w-[600px] h-[600px] bg-brand-700/10 rounded-full blur-3xl"></div>
    </div>

    <div class="relative z-10 w-full max-w-md px-6">
        <div class="bg-white rounded-3xl shadow-2xl p-8 sm:p-10">
            <div class="text-center mb-8">
                <div class="w-14 h-14 rounded-2xl bg-brand-500 flex items-center justify-center mx-auto mb-4">
                    <i class="fa-solid fa-shield-halved text-white text-xl"></i>
                </div>
                <h1 class="text-xl font-bold text-slate-800">Securis Society Admin</h1>
                <p class="text-sm text-slate-400 mt-1">Sign in to your society panel</p>
            </div>

            <?php if ($error): ?>
                <div class="mb-4 p-3 rounded-xl bg-red-50 border border-red-100 text-red-700 text-sm flex items-center gap-2">
                    <i class="fa-solid fa-circle-exclamation text-red-400"></i><?php echo htmlspecialchars($error); ?>
                </div>
            <?php endif; ?>
            <?php if ($flash_error): ?>
                <div class="mb-4 p-3 rounded-xl bg-red-50 border border-red-100 text-red-700 text-sm flex items-center gap-2">
                    <i class="fa-solid fa-circle-exclamation text-red-400"></i><?php echo htmlspecialchars($flash_error); ?>
                </div>
            <?php endif; ?>

            <form method="POST" class="space-y-5">
                <div>
                    <label class="block text-xs font-semibold text-slate-500 mb-1.5">Email Address</label>
                    <div class="relative">
                        <span class="absolute left-3.5 top-1/2 -translate-y-1/2 text-slate-300"><i class="fa-solid fa-envelope text-sm"></i></span>
                        <input type="email" name="email" placeholder="admin@society.com"
                               value="<?php echo htmlspecialchars($email ?? ''); ?>"
                               class="w-full pl-10 pr-4 py-3 rounded-xl border border-slate-200 text-sm outline-none focus:border-brand-500 focus:ring-2 focus:ring-brand-500/10 transition-all" required>
                    </div>
                </div>
                <div>
                    <label class="block text-xs font-semibold text-slate-500 mb-1.5">Password</label>
                    <div class="relative">
                        <span class="absolute left-3.5 top-1/2 -translate-y-1/2 text-slate-300"><i class="fa-solid fa-lock text-sm"></i></span>
                        <input type="password" name="password" placeholder="Enter password"
                               class="w-full pl-10 pr-4 py-3 rounded-xl border border-slate-200 text-sm outline-none focus:border-brand-500 focus:ring-2 focus:ring-brand-500/10 transition-all" required>
                    </div>
                </div>
                <button type="submit" class="w-full py-3 rounded-xl bg-brand-500 text-white font-semibold text-sm hover:bg-brand-600 active:bg-brand-700 transition-all shadow-lg shadow-brand-500/25">
                    <i class="fa-solid fa-arrow-right-to-bracket mr-2"></i>Sign In
                </button>
            </form>

            <p class="text-center text-xs text-slate-300 mt-6">Securis Smart Society Platform</p>
        </div>
    </div>
</body>
</html>