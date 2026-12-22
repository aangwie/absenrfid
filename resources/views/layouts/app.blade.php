<!DOCTYPE html>
<html lang="id">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<meta name="csrf-token" content="{{ csrf_token() }}">
<title>@yield('title', 'Absensi RFID') - Smart School</title>
@include('partials.favicon')
<script src="https://cdn.jsdelivr.net/npm/@tailwindcss/browser@4"></script>
<style>
/* ==== Latar colorful halaman publik (login & kios) ==== */
body.app-shell{
  background:
    radial-gradient(1100px 600px at 8% -10%, rgba(99,102,241,.36), transparent 60%),
    radial-gradient(900px 520px at 100% 0%, rgba(217,70,239,.28), transparent 55%),
    radial-gradient(820px 620px at 50% 110%, rgba(6,182,212,.20), transparent 60%),
    linear-gradient(135deg,#0b1120 0%,#111827 45%,#1e1b4b 100%);
  background-attachment:fixed;
}
body.app-shell input:not([type=checkbox]):not([type=radio]),
body.app-shell select,body.app-shell textarea{
  transition:border-color .16s ease,box-shadow .16s ease,background .16s ease;
}
body.app-shell input:not([type=checkbox]):not([type=radio]):focus,
body.app-shell select:focus,body.app-shell textarea:focus{
  box-shadow:0 0 0 3px rgba(217,70,239,.22),0 0 18px rgba(99,102,241,.2);
}
body.app-shell input[type=checkbox],body.app-shell input[type=radio]{accent-color:#d946ef}
::-webkit-scrollbar{width:10px;height:10px}
::-webkit-scrollbar-track{background:#0f172a}
::-webkit-scrollbar-thumb{background:linear-gradient(180deg,#6366f1,#d946ef);border-radius:999px}
</style>
@stack('head')
</head>
<body class="app-shell min-h-screen bg-slate-900 text-slate-100 font-sans antialiased">
@yield('content')
</body>
</html>
