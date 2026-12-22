@extends('layouts.app')
@section('title', 'Login Admin')

@push('head')
<style>
  html[data-page="login"] body.app-shell{
    background:
      radial-gradient(1000px 600px at 10% -10%, rgba(99,102,241,.42), transparent 60%),
      radial-gradient(900px 560px at 100% 0%, rgba(217,70,239,.34), transparent 55%),
      radial-gradient(820px 620px at 50% 115%, rgba(6,182,212,.24), transparent 60%),
      linear-gradient(135deg,#0b1120 0%,#111827 42%,#1e1b4b 100%);
  }
  .login-card{
    position:relative;overflow:hidden;border-radius:1.5rem;
    border:1px solid rgba(129,140,248,.38);
    background-image:linear-gradient(145deg,rgba(30,41,59,.96),rgba(49,46,129,.72) 55%,rgba(88,28,135,.5));
    box-shadow:0 28px 70px rgba(2,6,23,.55),inset 0 1px 0 rgba(255,255,255,.09);
  }
  .login-card::before{
    content:'';position:absolute;left:0;right:0;top:0;height:4px;z-index:2;
    background:linear-gradient(90deg,#6366f1,#d946ef,#f59e0b,#10b981,#06b6d4);
  }
  .login-blob{position:absolute;border-radius:999px;filter:blur(46px);opacity:.55;pointer-events:none}
  .login-icon{
    background-image:linear-gradient(135deg,#4f46e5,#7c3aed 50%,#db2777);
    box-shadow:0 14px 32px rgba(147,51,234,.48);
  }
  .login-input{
    background:linear-gradient(135deg,rgba(15,23,42,.94),rgba(30,27,75,.78)) !important;
    border-color:rgba(129,140,248,.38) !important;color:#f8fafc !important;
  }
  .login-input:focus{border-color:#e879f9 !important}
  .login-input::placeholder{color:#94a3b8 !important}
  .login-btn{
    background-image:linear-gradient(135deg,#4f46e5,#7c3aed 52%,#db2777);
    box-shadow:0 12px 28px rgba(147,51,234,.42);
    transition:transform .16s ease,filter .16s ease,box-shadow .16s ease;
  }
  .login-btn:hover{transform:translateY(-1px);filter:brightness(1.08);box-shadow:0 16px 34px rgba(219,39,119,.46)}
  .login-btn:active{transform:translateY(0)}
  .login-link{transition:color .16s ease,transform .16s ease}
  .login-link:hover{color:#f0abfc;transform:translateX(-1px)}
</style>
<script>
  try { document.documentElement.dataset.page = 'login'; } catch (e) {}
</script>
@endpush

@section('content')
<div class="relative min-h-screen flex items-center justify-center p-4 overflow-hidden">
  <div class="login-blob w-72 h-72 bg-indigo-500 -top-16 -left-16"></div>
  <div class="login-blob w-80 h-80 bg-fuchsia-500 top-1/3 -right-24"></div>
  <div class="login-blob w-72 h-72 bg-cyan-400 -bottom-20 left-1/3"></div>

  <div class="login-card relative w-full max-w-md p-6 sm:p-8">
    <div class="flex items-center gap-3 mb-6">
      <div class="login-icon w-14 h-14 rounded-2xl flex items-center justify-center shrink-0">
        <svg xmlns="http://www.w3.org/2000/svg" class="w-8 h-8 text-white" fill="none" viewBox="0 0 24 24" stroke="currentColor" stroke-width="2"><path stroke-linecap="round" stroke-linejoin="round" d="M12 18h.01M8.5 14a4.5 4.5 0 117 0c-.8.8-1.5 1.2-1.5 2.5M12 4v2m6.36 1.64l-1.42 1.42M4.22 5.64l1.42 1.42M20 12h-2M4 12H2"/></svg>
      </div>
      <div>
        <p class="text-[11px] font-bold text-fuchsia-300 uppercase tracking-widest">USB HID &amp; NFC RFID Reader</p>
        <h1 class="text-2xl font-black text-white leading-tight bg-gradient-to-r from-indigo-200 via-fuchsia-200 to-amber-200 bg-clip-text text-transparent">Login Admin</h1>
        <p class="text-xs text-indigo-200/75">Sistem Absensi Siswa RFID • SMP Smart School</p>
      </div>
    </div>

    @if ($errors->any())
      <div class="mb-4 bg-rose-500/15 border border-rose-400/45 text-rose-200 text-xs rounded-xl px-4 py-3 flex items-start gap-2">
        <span class="mt-0.5">⚠️</span>
        <span>{{ $errors->first() }}</span>
      </div>
    @endif

    <form method="POST" action="{{ route('login.attempt') }}" class="flex flex-col gap-4">
      @csrf
      <div>
        <label for="email" class="block text-xs font-bold text-indigo-200 mb-1.5">Email Admin</label>
        <div class="relative">
          <span class="absolute left-3 top-1/2 -translate-y-1/2 text-indigo-300/80">
            <svg xmlns="http://www.w3.org/2000/svg" class="w-4 h-4" fill="none" viewBox="0 0 24 24" stroke="currentColor" stroke-width="1.8"><path stroke-linecap="round" stroke-linejoin="round" d="M21.75 6.75v10.5a2.25 2.25 0 01-2.25 2.25h-15a2.25 2.25 0 01-2.25-2.25V6.75m19.5 0A2.25 2.25 0 0019.5 4.5h-15a2.25 2.25 0 00-2.25 2.25m19.5 0v.243a2.25 2.25 0 01-1.07 1.916l-7.5 4.615a2.25 2.25 0 01-2.36 0L3.32 8.91a2.25 2.25 0 01-1.07-1.916V6.75"/></svg>
          </span>
          <input id="email" type="email" name="email" value="{{ old('email') }}" required autofocus placeholder="admin@sekolah.test"
            class="login-input w-full border rounded-xl pl-10 pr-4 py-3 text-sm focus:outline-none">
        </div>
      </div>
      <div>
        <label for="password" class="block text-xs font-bold text-indigo-200 mb-1.5">Password</label>
        <div class="relative">
          <span class="absolute left-3 top-1/2 -translate-y-1/2 text-indigo-300/80">
            <svg xmlns="http://www.w3.org/2000/svg" class="w-4 h-4" fill="none" viewBox="0 0 24 24" stroke="currentColor" stroke-width="1.8"><path stroke-linecap="round" stroke-linejoin="round" d="M16.5 10.5V6.75a4.5 4.5 0 00-9 0v3.75m-.75 11.25h10.5a2.25 2.25 0 002.25-2.25v-6.75a2.25 2.25 0 00-2.25-2.25H6.75a2.25 2.25 0 00-2.25 2.25v6.75a2.25 2.25 0 002.25 2.25z"/></svg>
          </span>
          <input id="password" type="password" name="password" required placeholder="••••••••"
            class="login-input w-full border rounded-xl pl-10 pr-16 py-3 text-sm focus:outline-none">
          <button type="button" aria-label="Tampil password" onclick="const i=document.getElementById('password'),s=i.type==='password';i.type=s?'text':'password';const a=this.querySelectorAll('svg');a[0].classList.toggle('hidden',!s);a[1].classList.toggle('hidden',s);this.setAttribute('aria-label',s?'Sembunyi password':'Tampil password')" class="absolute right-2 top-1/2 -translate-y-1/2 text-indigo-300/80 hover:text-fuchsia-300 p-1.5"><svg xmlns="http://www.w3.org/2000/svg" class="w-5 h-5" fill="none" viewBox="0 0 24 24" stroke="currentColor" stroke-width="1.5"><path stroke-linecap="round" stroke-linejoin="round" d="M2.036 12.322a1.012 1.012 0 010-.639C3.423 7.51 7.36 4.5 12 4.5c4.638 0 8.573 3.007 9.963 7.178.07.207.07.431 0 .639C20.577 16.49 16.64 19.5 12 19.5c-4.638 0-8.573-3.007-9.963-7.178z"/><path stroke-linecap="round" stroke-linejoin="round" d="M15 12a3 3 0 11-6 0 3 3 0 016 0z"/></svg><svg xmlns="http://www.w3.org/2000/svg" class="w-5 h-5 hidden" fill="none" viewBox="0 0 24 24" stroke="currentColor" stroke-width="1.5"><path stroke-linecap="round" stroke-linejoin="round" d="M3.98 8.223A10.477 10.477 0 001.934 12C3.226 16.338 7.244 19.5 12 19.5c.993 0 1.953-.138 2.863-.395M6.228 6.228A10.45 10.45 0 0112 4.5c4.756 0 8.773 3.162 10.065 7.498a10.523 10.523 0 01-4.293 5.774M6.228 6.228L3 3m3.228 3.228l3.65 3.65m7.894 7.894L21 21m-3.228-3.228l-3.65-3.65m0 0a3 3 0 10-4.243-4.243m4.242 4.242L9.88 9.88"/></svg></button>
        </div>
      </div>
      <label class="flex items-center gap-2 text-xs text-indigo-200/85 select-none cursor-pointer">
        <input type="checkbox" name="remember" value="1" {{ old('remember') ? 'checked' : '' }} class="w-4 h-4 rounded">
        Ingat saya di perangkat ini
      </label>
      <button type="submit" class="login-btn w-full text-white text-sm font-bold px-4 py-3.5 rounded-xl">
        Masuk Dashboard →
      </button>
    </form>

    <div class="mt-5 pt-4 border-t border-indigo-400/20 flex flex-wrap items-center justify-between gap-2 text-[11px] text-indigo-200/65">
      <a href="{{ route('home') }}" class="login-link font-semibold">← Kembali ke Kios Absensi</a>
      <span class="font-mono bg-indigo-500/15 border border-indigo-400/25 text-indigo-200 rounded-lg px-2 py-1">admin@sekolah.test / admin123</span>
    </div>
  </div>
</div>
@endsection
