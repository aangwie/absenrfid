<!DOCTYPE html>
<html lang="id">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<meta name="csrf-token" content="{{ csrf_token() }}">
<title>@yield('title', 'Admin') - Absensi RFID</title>
@include('partials.favicon')
<script src="https://cdn.jsdelivr.net/npm/@tailwindcss/browser@4"></script>
<style>
#sidebar{transition:width .2s ease,padding .2s ease}
#sidebar .sb-mini{display:none}
@media (min-width:1024px){
  #sidebar.sb-min{width:4.5rem;padding-left:.75rem;padding-right:.75rem}
  #sidebar.sb-min .sb-label{display:none}
  #sidebar.sb-min nav a{justify-content:center;padding-left:0;padding-right:0}
  #sidebar.sb-min #sb-head{flex-direction:column;align-items:center}
  #sidebar.sb-min #sb-brand{justify-content:center;padding-left:0;padding-right:0}
  #sidebar.sb-min #sb-collapse{width:100%;justify-content:center}
  #sidebar.sb-min .sb-mini{display:inline}
  #sidebar.sb-min #sb-kios{justify-content:center}
}

/* ==== Tema colorful admin (V.26.12.2) ==== */
html{scroll-behavior:smooth}
body{
  background:
    radial-gradient(1100px 600px at 8% -10%, rgba(99,102,241,.34), transparent 60%),
    radial-gradient(900px 520px at 100% 0%, rgba(217,70,239,.24), transparent 55%),
    radial-gradient(820px 620px at 50% 110%, rgba(6,182,212,.18), transparent 60%),
    linear-gradient(135deg,#0b1120 0%,#111827 45%,#1e1b4b 100%) !important;
  background-attachment:fixed !important;
}
#sidebar{
  background:linear-gradient(180deg,#1e1b4b 0%,#312e81 45%,#581c87 100%) !important;
  border-right-color:rgba(165,180,252,.28) !important;
  box-shadow:8px 0 32px rgba(2,6,23,.45);
}
#sidebar nav a{position:relative;overflow:hidden}
#sidebar nav a:hover{background:linear-gradient(90deg,rgba(99,102,241,.38),rgba(217,70,239,.26)) !important;color:#fff !important;transform:translateX(2px)}
#sidebar nav a[class*="bg-indigo-600"]{background:linear-gradient(90deg,#4f46e5,#9333ea 55%,#db2777) !important;box-shadow:0 8px 22px rgba(147,51,234,.42) !important}
#sidebar #sb-kios{background:rgba(255,255,255,.06);border-color:rgba(165,180,252,.3) !important}
header{
  background:linear-gradient(90deg,rgba(15,23,42,.9),rgba(49,46,129,.8),rgba(88,28,135,.74)) !important;
  border-bottom-color:rgba(165,180,252,.28) !important;
  backdrop-filter:blur(14px);
}
main{position:relative}
main > div, main > section{position:relative}

/* Kartu */
.card-pop{position:relative;overflow:hidden;border-radius:1.25rem!important;border:1px solid rgba(129,140,248,.34)!important;background-image:linear-gradient(145deg,rgba(30,41,59,.94),rgba(49,46,129,.6) 55%,rgba(88,28,135,.42))!important;box-shadow:0 16px 42px rgba(2,6,23,.38),inset 0 1px 0 rgba(255,255,255,.07)!important}
.card-pop::before{content:'';position:absolute;left:0;right:0;top:0;height:3px;background:linear-gradient(90deg,#6366f1,#d946ef,#f59e0b,#10b981,#06b6d4);z-index:1}
.card-pop.card-cyan::before{background:linear-gradient(90deg,#06b6d4,#3b82f6,#8b5cf6)}
.card-pop.card-amber::before{background:linear-gradient(90deg,#f59e0b,#fb7185,#d946ef)}
.card-pop.card-emerald::before{background:linear-gradient(90deg,#10b981,#06b6d4,#6366f1)}
[class~="bg-slate-800/80"],[class~="bg-slate-800/70"],[class~="bg-slate-800/90"],[class~="bg-slate-800"]{
  background-image:linear-gradient(145deg,rgba(30,41,59,.94),rgba(49,46,129,.58) 60%,rgba(88,28,135,.4)) !important;
  border-color:rgba(129,140,248,.32) !important;
  box-shadow:0 14px 38px rgba(2,6,23,.34),inset 0 1px 0 rgba(255,255,255,.06);
}

/* Form */
label{color:#c7d2fe!important;font-weight:600}
input:not([type=checkbox]):not([type=radio]):not([type=file]),select,textarea{
  background:linear-gradient(135deg,rgba(15,23,42,.94),rgba(30,27,75,.78)) !important;
  border-color:rgba(129,140,248,.38) !important;
  color:#f8fafc !important;
  box-shadow:inset 0 1px 2px rgba(2,6,23,.45);
  transition:border-color .16s ease,box-shadow .16s ease,background .16s ease;
}
input:not([type=checkbox]):not([type=radio]):not([type=file]):focus,select:focus,textarea:focus{
  border-color:#e879f9 !important;
  box-shadow:0 0 0 3px rgba(217,70,239,.22),0 0 18px rgba(99,102,241,.2) !important;
  outline:none !important;
}
input::placeholder,textarea::placeholder{color:#94a3b8 !important}
input[type=checkbox],input[type=radio]{accent-color:#d946ef;cursor:pointer}
input[type=file]{color:#cbd5e1}
input[type=file]::file-selector-button{background:linear-gradient(135deg,#6366f1,#a855f7);color:#fff;border:0;border-radius:.6rem;padding:.5rem .9rem;margin-right:.75rem;font-weight:700;cursor:pointer}

/* Tombol */
button,a[class*="rounded-xl"]{transition:transform .16s ease,box-shadow .16s ease,filter .16s ease,background .16s ease}
button:hover{transform:translateY(-1px);filter:brightness(1.08)}
button:active{transform:translateY(0)}
button:disabled{transform:none;filter:none}
[class~="bg-indigo-600"]{background-image:linear-gradient(135deg,#4f46e5,#7c3aed 55%,#c026d3) !important;box-shadow:0 8px 20px rgba(124,58,237,.34)}
[class~="bg-emerald-600"]{background-image:linear-gradient(135deg,#059669,#10b981 55%,#06b6d4) !important;box-shadow:0 8px 20px rgba(16,185,129,.3)}
[class~="bg-amber-600"]{background-image:linear-gradient(135deg,#d97706,#f59e0b 55%,#fb7185) !important;box-shadow:0 8px 20px rgba(245,158,11,.3)}
[class~="bg-rose-600"]{background-image:linear-gradient(135deg,#e11d48,#db2777) !important;box-shadow:0 8px 20px rgba(225,29,72,.3)}
[class~="bg-sky-600"]{background-image:linear-gradient(135deg,#0284c7,#06b6d4 55%,#14b8a6) !important;box-shadow:0 8px 20px rgba(6,182,212,.28)}
button[class~="bg-slate-700"],a[class~="bg-slate-700"]{background-image:linear-gradient(135deg,#334155,#4338ca) !important;color:#e0e7ff !important}

/* Tabel */
thead tr{background-image:linear-gradient(90deg,rgba(49,46,129,.9),rgba(15,23,42,.92) 55%,rgba(88,28,135,.78)) !important}
tbody tr:hover{background-image:linear-gradient(90deg,rgba(99,102,241,.18),rgba(217,70,239,.1)) !important}

/* Scrollbar */
::-webkit-scrollbar{width:10px;height:10px}
::-webkit-scrollbar-track{background:#0f172a}
::-webkit-scrollbar-thumb{background:linear-gradient(180deg,#6366f1,#d946ef);border-radius:999px}
</style>

</head>
<body class="min-h-screen bg-slate-900 text-slate-100 font-sans antialiased">
<div class="flex min-h-screen">
  <div id="sb-overlay" class="fixed inset-0 bg-black/60 z-30 hidden lg:hidden"></div>
  <aside id="sidebar" class="fixed lg:sticky lg:top-0 lg:h-screen z-40 w-60 shrink-0 min-h-screen bg-slate-800/90 border-r border-slate-700 p-4 flex flex-col gap-4 hidden lg:flex">
    @php($namaInstansi = trim(\App\Models\Pengaturan::nilai('nama_institusi')))
    @php($logoInstansi = \App\Models\Pengaturan::nilai('logo_sekolah'))
    <div id="sb-head" class="flex items-center gap-2">
      <a id="sb-brand" href="{{ route('dashboard') }}" class="flex flex-1 min-w-0 items-center gap-3 px-2 py-1">
        @if ($logoInstansi)
        <img src="{{ $logoInstansi }}" alt="Logo" class="w-10 h-10 rounded-xl object-contain bg-white/10 shrink-0">
        @else
        <div class="w-10 h-10 bg-gradient-to-tr from-blue-600 to-indigo-500 rounded-xl flex items-center justify-center shrink-0"><span class="w-2.5 h-2.5 rounded-full bg-white animate-pulse"></span></div>
        @endif
        <div class="sb-label min-w-0"><p class="text-sm font-bold text-white leading-tight">Absensi RFID</p><p class="text-[11px] text-slate-400 truncate" title="{{ $namaInstansi ?: 'SMK Smart School' }}">{{ $namaInstansi ?: 'SMK Smart School' }}</p></div>
      </a>
      <button id="sb-collapse" title="Minimize sidebar" class="hidden lg:inline-flex shrink-0 px-2.5 py-2 rounded-lg border border-slate-700 text-slate-300 hover:border-indigo-500 hover:text-white transition-all text-xs">⟨</button>
    </div>
    <nav class="flex flex-col gap-1 text-sm">
      @php($nav = [['dashboard', 'Dashboard', '/dashboard', 'M4 6h16M4 12h16M4 18h16'], ['siswa.*', 'Siswa', '/siswa', 'M16 7a4 4 0 11-8 0 4 4 0 018 0zM12 14a7 7 0 00-7 7h14a7 7 0 00-7-7z'], ['kartu-pelajar.*', 'Kartu Pelajar', '/kartu-pelajar', 'M3 7a2 2 0 012-2h14a2 2 0 012 2v10a2 2 0 01-2 2H5a2 2 0 01-2-2V7zM7 11h4m-4 4h7'], ['kelas.*', 'Kelas', '/kelas', 'M3 7a2 2 0 012-2h4l2 2h8a2 2 0 012 2v9a2 2 0 01-2 2H5a2 2 0 01-2-2V7z'], ['laporan.*', 'Laporan', '/laporan', 'M9 17v-6m5 6V7M5 21h14a2 2 0 002-2V5a2 2 0 00-2-2H5a2 2 0 00-2 2v14a2 2 0 002 2z'], ['whatsapp.*', 'Whatsapp', '/whatsapp', 'M8 12h.01M12 12h.01M16 12h.01M21 12a9 9 0 01-13.2 7.9L3 21l1.1-4.4A9 9 0 1121 12z'], ['users.*', 'User', '/users', 'M17 20h5v-2a3 3 0 00-5.356-1.857M17 20H7m10 0v-2c0-.656-.126-1.283-.356-1.857M7 20H2v-2a3 3 0 015.356-1.857M7 20v-2c0-.656.126-1.283.356-1.857m0 0a5.002 5.002 0 019.288 0M15 7a3 3 0 11-6 0 3 3 0 016 0zm6 3a2 2 0 11-4 0 2 2 0 014 0zM7 10a2 2 0 11-4 0 2 2 0 014 0z'], ['pengaturan.*', 'Pengaturan', '/pengaturan', 'M10.3 4.3a1.7 1.7 0 013.4 0 1.7 1.7 0 002.4 1.6 1.7 1.7 0 012.4 2.4 1.7 1.7 0 001.6 2.4 1.7 1.7 0 010 3.4 1.7 1.7 0 00-1.6 2.4 1.7 1.7 0 01-2.4 2.4 1.7 1.7 0 00-2.4 1.6 1.7 1.7 0 01-3.4 0 1.7 1.7 0 00-2.4-1.6 1.7 1.7 0 01-2.4-2.4 1.7 1.7 0 00-1.6-2.4 1.7 1.7 0 010-3.4 1.7 1.7 0 001.6-2.4 1.7 1.7 0 012.4-2.4 1.7 1.7 0 002.4-1.6zM15 12a3 3 0 11-6 0 3 3 0 016 0z'], ['dokumentasi.*', 'Dokumentasi', '/dokumentasi', 'M12 6.042A8.967 8.967 0 006 3.75c-1.052 0-2.062.18-3 .512v14.25A8.987 8.987 0 016 18c2.305 0 4.408.867 6 2.292m0-14.25a8.966 8.966 0 016-2.292c1.052 0 2.062.18 3 .512v14.25A8.987 8.987 0 0018 18a8.967 8.967 0 00-6 2.292m0-14.25v14.25']])
      @php($nav = array_values(array_filter($nav, fn ($n) => auth()->user()->isAdmin() || ! in_array($n[1], ['Whatsapp', 'Pengaturan'], true))))
      @foreach ($nav as [$pat, $label, $url, $path])
      <a href="{{ $url }}" title="{{ $label }}" class="px-3 py-2.5 rounded-xl font-medium transition-all flex items-center gap-3 {{ request()->is(ltrim($url, '/').'*') ? 'bg-indigo-600 text-white shadow-lg shadow-indigo-600/20' : 'text-slate-300 hover:bg-slate-700/60 hover:text-white' }}"><svg xmlns="http://www.w3.org/2000/svg" fill="none" viewBox="0 0 24 24" stroke-width="1.8" stroke="currentColor" class="w-5 h-5 shrink-0"><path stroke-linecap="round" stroke-linejoin="round" d="{{ $path }}" /></svg><span class="sb-label">{{ $label }}</span></a>
      @endforeach
    </nav>
    <div class="mt-auto pt-4 border-t border-slate-700/60">
      <a id="sb-kios" href="{{ route('home') }}" target="_blank" rel="noopener" title="Kios Tap RFID" class="flex items-center justify-center gap-2 text-xs text-center px-3 py-2.5 rounded-xl border border-slate-700 text-slate-300 hover:border-indigo-500 hover:text-white transition-all"><span class="sb-label">Kios Tap RFID</span><span class="sb-mini">⌁</span></a>
    </div>
  </aside>
  <div class="flex-1 flex flex-col min-w-0">
    <header class="sticky top-0 z-20 bg-slate-800/90 backdrop-blur border-b border-slate-700 px-4 sm:px-6 py-3 flex items-center gap-3">
      <button id="sb-toggle" class="lg:hidden px-2.5 py-2 rounded-lg border border-slate-700 text-slate-300">☰</button>
      <h1 class="text-sm sm:text-base font-bold text-white truncate">@yield('title', 'Admin')</h1>
      <div class="ml-auto flex items-center gap-2">
        <a href="{{ route('profil') }}" class="flex items-center gap-2 pl-1 pr-3 py-1 rounded-xl border border-slate-700 hover:border-indigo-500 transition-all">
          <span class="w-8 h-8 rounded-full bg-indigo-600 text-white text-xs font-bold flex items-center justify-center">{{ strtoupper(substr(auth()->user()->name ?? 'A', 0, 1)) }}</span>
          <span class="text-xs text-left hidden sm:block"><span class="block font-semibold text-white leading-tight">{{ auth()->user()->name }}</span><span class="block text-slate-400">Profil Admin</span></span>
        </a>
        <form method="POST" action="{{ route('logout') }}">@csrf
          <button class="text-xs font-semibold px-3 py-2.5 rounded-xl bg-rose-600/20 border border-rose-500/40 text-rose-300 hover:bg-rose-600/30 transition-all">Logout</button>
        </form>
      </div>
    </header>
    <main class="p-3 sm:p-6 flex flex-col gap-6">@yield('content')</main>
  </div>
</div>
<script>
(function(){
  var sb = document.getElementById('sidebar'), ov = document.getElementById('sb-overlay');
  var btnM = document.getElementById('sb-toggle'), btnC = document.getElementById('sb-collapse');
  function isDesktop(){ return window.matchMedia('(min-width:1024px)').matches; }
  function setMin(min, save){
    sb.classList.toggle('sb-min', !!min);
    if (btnC) btnC.textContent = min ? '⟩' : '⟨';
    if (btnC) btnC.title = min ? 'Expand sidebar' : 'Minimize sidebar';
    if (save !== false) try { localStorage.setItem('sb-min', min ? '1' : '0'); } catch(e){}
  }
  try { if (isDesktop() && localStorage.getItem('sb-min') === '1') setMin(true, false); } catch(e){}
  btnM?.addEventListener('click', () => {
    sb.classList.toggle('hidden');
    sb.classList.toggle('flex');
    ov?.classList.toggle('hidden');
  });
  ov?.addEventListener('click', () => {
    sb.classList.add('hidden');
    sb.classList.remove('flex');
    ov.classList.add('hidden');
  });
  btnC?.addEventListener('click', () => setMin(!sb.classList.contains('sb-min')));
})();
</script>
</body>
</html>
