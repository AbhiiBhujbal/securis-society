<?php
$society_name = 'Society';
$stmt = $conn->prepare("SELECT name FROM tbl_society WHERE id = ?");
$stmt->bind_param('i', $society_id);
$stmt->execute();
$soc_result = $stmt->get_result();
if ($soc_row = $soc_result->fetch_assoc()) {
    $society_name = $soc_row['name'];
}
$stmt->close();

$current_page = basename($_SERVER['PHP_SELF'], '.php');
?>
<!DOCTYPE html>
<html lang="en" class="scroll-smooth">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title><?php echo htmlspecialchars($society_name); ?> — Securis Admin</title>
    <script src="https://cdn.tailwindcss.com"></script>
    <script>
    tailwind.config = {
        theme: {
            extend: {
                colors: {
                    brand: { 50:'#eef2ff',100:'#e0e7ff',200:'#c7d2fe',300:'#a5b4fc',400:'#818cf8',500:'#6366f1',600:'#4f46e5',700:'#4338ca',800:'#3730a3',900:'#312e81' },
                    slate: { 850:'#172033' }
                },
                fontFamily: { sans: ['Inter','ui-sans-serif','system-ui','-apple-system','sans-serif'] },
                borderRadius: { '2xl':'16px','3xl':'24px' },
                boxShadow: {
                    soft: '0 10px 30px rgba(2,6,23,0.06)',
                    card: '0 8px 20px rgba(2,6,23,0.06)',
                    'inner-soft': 'inset 0 1px 2px rgba(0,0,0,0.06)'
                }
            }
        }
    }
    </script>
    <link rel="preconnect" href="https://fonts.googleapis.com">
    <link href="https://fonts.googleapis.com/css2?family=Inter:wght@300;400;500;600;700;800&display=swap" rel="stylesheet">
    <link href="https://cdnjs.cloudflare.com/ajax/libs/font-awesome/6.5.1/css/all.min.css" rel="stylesheet">
    <style>
        body { font-family: 'Inter', sans-serif; }
        .sc-sidebar { scrollbar-width: thin; scrollbar-color: rgba(255,255,255,0.1) transparent; }
        .sc-sidebar::-webkit-scrollbar { width: 4px; }
        .sc-sidebar::-webkit-scrollbar-thumb { background: rgba(255,255,255,0.1); border-radius: 4px; }
    </style>
</head>
<body class="bg-slate-50 text-slate-800 antialiased">

<!-- Mobile top bar (only shows hamburger on mobile) -->
<div class="lg:hidden fixed top-0 left-0 right-0 z-50 h-[52px] bg-white border-b border-slate-100 flex items-center px-4">
    <button id="sc-sidebar-toggle" class="w-9 h-9 rounded-lg flex items-center justify-center text-slate-500 hover:bg-slate-100 mr-3">
        <i class="fa-solid fa-bars text-sm"></i>
    </button>
    <a href="dashboard" class="flex items-center gap-2 text-slate-800 no-underline">
        <div class="w-7 h-7 rounded-lg bg-brand-500 flex items-center justify-center">
            <i class="fa-solid fa-shield-halved text-white text-[10px]"></i>
        </div>
        <span class="font-bold text-sm"><?php echo htmlspecialchars($society_name); ?></span>
    </a>
</div>

<!-- Sidebar Overlay (mobile) -->
<div id="sc-sidebar-overlay" class="fixed inset-0 bg-slate-900/40 z-40 hidden lg:hidden" onclick="document.getElementById('sc-sidebar').classList.remove('translate-x-0');document.getElementById('sc-sidebar').classList.add('-translate-x-full');this.classList.add('hidden');"></div>

<div class="flex min-h-screen lg:pt-0 pt-[52px]">
