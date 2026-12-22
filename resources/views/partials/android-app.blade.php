@php
    $apkAndroid = [
        ['file' => 'absenrfid-v7.apk', 'varian' => 'V7', 'abi' => 'armeabi-v7a', 'label' => 'HP Android 32-bit'],
        ['file' => 'absenrfid-v8.apk', 'varian' => 'V8', 'abi' => 'arm64-v8a', 'label' => 'HP Android 64-bit (umum)'],
        ['file' => 'absenrfid-x64.apk', 'varian' => 'X64', 'abi' => 'x86_64', 'label' => 'Emulator Android'],
    ];
@endphp

<div class="mt-4 rounded-2xl border border-indigo-400/30 bg-gradient-to-br from-indigo-600 via-violet-600 to-fuchsia-600 p-5 shadow-xl">
    <div class="flex flex-col lg:flex-row lg:items-center justify-between gap-4">
        <div class="flex items-start gap-3">
            <div class="w-12 h-12 rounded-2xl bg-white/15 border border-white/20 flex items-center justify-center shrink-0">
                <svg xmlns="http://www.w3.org/2000/svg" fill="none" viewBox="0 0 24 24" stroke-width="1.8" stroke="currentColor" class="w-6 h-6 text-white">
                    <path stroke-linecap="round" stroke-linejoin="round" d="M10.5 1.5H8.25A2.25 2.25 0 0 0 6 3.75v16.5a2.25 2.25 0 0 0 2.25 2.25h7.5A2.25 2.25 0 0 0 18 20.25V3.75a2.25 2.25 0 0 0-2.25-2.25H13.5m-3 0V3h3V1.5m-3 0h3m-3 18.75h3" />
                </svg>
            </div>
            <div>
                <div class="flex flex-wrap items-center gap-2">
                    <h2 class="text-base font-bold text-white">Aplikasi Android Absen RFID</h2>
                    <span class="text-[10px] font-bold px-2 py-0.5 rounded-full bg-white/20 text-white">V.26.12.3</span>
                    <span class="text-[10px] font-bold px-2 py-0.5 rounded-full bg-emerald-300/20 text-emerald-100 border border-emerald-200/30">Update otomatis</span>
                </div>
                <p class="text-xs text-white/80 mt-1 max-w-2xl leading-relaxed">
                    Kelola siswa (tambah/edit/hapus) dan scan semua kartu NFC: mode 8H10D (4 byte) atau 6H8D (3 byte) dengan kunci utama desimal little-endian (reverse byte).
                    Varian big-endian lama tetap dikenali server. Aplikasi memeriksa pembaruan otomatis dan mengunduh APK terbaru dari GitHub Release.
                </p>
            </div>
        </div>
        <a href="https://github.com/aangwie/absenrfid/releases/latest" target="_blank" rel="noopener"
           class="inline-flex items-center justify-center gap-1.5 text-xs font-semibold text-white bg-white/15 hover:bg-white/25 border border-white/25 px-3.5 py-2 rounded-xl transition-colors shrink-0">
            <svg xmlns="http://www.w3.org/2000/svg" fill="none" viewBox="0 0 24 24" stroke-width="1.8" stroke="currentColor" class="w-4 h-4">
                <path stroke-linecap="round" stroke-linejoin="round" d="M13.5 6H5.25A2.25 2.25 0 0 0 3 8.25v10.5A2.25 2.25 0 0 0 5.25 21h10.5A2.25 2.25 0 0 0 18 18.75V10.5m-10.5 6L21 3m0 0h-5.25M21 3v5.25" />
            </svg>
            Halaman Rilis
        </a>
    </div>

    <div class="grid grid-cols-1 sm:grid-cols-3 gap-3 mt-4">
        @foreach ($apkAndroid as $apk)
            @php
                $apkPath = public_path('downloads/android/'.$apk['file']);
                $apkSize = file_exists($apkPath) ? number_format(filesize($apkPath) / 1048576, 1, ',', '.').' MB' : null;
            @endphp
            <a href="{{ asset('downloads/android/'.$apk['file']) }}" download
               class="group bg-slate-900/45 hover:bg-slate-900/65 border border-white/15 hover:border-white/35 rounded-xl p-3 flex items-center gap-3 transition-colors">
                <span class="w-9 h-9 rounded-lg bg-white/15 group-hover:bg-white/25 flex items-center justify-center shrink-0">
                    <svg xmlns="http://www.w3.org/2000/svg" fill="none" viewBox="0 0 24 24" stroke-width="1.8" stroke="currentColor" class="w-4 h-4 text-white">
                        <path stroke-linecap="round" stroke-linejoin="round" d="M3 16.5v2.25A2.25 2.25 0 0 0 5.25 21h13.5A2.25 2.25 0 0 0 21 18.75V16.5M16.5 12 12 16.5m0 0L7.5 12m4.5 4.5V3" />
                    </svg>
                </span>
                <span class="min-w-0 flex-1">
                    <span class="block text-sm font-bold text-white">{{ $apk['varian'] }} &bull; {{ $apk['abi'] }}</span>
                    <span class="block text-[11px] text-white/70">{{ $apk['label'] }}{{ $apkSize ? ' &bull; '.$apkSize : '' }}</span>
                </span>
                <svg xmlns="http://www.w3.org/2000/svg" fill="none" viewBox="0 0 24 24" stroke-width="2" stroke="currentColor" class="w-4 h-4 text-white/60 group-hover:text-white shrink-0">
                    <path stroke-linecap="round" stroke-linejoin="round" d="m8.25 4.5 7.5 7.5-7.5 7.5" />
                </svg>
            </a>
        @endforeach
    </div>

    <p class="text-[11px] text-white/65 mt-3 leading-relaxed">
        Pilih APK sesuai perangkat. Minimal Android 7.0. Jika muncul peringatan, izinkan pemasangan dari sumber ini.
        Pembaruan berikutnya bisa diunduh langsung dari menu <span class="font-semibold text-white">Akun &rarr; Cek Pembaruan</span>.
    </p>
</div>
