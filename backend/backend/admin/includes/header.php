<?php
$current_page = basename($_SERVER['PHP_SELF'], '.php');
$admin_name = $_SESSION['admin_name'] ?? 'Admin';
?>
<!DOCTYPE html>
<html lang="en" class="scroll-smooth">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title><?php echo isset($pageTitle) ? htmlspecialchars($pageTitle) . ' — ' : ''; ?>Securis Admin</title>
    <script src="https://cdn.tailwindcss.com"></script>
    <script>
    tailwind.config = {
        theme: {
            extend: {
                colors: {
                    brand: { 50:'#eef2ff',100:'#e0e7ff',200:'#c7d2fe',300:'#a5b4fc',400:'#818cf8',500:'#6366f1',600:'#4f46e5',700:'#4338ca',800:'#3730a3',900:'#312e81' }
                },
                fontFamily: { sans: ['Inter','ui-sans-serif','system-ui','-apple-system','sans-serif'] },
                boxShadow: { soft: '0 10px 30px rgba(2,6,23,0.06)', card: '0 8px 20px rgba(2,6,23,0.06)' }
            }
        }
    }
    </script>
    <link href="https://fonts.googleapis.com/css2?family=Inter:wght@300;400;500;600;700;800&display=swap" rel="stylesheet">
    <link href="https://cdnjs.cloudflare.com/ajax/libs/font-awesome/6.5.1/css/all.min.css" rel="stylesheet">
    <style>
        body { font-family: 'Inter', sans-serif; }
        .sc-sidebar::-webkit-scrollbar { width: 4px; }
        .sc-sidebar::-webkit-scrollbar-thumb { background: rgba(255,255,255,0.1); border-radius: 4px; }
        .sc-badge { @apply inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-semibold; }
    </style>
</head>
<body class="bg-slate-50 text-slate-800 antialiased">

<header class="fixed top-0 left-0 right-0 z-50 h-[60px] bg-white/80 backdrop-blur-xl border-b border-slate-100 flex items-center px-4 lg:px-6">
    <button id="sc-sidebar-toggle" class="lg:hidden w-9 h-9 rounded-lg flex items-center justify-center text-slate-500 hover:bg-slate-100 mr-3">
        <i class="fa-solid fa-bars text-sm"></i>
    </button>
    <a href="dashboard" class="flex items-center gap-2.5 text-slate-800 no-underline">
        <div class="w-8 h-8 rounded-lg bg-brand-500 flex items-center justify-center">
            <i class="fa-solid fa-shield-halved text-white text-xs"></i>
        </div>
        <span class="font-bold text-sm">Securis Admin</span>
        <span class="text-[10px] bg-amber-100 text-amber-700 px-1.5 py-0.5 rounded-md font-bold">SUPER</span>
    </a>
    <div class="ml-auto flex items-center gap-3">
        <div class="hidden md:flex items-center gap-2 text-xs text-slate-500">
            <div class="w-7 h-7 rounded-full bg-brand-100 flex items-center justify-center">
                <i class="fa-solid fa-user-shield text-brand-600 text-[10px]"></i>
            </div>
            <span class="font-semibold text-slate-700"><?php echo htmlspecialchars($admin_name); ?></span>
        </div>
        <a href="logout" class="w-8 h-8 rounded-lg flex items-center justify-center text-slate-400 hover:bg-red-50 hover:text-red-500 transition-colors" title="Logout">
            <i class="fa-solid fa-arrow-right-from-bracket text-sm"></i>
        </a>
    </div>
</header>

<div id="sc-sidebar-overlay" class="fixed inset-0 bg-slate-900/40 z-40 hidden lg:hidden" onclick="document.getElementById('sc-sidebar').classList.remove('translate-x-0');this.classList.add('hidden');"></div>

<div class="flex pt-[60px] min-h-screen">
