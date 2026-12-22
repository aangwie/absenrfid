@extends('layouts.app')
@section('title', 'Kios Absensi RFID')

@push('head')
<style>
    /* Tema kios: terang / gelap / auto.
       Palet slate di-override khusus halaman kios supaya kelas Tailwind yang sudah ada ikut berubah. */
    html[data-page="kios"][data-theme="light"] {
        --color-slate-900: #f8fafc;
        --color-slate-800: #ffffff;
        --color-slate-700: #e2e8f0;
        --color-slate-600: #cbd5e1;
        --color-slate-400: #64748b;
        --color-slate-300: #475569;
        --color-slate-200: #334155;
        --color-slate-100: #0f172a;
    }

    /* Permukaan dengan opasitas (header, kartu, input) — eksplisit agar tetap terang di semua browser. */
    html[data-page="kios"][data-theme="light"] .bg-slate-800\/90 { background-color: rgba(255, 255, 255, 0.92); }
    html[data-page="kios"][data-theme="light"] .bg-slate-800\/80 { background-color: rgba(255, 255, 255, 0.85); }
    html[data-page="kios"][data-theme="light"] .bg-slate-800\/70 { background-color: rgba(255, 255, 255, 0.75); }
    html[data-page="kios"][data-theme="light"] .bg-slate-900\/90 { background-color: rgba(248, 250, 252, 0.95); }
    html[data-page="kios"][data-theme="light"] .bg-slate-900\/80 { background-color: rgba(248, 250, 252, 0.90); }
    html[data-page="kios"][data-theme="light"] .bg-slate-600\/40 { background-color: rgba(203, 213, 225, 0.50); }
    html[data-page="kios"][data-theme="light"] .border-slate-700\/80 { border-color: rgba(226, 232, 240, 0.90); }

    /* Latar halaman kios saat tema terang. */
    html[data-page="kios"][data-theme="light"] body.app-shell {
        background:
            radial-gradient(900px 520px at 8% -10%, rgba(99, 102, 241, 0.18), transparent 60%),
            radial-gradient(820px 500px at 100% 0%, rgba(217, 70, 239, 0.15), transparent 55%),
            radial-gradient(800px 580px at 50% 110%, rgba(6, 182, 212, 0.15), transparent 60%),
            linear-gradient(135deg, #f8fafc 0%, #eef2ff 45%, #fdf2f8 100%);
        background-attachment: fixed;
    }

    /* Tema terang: tiap kartu punya gradasi warna lembut. */
    html[data-page="kios"][data-theme="light"] .kios-card-header {
        background-color: #eef2ff;
        background-image: linear-gradient(120deg, #eef2ff 0%, #e0e7ff 42%, #fae8ff 100%);
        border-color: #c7d2fe;
    }
    html[data-page="kios"][data-theme="light"] .kios-stat-0 { background-image: linear-gradient(135deg, #eef2ff, #e0e7ff 55%, #f5d0fe); border-color: #c7d2fe; }
    html[data-page="kios"][data-theme="light"] .kios-stat-1 { background-image: linear-gradient(135deg, #ecfdf5, #d1fae5 55%, #cffafe); border-color: #a7f3d0; }
    html[data-page="kios"][data-theme="light"] .kios-stat-2 { background-image: linear-gradient(135deg, #eff6ff, #dbeafe 55%, #e0e7ff); border-color: #bfdbfe; }
    html[data-page="kios"][data-theme="light"] .kios-stat-3 { background-image: linear-gradient(135deg, #fffbeb, #ffedd5 55%, #ffe4e6); border-color: #fde68a; }
    html[data-page="kios"][data-theme="light"] .kios-card-tap { background-color: #f0f9ff; background-image: linear-gradient(145deg, #f0f9ff, #e0f2fe 55%, #ede9fe); border-color: #bae6fd; }
    html[data-page="kios"][data-theme="light"] .kios-card-scan { background-color: #faf5ff; background-image: linear-gradient(145deg, #faf5ff, #f3e8ff 55%, #fce7f3); border-color: #e9d5ff; }
    html[data-page="kios"][data-theme="light"] .kios-card-scan.kios-scan-ok { background-color: #f0fdfa; background-image: linear-gradient(145deg, #f0fdfa, #ccfbf1 55%, #dcfce7); border-color: #5eead4; }
    html[data-page="kios"][data-theme="light"] .kios-card-scan.kios-scan-err { background-color: #fff1f2; background-image: linear-gradient(145deg, #fff1f2, #ffe4e6 55%, #fef2f2); border-color: #fda4af; }
    html[data-page="kios"][data-theme="light"] .kios-card-table { background-color: #f1f5f9; background-image: linear-gradient(145deg, #ffffff, #f1f5f9 55%, #eef2ff); border-color: #c7d2fe; }

    /* Warna teks aksen disesuaikan agar tetap terbaca di latar terang. */
    html[data-page="kios"][data-theme="light"] .text-white { color: #0f172a; }
    html[data-page="kios"][data-theme="light"] .text-blue-400 { color: #1d4ed8; }
    html[data-page="kios"][data-theme="light"] .text-indigo-300,
    html[data-page="kios"][data-theme="light"] .text-indigo-400 { color: #4338ca; }
    html[data-page="kios"][data-theme="light"] .text-emerald-300,
    html[data-page="kios"][data-theme="light"] .text-emerald-400 { color: #047857; }
    html[data-page="kios"][data-theme="light"] .text-amber-400 { color: #b45309; }
    html[data-page="kios"][data-theme="light"] .text-rose-200,
    html[data-page="kios"][data-theme="light"] .text-rose-300 { color: #be123c; }
    html[data-page="kios"][data-theme="light"] .text-rose-200\/80 { color: rgba(190, 18, 60, 0.85); }
    html[data-page="kios"][data-theme="light"] .text-sky-300 { color: #0369a1; }

    /* Teks putih tetap putih pada tombol/badge berlatar warna solid. */
    html[data-page="kios"][data-theme="light"] .bg-indigo-600.text-white,
    html[data-page="kios"][data-theme="light"] .bg-indigo-500.text-white { color: #ffffff; }

    /* Bayangan lebih lembut untuk tema terang. */
    html[data-page="kios"][data-theme="light"] .shadow-xl {
        box-shadow: 0 20px 40px -24px rgba(15, 23, 42, 0.35);
    }

    /* ==== Tema colorful kios (V.26.12.2) ==== */
    html[data-page="kios"] .kios-card-header {
        position: relative;
        overflow: hidden;
        background-image: linear-gradient(120deg, rgba(30, 27, 75, 0.94) 0%, rgba(49, 46, 129, 0.86) 45%, rgba(88, 28, 135, 0.76) 100%);
        border-color: rgba(165, 180, 252, 0.34);
        box-shadow: 0 18px 46px rgba(2, 6, 23, 0.45), inset 0 1px 0 rgba(255, 255, 255, 0.08);
    }
    html[data-page="kios"] .kios-icon {
        background-image: linear-gradient(135deg, #4f46e5, #7c3aed 50%, #db2777);
        box-shadow: 0 14px 32px rgba(147, 51, 234, 0.48);
    }
    html[data-page="kios"] .kios-card-header::before {
        content: '';
        position: absolute;
        left: 0;
        right: 0;
        top: 0;
        height: 3px;
        background: linear-gradient(90deg, #6366f1, #d946ef, #f59e0b, #10b981, #06b6d4);
    }
    html[data-page="kios"] .kios-stat {
        position: relative;
        overflow: hidden;
        border-radius: 1rem;
        border: 1px solid rgba(255, 255, 255, 0.16);
        box-shadow: 0 14px 34px rgba(2, 6, 23, 0.36);
    }
    html[data-page="kios"] .kios-stat::after {
        content: '';
        position: absolute;
        right: -1.25rem;
        top: -1.5rem;
        width: 5rem;
        height: 5rem;
        border-radius: 999px;
        background: rgba(255, 255, 255, 0.14);
    }
    html[data-page="kios"] .kios-stat-0 { background-image: linear-gradient(135deg, #4f46e5, #7c3aed 55%, #c026d3); }
    html[data-page="kios"] .kios-stat-1 { background-image: linear-gradient(135deg, #059669, #0d9488 55%, #06b6d4); }
    html[data-page="kios"] .kios-stat-2 { background-image: linear-gradient(135deg, #0284c7, #2563eb 55%, #4f46e5); }
    html[data-page="kios"] .kios-stat-3 { background-image: linear-gradient(135deg, #d97706, #f97316 55%, #e11d48); }
    html[data-page="kios"] .kios-stat-label {
        color: rgba(255, 255, 255, 0.82);
        font-weight: 700;
        text-transform: uppercase;
        letter-spacing: 0.04em;
    }
    html[data-page="kios"] .kios-stat-value {
        color: #ffffff;
        text-shadow: 0 2px 8px rgba(2, 6, 23, 0.35);
    }
    html[data-page="kios"][data-theme="light"] .kios-stat {
        border-color: rgba(148, 163, 184, 0.35);
        box-shadow: 0 14px 30px -18px rgba(30, 27, 75, 0.35);
    }
    html[data-page="kios"][data-theme="light"] .kios-stat::after {
        background: rgba(99, 102, 241, 0.10);
    }
    html[data-page="kios"][data-theme="light"] .kios-stat-label {
        color: #475569;
    }
    html[data-page="kios"][data-theme="light"] .kios-stat-value {
        color: #1e1b4b;
        text-shadow: none;
    }

    html[data-page="kios"] .kios-card-tap,
    html[data-page="kios"] .kios-card-scan,
    html[data-page="kios"] .kios-card-table {
        position: relative;
        overflow: hidden;
        border-radius: 1.25rem;
        border: 1px solid rgba(129, 140, 248, 0.34);
        background-image: linear-gradient(145deg, rgba(30, 41, 59, 0.94), rgba(49, 46, 129, 0.6) 55%, rgba(88, 28, 135, 0.42));
        box-shadow: 0 16px 42px rgba(2, 6, 23, 0.38), inset 0 1px 0 rgba(255, 255, 255, 0.07);
    }
    html[data-page="kios"] .kios-card-tap::before,
    html[data-page="kios"] .kios-card-scan::before,
    html[data-page="kios"] .kios-card-table::before {
        content: '';
        position: absolute;
        left: 0;
        right: 0;
        top: 0;
        height: 3px;
        z-index: 1;
    }
    html[data-page="kios"] .kios-card-tap::before { background: linear-gradient(90deg, #06b6d4, #3b82f6, #8b5cf6); }
    html[data-page="kios"] .kios-card-scan::before { background: linear-gradient(90deg, #d946ef, #f472b6, #fb7185); }
    html[data-page="kios"] .kios-card-table::before { background: linear-gradient(90deg, #6366f1, #10b981, #f59e0b); }
    html[data-page="kios"] .kios-card-scan.kios-scan-ok {
        border-color: rgba(16, 185, 129, 0.65);
        box-shadow: 0 0 0 3px rgba(16, 185, 129, 0.16), 0 16px 42px rgba(2, 6, 23, 0.38);
    }
    html[data-page="kios"] .kios-card-scan.kios-scan-err {
        border-color: rgba(244, 63, 94, 0.65);
        box-shadow: 0 0 0 3px rgba(244, 63, 94, 0.16), 0 16px 42px rgba(2, 6, 23, 0.38);
    }
    html[data-page="kios"][data-theme="light"] .kios-card-tap,
    html[data-page="kios"][data-theme="light"] .kios-card-scan,
    html[data-page="kios"][data-theme="light"] .kios-card-table {
        box-shadow: 0 16px 36px -22px rgba(30, 27, 75, 0.4), inset 0 1px 0 rgba(255, 255, 255, 0.7);
    }

    /* Tombol & input colorful */
    html[data-page="kios"] .kios-btn-primary {
        background-image: linear-gradient(135deg, #4f46e5, #7c3aed 55%, #c026d3);
        color: #ffffff;
        font-weight: 700;
        box-shadow: 0 8px 20px rgba(124, 58, 237, 0.38);
        transition: transform 0.16s ease, filter 0.16s ease;
    }
    html[data-page="kios"] .kios-btn-primary:hover:not(:disabled) {
        transform: translateY(-1px);
        filter: brightness(1.08);
    }
    html[data-page="kios"] .kios-btn-primary:disabled {
        opacity: 0.45;
        cursor: not-allowed;
        box-shadow: none;
    }
    html[data-page="kios"] .kios-btn-ghost {
        background-image: linear-gradient(135deg, rgba(99, 102, 241, 0.26), rgba(217, 70, 239, 0.20));
        border: 1px solid rgba(165, 180, 252, 0.42);
        color: #e0e7ff;
        font-weight: 700;
        transition: transform 0.16s ease, filter 0.16s ease;
    }
    html[data-page="kios"] .kios-btn-ghost:hover:not(:disabled) {
        transform: translateY(-1px);
        filter: brightness(1.12);
    }
    html[data-page="kios"] .kios-btn-ghost:disabled {
        opacity: 0.45;
        cursor: not-allowed;
    }
    html[data-page="kios"][data-theme="light"] .kios-btn-ghost {
        background-image: linear-gradient(135deg, #eef2ff, #fae8ff);
        border-color: #c7d2fe;
        color: #4338ca;
    }
    html[data-page="kios"] input.kios-input {
        background: linear-gradient(135deg, rgba(15, 23, 42, 0.94), rgba(30, 27, 75, 0.82)) !important;
        border-color: rgba(129, 140, 248, 0.55) !important;
        color: #f8fafc !important;
        box-shadow: inset 0 1px 2px rgba(2, 6, 23, 0.45);
    }
    html[data-page="kios"] input.kios-input:focus {
        border-color: #e879f9 !important;
        box-shadow: 0 0 0 3px rgba(217, 70, 239, 0.22), 0 0 18px rgba(99, 102, 241, 0.2);
        outline: none;
    }
    html[data-page="kios"] input.kios-input::placeholder {
        color: #94a3b8 !important;
    }
    html[data-page="kios"][data-theme="light"] input.kios-input {
        background: #ffffff !important;
        border-color: #c7d2fe !important;
        color: #0f172a !important;
    }
    html[data-page="kios"] .kios-card-table thead tr {
        background-image: linear-gradient(90deg, rgba(49, 46, 129, 0.85), rgba(15, 23, 42, 0.9) 55%, rgba(88, 28, 135, 0.72));
    }
    html[data-page="kios"][data-theme="light"] .kios-card-table thead tr {
        background-image: linear-gradient(90deg, #eef2ff, #e0e7ff 55%, #fae8ff);
    }
    html[data-page="kios"] .kios-card-table tbody tr:hover {
        background-image: linear-gradient(90deg, rgba(99, 102, 241, 0.16), rgba(217, 70, 239, 0.09));
    }
    html[data-page="kios"][data-theme="light"] .kios-card-table tbody tr:hover {
        background-image: linear-gradient(90deg, rgba(99, 102, 241, 0.08), rgba(217, 70, 239, 0.06));
    }
    html[data-page="kios"] .kios-pagination-active {
        background-image: linear-gradient(135deg, #4f46e5, #7c3aed 55%, #c026d3);
        border-color: transparent !important;
        color: #ffffff !important;
        box-shadow: 0 6px 16px rgba(124, 58, 237, 0.36);
    }
    html[data-page="kios"] .kios-theme-active {
        background-image: linear-gradient(135deg, #4f46e5, #7c3aed 55%, #c026d3);
        color: #ffffff !important;
        box-shadow: 0 6px 14px rgba(124, 58, 237, 0.34);
    }
</style>
<script>
    (function () {
        var mode = 'auto';
        try { mode = localStorage.getItem('kios-theme') || 'auto'; } catch (e) {}
        if (mode !== 'light' && mode !== 'dark' && mode !== 'auto') mode = 'auto';
        var gelap = mode === 'dark' || (mode === 'auto' && window.matchMedia('(prefers-color-scheme: dark)').matches);
        var el = document.documentElement;
        el.dataset.page = 'kios';
        el.dataset.mode = mode;
        el.dataset.theme = gelap ? 'dark' : 'light';
    })();
</script>
@endpush

@section('content')
<div id="kios-root" class="min-h-screen p-3 sm:p-6 flex flex-col gap-6"></div>
<script>
    window.__SISWA__ = @json($siswas);
    window.__RENTANG__ = @json($rentang ?? []);
    window.__BOLEH_AWAL__ = {{ ($boleh ?? true) ? 'true' : 'false' }};
    // Dipakai untuk memuat ulang kios saat berganti hari agar jadwal harian terbaru dipakai.
    window.__KIOS_TANGGAL__ = new Date().toDateString();
    window.__JADWAL_HASH__ = @json(md5(json_encode($rentang ?? [])));
</script>
@include('partials.nfc-helper')
<script src="https://unpkg.com/react@18/umd/react.production.min.js"></script><script src="https://unpkg.com/react-dom@18/umd/react-dom.production.min.js"></script>
<script src="https://unpkg.com/htm@3/dist/htm.umd.js"></script>
<script>
    const html = htm.bind(React.createElement);
    const {
        useState,
        useEffect,
        useRef
    } = React;
    const nowStr = () => new Date().toTimeString().split(' ')[0];
    const R = window.__RENTANG__ || {};
    const dalam = (jam, mulai, selesai) => { const j = (jam || '').slice(0, 5); return mulai && selesai && j >= mulai && j <= selesai; };
    const bolehJam = (jam) => dalam(jam, R.masuk_mulai, R.masuk_selesai) || dalam(jam, R.terlambat_mulai, R.terlambat_selesai) || dalam(jam, R.pulang_mulai, R.pulang_selesai);

    // Nomor halaman yang tampil: maks 5 nomor di sekitar halaman aktif + elipsis.
    function nomorHalaman(aktif, total) {
        const jendela = 5;
        let mulai = Math.max(1, aktif - Math.floor(jendela / 2));
        let selesai = Math.min(total, mulai + jendela - 1);
        mulai = Math.max(1, selesai - jendela + 1);
        const hasil = [];
        if (mulai > 1) {
            hasil.push(1);
            if (mulai > 2) hasil.push('…');
        }
        for (let n = mulai; n <= selesai; n++) hasil.push(n);
        if (selesai < total) {
            if (selesai < total - 1) hasil.push('…');
            hasil.push(total);
        }
        return hasil;
    }

    function App() {
        const [students, setStudents] = useState(window.__SISWA__ || []);
        const [rfid, setRfid] = useState('');
        const [scan, setScan] = useState(null);
        const [clock, setClock] = useState(new Date());
        const [query, setQuery] = useState('');
        const [page, setPage] = useState(1);
        const [nfcMsg, setNfcMsg] = useState('');
        const [nfcBusy, setNfcBusy] = useState(false);
        const [mode, setMode] = useState(function () {
            try {
                const m = localStorage.getItem('kios-theme');
                return (m === 'light' || m === 'dark' || m === 'auto') ? m : 'auto';
            } catch (e) { return 'auto'; }
        });
        const nfcOk = typeof window !== 'undefined' && window.NfcHelper && window.NfcHelper.supported();
        function scanNfc() {
            if (!window.NfcHelper || !window.NfcHelper.supported()) { setNfcMsg('Perangkat/browser tidak mendukung Web NFC. Gunakan reader USB/OTG.'); return; }
            setNfcBusy(true);
            setNfcMsg('Jangan pindah aplikasi — tempelkan kartu ke HP sekarang...');
            window.NfcHelper.read().then(function (tag) { setNfcMsg(''); tap(tag); }).catch(function (err) { setNfcMsg(window.NfcHelper.pesanError(err)); }).finally(function () { setNfcBusy(false); });
        }
        const perPage = 5;
        const ref = useRef(null);
        const jamNow = clock.toTimeString().split(' ')[0];
        const boleh = bolehJam(jamNow);
        const jamBuka = (R.masuk_mulai || '06:30') + '–' + (R.pulang_selesai || '14:30');
        useEffect(() => {
            const t = setInterval(() => setClock(new Date()), 1000);
            return () => clearInterval(t);
        }, []);
        useEffect(() => {
            const mq = window.matchMedia('(prefers-color-scheme: dark)');
            const terapkan = () => {
                const gelap = mode === 'dark' || (mode === 'auto' && mq.matches);
                const el = document.documentElement;
                el.dataset.page = 'kios';
                el.dataset.mode = mode;
                el.dataset.theme = gelap ? 'dark' : 'light';
                try { localStorage.setItem('kios-theme', mode); } catch (e) {}
            };
            terapkan();
            const onSistemBerubah = () => { if (mode === 'auto') terapkan(); };
            if (mq.addEventListener) mq.addEventListener('change', onSistemBerubah);
            else mq.addListener(onSistemBerubah);
            return () => {
                if (mq.removeEventListener) mq.removeEventListener('change', onSistemBerubah);
                else mq.removeListener(onSistemBerubah);
            };
        }, [mode]);
        useEffect(() => {
            const f = setInterval(() => {
                if (ref.current && document.activeElement !== ref.current && !ref.current.disabled) ref.current.focus();
            }, 1500);
            return () => clearInterval(f);
        }, []);
        useEffect(() => {
            const p = setInterval(() => {
                // Lewat tengah malam: muat ulang agar jadwal hari baru langsung berlaku.
                if (new Date().toDateString() !== window.__KIOS_TANGGAL__) { location.reload(); return; }
                fetch('/', { headers: { 'Accept': 'application/json' }, cache: 'no-store' }).then(function (r) {
                    // Jadwal hari ini diubah admin: muat ulang agar rentang jam ikut terbarui.
                    const h = r.headers.get('X-Jadwal-Absensi');
                    if (h && window.__JADWAL_HASH__ && h !== window.__JADWAL_HASH__) { location.reload(); return null; }
                    return r.json();
                }).then(function (d) { if (Array.isArray(d)) setStudents(d); }).catch(() => {});
            }, 5000);
            return () => clearInterval(p);
        }, []);

        function tap(tagRaw) {
            const tag = (tagRaw || '').trim();
            if (!tag) return;
            const jam = nowStr();
            if (!bolehJam(jam)) {
                setScan({ ok: false, pesan: 'Di luar jam absensi (' + jam + '). Jam buka ' + (R.masuk_mulai || '') + '-' + (R.pulang_selesai || '') + '.' });
                setRfid('');
                return;
            }
            // Tap hanya menerima kode RFID; NISN ditolak.
            const i = students.findIndex(s => s.rfid_tag === tag);
            if (i === -1) {
                const pakaiNisn = students.some(s => s.nisn === tag);
                setScan({
                    ok: false,
                    pesan: pakaiNisn ? 'NISN tidak boleh dipakai untuk absensi. Tempel kartu RFID.' : 'Kartu [' + tag + '] tidak terdaftar!'
                });
                setRfid('');
                return;
            }
            const s = students[i],
                next = students.slice();
            if (!s.jam_masuk) {
                const telat = dalam(jam, R.terlambat_mulai, R.terlambat_selesai);
                next[i] = Object.assign({}, s, {
                    jam_masuk: jam,
                    status_masuk: telat ? 'Terlambat' : 'Tepat Waktu'
                });
                setScan({
                    ok: true,
                    type: 'MASUK',
                    nama: s.nama,
                    jam,
                    status: next[i].status_masuk
                });
            } else if (!s.jam_pulang) {
                next[i] = Object.assign({}, s, {
                    jam_pulang: jam,
                    status_pulang: 'Selesai'
                });
                setScan({
                    ok: true,
                    type: 'PULANG',
                    nama: s.nama,
                    jam,
                    status: 'Selesai'
                });
            } else {
                setScan({
                    ok: false,
                    pesan: s.nama + ' sudah tap masuk & pulang.'
                });
                setRfid('');
                return;
            }
            const prev = students;
            // ponytail: kios optimis lokal, DB sinkron via /tap; tambah retry queue bila offline.
            setStudents(next);
            setRfid('');
            fetch('/tap', { method: 'POST', headers: { 'Content-Type': 'application/json', 'X-CSRF-TOKEN': (document.querySelector('meta[name="csrf-token"]') || {}).content || '', 'Accept': 'application/json' }, body: JSON.stringify({ tag }) }).then(function (r) { return r.json(); }).then(function (d) { if (!d || !d.ok) { setStudents(prev); setScan({ ok: false, pesan: (d && d.pesan) || 'Tap ditolak server.' }); } }).catch(function () {});
        }

        // Status siswa saat ini untuk ditampilkan di bawah kolom Kelas.
        function statusSiswa(s) {
            if (s.jam_pulang) return { teks: 'Pulang', warna: 'text-indigo-300' };
            if (s.status_masuk === 'Terlambat') return { teks: 'Terlambat', warna: 'text-amber-300' };
            if (s.jam_masuk) return { teks: 'Tepat Waktu', warna: 'text-emerald-300' };
            if (s.status_masuk === 'Tanpa Keterangan') return { teks: 'Tanpa Keterangan', warna: 'text-slate-400' };
            if (s.status_masuk === 'Sakit' || s.status_masuk === 'Izin' || s.status_masuk === 'Ijin') return { teks: s.status_masuk, warna: 'text-sky-300' };
            return { teks: 'Belum Absen', warna: 'text-slate-500' };
        }

        const masuk = students.filter(s => s.jam_masuk).length;
        const pulang = students.filter(s => s.jam_pulang).length;
        const telat = students.filter(s => s.status_masuk === 'Terlambat').length;
        const q = query.toLowerCase();
        const cocok = students.filter(s => !q || s.nama.toLowerCase().includes(q) || s.nisn.includes(q) || s.rfid_tag.includes(q) || (s.kelas || '').toLowerCase().includes(q));
        // Absen terbaru otomatis tampil paling atas; yang belum absen tetap urut kelas/nama.
        const waktuTerakhir = s => s.jam_pulang || s.jam_masuk || '';
        const filtered = cocok.slice().sort((a, b) => {
            const ta = waktuTerakhir(a),
                tb = waktuTerakhir(b);
            if (ta && tb) return tb.localeCompare(ta);
            if (ta) return -1;
            if (tb) return 1;
            return 0;
        });
        const totalPages = Math.max(1, Math.ceil(filtered.length / perPage));
        const safePage = Math.min(page, totalPages);
        const rows = filtered.slice((safePage - 1) * perPage, safePage * perPage);
        const dariData = filtered.length ? (safePage - 1) * perPage + 1 : 0;
        const sampaiData = Math.min(safePage * perPage, filtered.length);
        return html`<div className="flex flex-col gap-6">
    <header className="kios-card-header bg-slate-800/90 border border-slate-700 rounded-2xl p-4 sm:p-6 shadow-xl flex flex-col lg:flex-row items-center justify-between gap-4">
      <div className="flex items-center gap-4">
        <div className="kios-icon w-14 h-14 rounded-2xl flex items-center justify-center shrink-0"><span className="w-3 h-3 rounded-full bg-white animate-pulse"></span></div>
        <div><p className="text-[11px] font-semibold text-blue-400">USB HID RFID Reader</p>
        <h1 className="text-xl sm:text-2xl font-bold text-white">Sistem Absensi Siswa RFID</h1>
        <p className="text-slate-400 text-xs sm:text-sm">${clock.toLocaleDateString('id-ID', { weekday: 'long', day: 'numeric', month: 'long', year: 'numeric' })} • <span className="font-mono font-bold text-indigo-300">${clock.toLocaleTimeString('id-ID')} WIB</span></p></div>
      </div>
      <div className="flex flex-wrap items-center justify-center gap-2">
        <div role="radiogroup" aria-label="Mode tampilan" className="flex items-center gap-1 bg-slate-900/80 border border-slate-700 rounded-xl p-1">
          ${[['light', 'Terang'], ['dark', 'Gelap'], ['auto', 'Auto']].map(function (opt) {
            const aktif = mode === opt[0];
            return html`<label key=${opt[0]} title=${'Mode ' + opt[1]} className=${'cursor-pointer select-none px-3 py-1.5 rounded-lg text-[11px] font-semibold transition-colors focus-within:ring-2 focus-within:ring-indigo-500/40 ' + (aktif ? 'kios-theme-active' : 'text-slate-300')}>
              <input type="radio" name="kios-theme" value=${opt[0]} checked=${aktif} onChange=${function () { setMode(opt[0]); }} className="sr-only" />
              ${opt[1]}
            </label>`;
          })}
        </div>
        <a href="/login" className="kios-btn-ghost text-xs font-semibold px-4 py-2.5 rounded-xl">Login Admin</a>
      </div>
    </header>
    <div className="grid grid-cols-2 lg:grid-cols-4 gap-3">
      ${[['Total Siswa', students.length, '👥'], ['Masuk', masuk, '🟢'], ['Pulang', pulang, '🏠'], ['Terlambat', telat, '⏰']].map((c, i) => html`<div key=${c[0]} className=${'kios-stat kios-stat-' + i + ' p-4'}><div className="flex items-start justify-between gap-2"><p className="kios-stat-label text-[11px]">${c[0]}</p><span className="text-base leading-none drop-shadow">${c[2]}</span></div><h3 className="kios-stat-value text-2xl font-black mt-1.5">${c[1]}</h3></div>`)}
    </div>
    <div className="grid grid-cols-1 lg:grid-cols-3 gap-6">
      <div className="kios-card-tap lg:col-span-2 bg-slate-800 border border-slate-700 rounded-2xl p-5">
        <h2 className="font-semibold text-white mb-1">Area Tap Reader RFID USB</h2>
        <p className="text-xs text-slate-400 mb-3">Tempelkan kartu pada reader USB — ID terbaca otomatis sebagai keyboard + Enter. Di HP Android (Chrome) bisa juga pakai tombol Scan NFC HP. Jam buka ${jamBuka}.</p>
        ${boleh ? null : html`<div className="bg-rose-500/15 border border-rose-500/40 text-rose-200 text-xs rounded-xl px-4 py-3 mb-3">Di luar jam absensi (${jamNow}). Input dikunci — jam buka ${jamBuka}.</div>`}
        <form onSubmit=${e => { e.preventDefault(); tap(rfid); }} className="relative">
          <input ref=${ref} type="password" autoComplete="off" spellCheck="false" value=${rfid} onInput=${e => setRfid(e.target.value)} placeholder=${boleh ? 'Tempelkan kartu RFID di sini...' : 'Di luar jam absensi — input dikunci...'} disabled=${!boleh}
            className=${'kios-input w-full border-2 rounded-xl px-4 py-3.5 font-mono ' + (boleh ? '' : 'opacity-50 cursor-not-allowed')} />
          <button disabled=${!boleh} className="kios-btn-primary absolute right-2 top-1/2 -translate-y-1/2 text-xs px-4 py-2 rounded-lg">Proses Tap</button>
        </form>
        ${nfcOk ? html`<button onClick=${scanNfc} disabled=${!boleh || nfcBusy} className="kios-btn-ghost mt-2 w-full text-xs px-4 py-2.5 rounded-xl">${nfcBusy ? 'Menunggu kartu ditempel...' : 'Scan NFC HP'}</button>` : null}
        ${nfcMsg ? html`<p className="text-[11px] text-slate-400 mt-2">${nfcMsg}</p>` : null}
      </div>
      <div className=${'kios-card-scan bg-slate-800 border border-slate-700 rounded-2xl p-5 text-center' + (scan ? (scan.ok ? ' kios-scan-ok' : ' kios-scan-err') : '')}>
        ${scan ? (scan.ok ? html`<div><p className="text-xs font-bold px-3 py-1 rounded-full inline-block ${scan.type === 'MASUK' ? 'bg-emerald-500 text-slate-950' : 'bg-indigo-500 text-white'}">ABSEN ${scan.type} • ${scan.jam}</p><h4 className="font-bold text-white mt-2">${scan.nama}</h4><p className="text-xs text-slate-400">${scan.status}</p></div>`
          : html`<div><p className="font-bold text-rose-300">Gagal</p><p className="text-xs text-rose-200/80 mt-1">${scan.pesan}</p></div>`)
        : html`<div className="border-2 border-dashed border-slate-700 rounded-xl p-6 text-slate-500 text-sm">Siap menunggu tap RFID USB...</div>`}
        <p className="text-[11px] text-slate-500 mt-3">Gunakan reader USB fisik, OTG di HP, atau Scan NFC HP (Chrome Android).</p>
      </div>
    </div>
    <div className="kios-card-table bg-slate-800/80 border border-slate-700 rounded-2xl p-5">
      <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-3 mb-3">
        <h2 className="font-semibold text-white">Data Siswa Hari Ini <span className="text-[11px] font-normal text-slate-500">· absen terbaru di atas</span></h2>
        <input value=${query} onInput=${e => { setQuery(e.target.value); setPage(1); }} placeholder="Cari nama / NISN / RFID / kelas..."
          className="kios-input w-full sm:w-64 border rounded-xl px-3 py-2 text-xs" />
      </div>
      <div className="overflow-x-auto"><table className="w-full text-xs"><thead><tr className="text-slate-400 border-b border-slate-700"><th className="text-left py-2 px-2">Nama / NISN</th><th className="text-left py-2 px-2">Kelas</th><th className="text-center py-2 px-2">Masuk</th><th className="text-center py-2 px-2">Pulang</th><th className="text-center py-2 px-2">Status</th></tr></thead>
      <tbody>${rows.length ? rows.map(s => { const st = (s.status_masuk === 'Sakit' || s.status_masuk === 'Izin' || s.status_masuk === 'Ijin') ? html`<span className="bg-sky-500/20 text-sky-300 border border-sky-500/40 px-2 py-0.5 rounded-full text-[11px]">${s.status_masuk}</span>` : s.status_masuk === 'Tanpa Keterangan' ? html`<span className="bg-slate-600/40 text-slate-300 border border-slate-600 px-2 py-0.5 rounded-full text-[11px]">Tanpa Keterangan</span>` : s.jam_pulang ? html`<span className="bg-indigo-500/20 text-indigo-300 px-2 py-0.5 rounded-full text-[11px]">Pulang</span>` : (s.jam_masuk || s.status_masuk === 'Di Sekolah') ? html`<span className="bg-emerald-500/20 text-emerald-300 px-2 py-0.5 rounded-full text-[11px]">Di Sekolah</span>` : html`<span className="bg-rose-500/20 text-rose-300 px-2 py-0.5 rounded-full text-[11px]">Belum Absen</span>`; const ss = statusSiswa(s); return html`<tr key=${s.nisn} className="border-b border-slate-700/50"><td className="py-2.5 px-2"><div className="font-semibold text-white">${s.nama}</div><div className="font-mono text-slate-500 text-[11px]">${s.nisn}</div></td><td className="py-2.5 px-2 text-slate-300"><div>${s.kelas}</div><div className=${'text-[11px] font-semibold ' + ss.warna}>${ss.teks}</div></td><td className="py-2.5 px-2 text-center font-mono text-emerald-300">${s.jam_masuk || '-'}</td><td className="py-2.5 px-2 text-center font-mono text-indigo-300">${s.jam_pulang || '-'}</td><td className="py-2.5 px-2 text-center">${st}</td></tr>`; }) : html`<tr><td colSpan="5" className="py-8 text-center text-slate-500">Tidak ada data cocok.</td></tr>`}</tbody></table></div>
      <div className="flex flex-wrap items-center justify-between gap-2 mt-3 text-xs text-slate-400">
        <span>Menampilkan ${dariData}–${sampaiData} dari ${filtered.length} data</span>
        <div className="flex flex-wrap gap-1">
          <button disabled=${safePage <= 1} onClick=${() => setPage(safePage - 1)} aria-label="Sebelumnya" className="inline-flex items-center px-2.5 py-1.5 rounded-lg bg-slate-900 border border-slate-700 disabled:opacity-40"><svg xmlns="http://www.w3.org/2000/svg" fill="none" viewBox="0 0 24 24" strokeWidth="2" stroke="currentColor" className="w-4 h-4"><path strokeLinecap="round" strokeLinejoin="round" d="M15.75 19.5 8.25 12l7.5-7.5" /></svg></button>
          ${nomorHalaman(safePage, totalPages).map((n, i) => n === '…'
            ? html`<span key=${'e' + i} className="px-2 py-1.5 text-slate-500">…</span>`
            : html`<button key=${'p' + n} onClick=${() => setPage(n)} className=${'px-3 py-1.5 rounded-lg border ' + (n === safePage ? 'kios-pagination-active' : 'bg-slate-900 border-slate-700')}>${n}</button>`)}
          <button disabled=${safePage >= totalPages} onClick=${() => setPage(safePage + 1)} aria-label="Berikutnya" className="inline-flex items-center px-2.5 py-1.5 rounded-lg bg-slate-900 border border-slate-700 disabled:opacity-40"><svg xmlns="http://www.w3.org/2000/svg" fill="none" viewBox="0 0 24 24" strokeWidth="2" stroke="currentColor" className="w-4 h-4"><path strokeLinecap="round" strokeLinejoin="round" d="m8.25 4.5 7.5 7.5-7.5 7.5" /></svg></button>
        </div>
      </div>
    </div>
    <footer className="text-center text-xs text-slate-500 py-2 border-t border-slate-800">SMP Smart School — Dev. By Aang Wirawan</footer>
  </div>`;
    }
    ReactDOM.createRoot(document.getElementById('kios-root')).render(React.createElement(App));
</script>
@endsection