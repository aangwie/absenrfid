@extends('layouts.admin')
@section('title', 'Tambah Siswa')
@section('content')
<div class="card-pop bg-slate-800/80 border border-slate-700 rounded-2xl p-5 max-w-xl">
  <div class="flex items-center gap-3 mb-4 pb-4 border-b border-indigo-500/25">
    <span class="w-11 h-11 rounded-2xl bg-gradient-to-br from-indigo-500 via-violet-500 to-fuchsia-500 flex items-center justify-center shadow-lg shadow-fuchsia-900/40 shrink-0">
      <svg xmlns="http://www.w3.org/2000/svg" fill="none" viewBox="0 0 24 24" stroke-width="2" stroke="currentColor" class="w-6 h-6 text-white"><path stroke-linecap="round" stroke-linejoin="round" d="M12 4.5v15m7.5-7.5h-15" /></svg>
    </span>
    <div>
      <h2 class="text-lg font-black text-white leading-tight">Tambah Siswa</h2>
      <p class="text-[11px] text-indigo-200/80">Lengkapi data siswa lalu tempel kartu RFID di kios atau isi kunci 8H10D / 6H8D.</p>
    </div>
  </div>
  @if ($errors->any())<div class="mb-4 bg-rose-500/15 border border-rose-500/40 text-rose-300 text-xs rounded-xl px-4 py-3">{{ $errors->first() }}</div>@endif
  <form id="form-siswa" method="POST" action="{{ route('siswa.store') }}" enctype="multipart/form-data" class="flex flex-col gap-4 text-sm">@csrf

    <div class="rounded-xl border border-fuchsia-500/35 bg-gradient-to-r from-indigo-950/70 via-violet-950/50 to-fuchsia-950/40 p-3">
      <label class="block text-xs mb-1" for="rfid_tag">RFID Tag (8H10D / 6H8D — tempel kartu di kios)</label>
      <input id="rfid_tag" name="rfid_tag" value="{{ old('rfid_tag') }}" required autocomplete="off" class="w-full bg-slate-900 border border-indigo-400/60 rounded-xl px-3 py-2.5 text-indigo-200 font-mono font-bold focus:outline-none focus:border-fuchsia-400" autofocus>
      <p id="rfid_warn" class="hidden mt-1 text-[11px] text-rose-300"></p>
      <p class="mt-1 text-[10px] text-indigo-200/70">Kunci utama Android: desimal little-endian (reverse byte). Varian big-endian lama tetap dikenali.</p>
    </div>
    <script>
    (function(){const f=document.getElementById('form-siswa'),el=document.getElementById('rfid_tag'),w=document.getElementById('rfid_warn');let t;async function cek(v){const r=await fetch("{{ route('siswa.cek-rfid') }}?rfid_tag="+encodeURIComponent(v),{headers:{'X-Requested-With':'XMLHttpRequest'}});return r.json();}el.addEventListener('input',()=>{clearTimeout(t);w.classList.add('hidden');t=setTimeout(async()=>{const v=el.value.trim();if(!v)return;try{const j=await cek(v);if(j.exists){w.textContent='RFID '+v+' sudah dipakai '+(j.nama||'')+' ('+(j.nisn||'')+'). Input dikosongkan, tempel kartu lain.';w.classList.remove('hidden');el.value='';el.focus();}}catch(e){}},350);});f.addEventListener('submit',async(e)=>{const v=el.value.trim();if(!v)return;e.preventDefault();try{const j=await cek(v);if(j.exists){w.textContent='RFID '+v+' sudah dipakai '+(j.nama||'')+'. Simpan dibatalkan.';w.classList.remove('hidden');el.value='';el.focus();return;}f.submit();}catch(err){f.submit();}});})();
    </script>

    <div class="rounded-xl border border-cyan-500/25 bg-gradient-to-r from-sky-950/50 to-indigo-950/50 p-3 grid grid-cols-1 sm:grid-cols-2 gap-3">
      <div><label class="block text-xs mb-1">NISN (angka, maks 10 digit)</label><input name="nisn" value="{{ old('nisn') }}" required inputmode="numeric" pattern="[0-9]{1,10}" maxlength="10" title="NISN hanya angka, maks 10 digit" oninput="this.value=this.value.replace(/[^0-9]/g,'').slice(0,10)" class="w-full bg-slate-900 border border-slate-700 rounded-xl px-3 py-2.5 text-white font-mono focus:outline-none focus:border-cyan-400"></div>
      <div><label class="block text-xs mb-1">Nama</label><input name="nama" value="{{ old('nama') }}" required class="w-full bg-slate-900 border border-slate-700 rounded-xl px-3 py-2.5 text-white focus:outline-none focus:border-cyan-400"></div>
    </div>

    <div class="rounded-xl border border-amber-500/25 bg-gradient-to-r from-amber-950/40 to-rose-950/30 p-3 grid grid-cols-1 sm:grid-cols-3 gap-3">
      <div><label class="block text-xs mb-1">Tempat Lahir (opsional)</label><input name="tempat_lahir" value="{{ old('tempat_lahir') }}" maxlength="50" placeholder="cth Bandung" class="w-full bg-slate-900 border border-slate-700 rounded-xl px-3 py-2.5 text-white focus:outline-none focus:border-amber-400"></div>
      <div><label class="block text-xs mb-1">Tanggal Lahir (opsional)</label><input type="date" name="tanggal_lahir" value="{{ old('tanggal_lahir') }}" max="{{ date('Y-m-d') }}" class="w-full bg-slate-900 border border-slate-700 rounded-xl px-3 py-2.5 text-white focus:outline-none focus:border-amber-400"></div>
      <div><label class="block text-xs mb-1">Tahun Masuk (opsional)</label><input type="number" name="tahun_masuk" value="{{ old('tahun_masuk') }}" min="2000" max="2100" placeholder="cth 2025" class="w-full bg-slate-900 border border-slate-700 rounded-xl px-3 py-2.5 text-white focus:outline-none focus:border-amber-400"></div>
    </div>

    <div class="rounded-xl border border-emerald-500/25 bg-gradient-to-r from-emerald-950/45 to-teal-950/35 p-3">
      <div class="mb-3"><label class="block text-xs mb-1">Nomor HP Orang Tua / Wali (opsional)</label><input name="no_hp_ortu" value="{{ old('no_hp_ortu') }}" inputmode="tel" maxlength="20" placeholder="cth 6281234567890" class="w-full bg-slate-900 border border-slate-700 rounded-xl px-3 py-2.5 text-white font-mono focus:outline-none focus:border-emerald-400"></div>
      <div><label class="block text-xs mb-1">Pas Foto 3x4 (opsional, jpg/png/webp maks 300 Kb, otomatis jadi WebP di storage/app/public/foto)</label><input type="file" name="foto" accept=".jpg,.jpeg,.png,.webp" class="w-full text-xs text-slate-300 file:mr-3 file:px-4 file:py-2 file:rounded-lg file:border-0 file:bg-slate-700 file:text-white"></div>
    </div>

    <div class="rounded-xl border border-violet-500/25 bg-gradient-to-r from-violet-950/50 to-fuchsia-950/35 p-3 grid grid-cols-2 gap-3">
      <div><label class="block text-xs mb-1">Kelas</label><select name="kelas_id" required class="w-full bg-slate-900 border border-slate-700 rounded-xl px-3 py-2.5 text-white focus:outline-none focus:border-violet-400"><option value="">-- Pilih kelas --</option>@foreach ($kelasList as $k)<option value="{{ $k->id }}" @selected(old('kelas_id')==$k->id)>{{ $k->nama }}</option>@endforeach</select></div>
      <div><label class="block text-xs mb-1">Gender</label><select name="gender" class="w-full bg-slate-900 border border-slate-700 rounded-xl px-3 py-2.5 text-white focus:outline-none focus:border-violet-400">
          <option value="L" @selected(old('gender')==='L' )>Laki-laki (L)</option>
          <option value="P" @selected(old('gender')==='P' )>Perempuan (P)</option>
        </select></div>
    </div>

    <div class="flex gap-2 pt-1">
      <a href="{{ route('siswa.index') }}" class="px-5 py-2.5 rounded-xl bg-slate-700 text-slate-200 text-sm font-semibold text-center">Batal</a>
      <button class="flex-1 bg-gradient-to-r from-indigo-500 via-violet-500 to-fuchsia-500 hover:brightness-110 text-white font-bold px-4 py-2.5 rounded-xl shadow-lg shadow-violet-900/30">Simpan Siswa</button>
    </div>
  </form>
</div>
@endsection
