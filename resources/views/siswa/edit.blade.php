@extends('layouts.admin')
@section('title', 'Edit Siswa')
@section('content')
<div class="card-pop bg-slate-800/80 border border-slate-700 rounded-2xl p-5 max-w-xl">
  <div class="flex items-center gap-3 mb-4 pb-4 border-b border-indigo-500/25">
    <span class="w-11 h-11 rounded-2xl bg-gradient-to-br from-amber-500 via-orange-500 to-rose-500 flex items-center justify-center shadow-lg shadow-amber-900/40 shrink-0">
      <svg xmlns="http://www.w3.org/2000/svg" fill="none" viewBox="0 0 24 24" stroke-width="1.8" stroke="currentColor" class="w-6 h-6 text-white"><path stroke-linecap="round" stroke-linejoin="round" d="m16.862 4.487 1.687-1.688a1.875 1.875 0 1 1 2.652 2.652L10.582 16.07a4.5 4.5 0 0 1-1.897 1.13L6 18l.8-2.685a4.5 4.5 0 0 1 1.13-1.897l8.932-8.931Zm0 0L19.5 7.125M18 14v4.75A2.25 2.25 0 0 1 15.75 21H5.25A2.25 2.25 0 0 1 3 18.75V8.25A2.25 2.25 0 0 1 5.25 6H10" /></svg>
    </span>
    <div>
      <h2 class="text-lg font-black text-white leading-tight">Edit Siswa</h2>
      <p class="text-[11px] text-indigo-200/80">Perbarui data siswa, kartu RFID, foto, dan kelas.</p>
    </div>
  </div>
  @if ($errors->any())<div class="mb-4 bg-rose-500/15 border border-rose-500/40 text-rose-300 text-xs rounded-xl px-4 py-3">{{ $errors->first() }}</div>@endif
  <form id="form-siswa" method="POST" action="{{ route('siswa.update', $siswa) }}" enctype="multipart/form-data" class="flex flex-col gap-4 text-sm">@csrf @method('PUT')

    <div class="rounded-xl border border-cyan-500/25 bg-gradient-to-r from-sky-950/50 to-indigo-950/50 p-3 grid grid-cols-1 sm:grid-cols-2 gap-3">
      <div><label class="block text-xs mb-1">NISN (angka, maks 10 digit)</label><input name="nisn" value="{{ old('nisn', $siswa->nisn) }}" required inputmode="numeric" pattern="[0-9]{1,10}" maxlength="10" title="NISN hanya angka, maks 10 digit" oninput="this.value=this.value.replace(/[^0-9]/g,'').slice(0,10)" class="w-full bg-slate-900 border border-slate-700 rounded-xl px-3 py-2.5 text-white font-mono focus:outline-none focus:border-cyan-400"></div>
      <div><label class="block text-xs mb-1">Nama</label><input name="nama" value="{{ old('nama', $siswa->nama) }}" required class="w-full bg-slate-900 border border-slate-700 rounded-xl px-3 py-2.5 text-white focus:outline-none focus:border-cyan-400"></div>
    </div>

    <div class="rounded-xl border border-fuchsia-500/35 bg-gradient-to-r from-indigo-950/70 via-violet-950/50 to-fuchsia-950/40 p-3">
      <label class="block text-xs mb-1" for="rfid_tag">RFID Tag (8H10D / 6H8D — little-endian)</label>
      <input id="rfid_tag" name="rfid_tag" value="{{ old('rfid_tag', $siswa->rfid_tag) }}" required autocomplete="off" class="w-full bg-slate-900 border border-indigo-400/60 rounded-xl px-3 py-2.5 text-indigo-200 font-mono font-bold focus:outline-none focus:border-fuchsia-400">
      <p id="rfid_warn" class="hidden mt-1 text-[11px] text-rose-300"></p>
    </div>
    <script>
    (function(){const f=document.getElementById('form-siswa'),el=document.getElementById('rfid_tag'),w=document.getElementById('rfid_warn');let t;async function cek(v){const r=await fetch("{{ route('siswa.cek-rfid') }}?rfid_tag="+encodeURIComponent(v)+"&ignore_id={{ $siswa->id }}",{headers:{'X-Requested-With':'XMLHttpRequest'}});return r.json();}el.addEventListener('input',()=>{clearTimeout(t);w.classList.add('hidden');t=setTimeout(async()=>{const v=el.value.trim();if(!v)return;try{const j=await cek(v);if(j.exists){w.textContent='RFID '+v+' sudah dipakai '+(j.nama||'')+'. Input dikosongkan.';w.classList.remove('hidden');el.value='';el.focus();}}catch(e){}},350);});f.addEventListener('submit',async(e)=>{const v=el.value.trim();if(!v)return;e.preventDefault();try{const j=await cek(v);if(j.exists){w.textContent='RFID '+v+' sudah dipakai '+(j.nama||'')+'. Update dibatalkan.';w.classList.remove('hidden');el.value='';el.focus();return;}f.submit();}catch(err){f.submit();}});})();
    </script>

    <div class="rounded-xl border border-amber-500/25 bg-gradient-to-r from-amber-950/40 to-rose-950/30 p-3 grid grid-cols-1 sm:grid-cols-3 gap-3">
      <div><label class="block text-xs mb-1">Tempat Lahir (opsional)</label><input name="tempat_lahir" value="{{ old('tempat_lahir', $siswa->tempat_lahir) }}" maxlength="50" placeholder="cth Bandung" class="w-full bg-slate-900 border border-slate-700 rounded-xl px-3 py-2.5 text-white focus:outline-none focus:border-amber-400"></div>
      <div><label class="block text-xs mb-1">Tanggal Lahir (opsional)</label><input type="date" name="tanggal_lahir" value="{{ old('tanggal_lahir', $siswa->tanggal_lahir ? $siswa->tanggal_lahir->format('Y-m-d') : '') }}" max="{{ date('Y-m-d') }}" class="w-full bg-slate-900 border border-slate-700 rounded-xl px-3 py-2.5 text-white focus:outline-none focus:border-amber-400"></div>
      <div><label class="block text-xs mb-1">Tahun Masuk (opsional)</label><input type="number" name="tahun_masuk" value="{{ old('tahun_masuk', $siswa->tahun_masuk) }}" min="2000" max="2100" placeholder="cth 2025" class="w-full bg-slate-900 border border-slate-700 rounded-xl px-3 py-2.5 text-white focus:outline-none focus:border-amber-400"></div>
    </div>

    <div class="rounded-xl border border-emerald-500/25 bg-gradient-to-r from-emerald-950/45 to-teal-950/35 p-3">
      <div class="mb-3"><label class="block text-xs mb-1">Nomor HP Orang Tua / Wali (opsional)</label><input name="no_hp_ortu" value="{{ old('no_hp_ortu', $siswa->no_hp_ortu) }}" inputmode="tel" maxlength="20" placeholder="cth 6281234567890" class="w-full bg-slate-900 border border-slate-700 rounded-xl px-3 py-2.5 text-white font-mono focus:outline-none focus:border-emerald-400"></div>
      <div>
        <label class="block text-xs mb-1">Pas Foto 3x4 (opsional, jpg/png/webp maks 300 Kb, otomatis jadi WebP di storage/app/public/foto)</label>
        @if ($siswa->foto_url)<div class="flex items-center gap-3 mb-2"><img src="{{ $siswa->foto_url }}" alt="Foto" class="h-16 w-12 object-cover rounded-lg bg-white/10 border border-indigo-400/40"><label class="flex items-center gap-1.5 text-xs text-slate-300 cursor-pointer"><input type="checkbox" name="hapus_foto" value="1" class="accent-rose-600"> Hapus foto</label></div>@endif
        <input type="file" name="foto" accept=".jpg,.jpeg,.png,.webp" class="w-full text-xs text-slate-300 file:mr-3 file:px-4 file:py-2 file:rounded-lg file:border-0 file:bg-slate-700 file:text-white">
      </div>
    </div>

    <div class="rounded-xl border border-violet-500/25 bg-gradient-to-r from-violet-950/50 to-fuchsia-950/35 p-3 grid grid-cols-2 gap-3">
      <div><label class="block text-xs mb-1">Kelas</label><select name="kelas_id" required class="w-full bg-slate-900 border border-slate-700 rounded-xl px-3 py-2.5 text-white focus:outline-none focus:border-violet-400"><option value="">-- Pilih kelas --</option>@foreach ($kelasList as $k)<option value="{{ $k->id }}" @selected(old('kelas_id', $siswa->kelas_id)==$k->id)>{{ $k->nama }}</option>@endforeach</select></div>
      <div><label class="block text-xs mb-1">Gender</label><select name="gender" class="w-full bg-slate-900 border border-slate-700 rounded-xl px-3 py-2.5 text-white focus:outline-none focus:border-violet-400">
          <option value="L" @selected(old('gender', $siswa->gender) === 'L')>Laki-laki (L)</option>
          <option value="P" @selected(old('gender', $siswa->gender) === 'P')>Perempuan (P)</option>
        </select></div>
    </div>

    <div class="flex gap-2 pt-1">
      <a href="{{ route('siswa.index') }}" class="px-5 py-2.5 rounded-xl bg-slate-700 text-slate-200 text-sm font-semibold text-center">Batal</a>
      <button class="flex-1 bg-gradient-to-r from-amber-500 via-orange-500 to-rose-500 hover:brightness-110 text-white font-bold px-4 py-2.5 rounded-xl shadow-lg shadow-orange-900/30">Update Siswa</button>
    </div>
  </form>
</div>
@endsection
