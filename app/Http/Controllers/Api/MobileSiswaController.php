<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Absensi;
use App\Models\Kelas;
use App\Models\Pengaturan;
use App\Models\Siswa;
use App\Support\FotoWebp;
use App\Support\RfidTag;
use App\Support\WaktuAbsensi;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;
use Illuminate\Validation\ValidationException;

/**
 * CRUD siswa untuk aplikasi Android (mobile-app).
 *
 * RFID memakai kunci utama desimal little-endian hasil scan NFC HP (8H10D /
 * 6H8D). Varian big-endian lama tetap dikenali lewat RfidTag saat cek duplikat.
 */
class MobileSiswaController extends Controller
{
    public function dashboard()
    {
        WaktuAbsensi::tandaiTanpaKeterangan();
        $today = now()->toDateString();

        $masuk = Absensi::whereDate('tanggal', $today)->whereNotNull('jam_masuk')->count();
        $pulang = Absensi::whereDate('tanggal', $today)->where('status_pulang', 'Selesai')->count();
        $terlambat = Absensi::whereDate('tanggal', $today)->where('status_masuk', 'Terlambat')->count();

        $belum = Siswa::leftJoin('tb_absensi as a', function ($join) use ($today) {
            $join->on('a.nisn', '=', 'tb_siswa.nisn')->whereDate('a.tanggal', $today);
        })->whereNull('a.status_masuk')->count();

        return response()->json([
            'ok' => true,
            'sekolah' => Pengaturan::nilai('nama_institusi', config('app.name')),
            'tanggal' => $today,
            'total_siswa' => Siswa::count(),
            'total_kelas' => Kelas::count(),
            'masuk' => $masuk,
            'pulang' => $pulang,
            'terlambat' => $terlambat,
            'belum' => $belum,
        ]);
    }

    public function kelas()
    {
        return response()->json([
            'ok' => true,
            'data' => Kelas::orderBy('nama')->get(['id', 'nama']),
        ]);
    }

    public function index(Request $request)
    {
        $perPage = (int) $request->integer('per_page', 20);
        if (! in_array($perPage, [10, 20, 50, 100], true)) {
            $perPage = 20;
        }

        $query = Siswa::with('kelas')
            ->leftJoin('tb_kelas as k', 'k.id', '=', 'tb_siswa.kelas_id')
            ->select('tb_siswa.*');

        if ($request->filled('q')) {
            $q = (string) $request->query('q');
            $query->where(function ($w) use ($q) {
                $w->where('tb_siswa.nama', 'like', "%{$q}%")
                    ->orWhere('tb_siswa.nisn', 'like', "%{$q}%")
                    ->orWhere('tb_siswa.rfid_tag', 'like', "%{$q}%")
                    ->orWhere('tb_siswa.no_hp_ortu', 'like', "%{$q}%")
                    ->orWhere('k.nama', 'like', "%{$q}%");
            });
        }

        if ($request->filled('kelas_id')) {
            $query->where('tb_siswa.kelas_id', (int) $request->query('kelas_id'));
        }

        $siswas = $query->orderBy('k.nama')->orderBy('tb_siswa.nama')->paginate($perPage);

        return response()->json([
            'ok' => true,
            'data' => collect($siswas->items())->map(fn (Siswa $s) => $this->siswaPayload($s)),
            'meta' => [
                'current_page' => $siswas->currentPage(),
                'last_page' => $siswas->lastPage(),
                'per_page' => $siswas->perPage(),
                'total' => $siswas->total(),
                'from' => $siswas->firstItem(),
                'to' => $siswas->lastItem(),
            ],
        ]);
    }

    public function show(Siswa $siswa)
    {
        $siswa->load('kelas');

        return response()->json([
            'ok' => true,
            'data' => $this->siswaPayload($siswa),
        ]);
    }

    public function store(Request $request)
    {
        $this->normalisasiRfid($request);
        $data = $request->validate($this->rules(), $this->messages());
        if (RfidTag::cari($data['rfid_tag']) !== null) {
            throw ValidationException::withMessages(['rfid_tag' => 'RFID sudah dipakai siswa lain.']);
        }
        $foto = $this->simpanFoto($request);
        if ($foto !== null) {
            $data['foto'] = $foto;
        }
        $siswa = Siswa::create($data)->load('kelas');

        return response()->json([
            'ok' => true,
            'message' => 'Siswa ditambah.',
            'data' => $this->siswaPayload($siswa),
        ], 201);
    }

    public function update(Request $request, Siswa $siswa)
    {
        $this->normalisasiRfid($request);
        // Data lama (mis. RFID 7 digit/non-angka) tetap boleh disimpan apa adanya;
        // RFID baru / yang diubah wajib 6–25 digit angka hasil scan NFC (6H8D/8H10D).
        $rfidRule = trim((string) $request->input('rfid_tag')) === $siswa->rfid_tag
            ? ['required', 'string', 'max:50']
            : ['required', 'regex:/^[0-9]{6,25}$/'];

        $data = $request->validate($this->rules($siswa->id, $rfidRule), $this->messages());
        if (RfidTag::cari($data['rfid_tag'], $siswa->id) !== null) {
            throw ValidationException::withMessages(['rfid_tag' => 'RFID sudah dipakai siswa lain.']);
        }
        $fotoLama = $siswa->foto;
        $foto = $this->simpanFoto($request);
        if ($foto !== null) {
            $data['foto'] = $foto;
        } elseif ($request->boolean('hapus_foto')) {
            $data['foto'] = null;
        } else {
            unset($data['foto']);
        }

        $siswa->update($data);
        if (array_key_exists('foto', $data) && $fotoLama && $fotoLama !== $siswa->foto) {
            FotoWebp::hapus($fotoLama);
        }

        $siswa->load('kelas');

        return response()->json([
            'ok' => true,
            'message' => 'Siswa diupdate.',
            'data' => $this->siswaPayload($siswa),
        ]);
    }

    public function destroy(Siswa $siswa)
    {
        $siswa->delete();

        return response()->json([
            'ok' => true,
            'message' => 'Siswa dihapus.',
        ]);
    }

    public function cekRfid(Request $request)
    {
        $tag = trim((string) $request->query('rfid_tag', ''));
        if ($tag === '') {
            return response()->json(['ok' => true, 'exists' => false]);
        }

        $ignoreId = $request->filled('ignore_id') ? (int) $request->query('ignore_id') : null;
        $s = RfidTag::cari($tag, $ignoreId);

        return response()->json([
            'ok' => true,
            'exists' => (bool) $s,
            'nama' => $s->nama ?? null,
            'nisn' => $s->nisn ?? null,
            'tag' => $s->rfid_tag ?? null,
        ]);
    }

    private function normalisasiRfid(Request $request): void
    {
        if ($request->has('rfid_tag')) {
            $raw = trim((string) $request->input('rfid_tag'));
            $bersih = RfidTag::bersih($raw);
            // Kunci numerik dinormalisasi; data lama non-angka dipertahankan.
            $request->merge(['rfid_tag' => $bersih !== '' ? $bersih : $raw]);
        }
    }

    private function rules(?int $ignoreId = null, ?array $rfidRule = null): array
    {
        return [
            'nisn' => ['required', 'regex:/^[0-9]{1,10}$/', Rule::unique('tb_siswa', 'nisn')->ignore($ignoreId)],
            'rfid_tag' => array_merge(
                $rfidRule ?? ['required', 'regex:/^[0-9]{6,25}$/'],
                [Rule::unique('tb_siswa', 'rfid_tag')->ignore($ignoreId)]
            ),
            'nama' => ['required', 'string', 'max:100'],
            'tempat_lahir' => ['nullable', 'string', 'max:50'],
            'tanggal_lahir' => ['nullable', 'date', 'before_or_equal:today'],
            'tahun_masuk' => ['nullable', 'integer', 'min:2000', 'max:2100'],
            'foto' => ['nullable', 'file', 'mimes:jpg,jpeg,png,webp', 'max:300'],
            'kelas_id' => ['required', 'exists:tb_kelas,id'],
            'gender' => ['required', 'in:L,P'],
            'no_hp_ortu' => ['nullable', 'string', 'max:20', 'regex:/^[+]?[0-9][0-9\s-]{6,18}$/'],
        ];
    }

    private function messages(): array
    {
        return [
            'nisn.required' => 'NISN wajib diisi.',
            'nisn.regex' => 'NISN hanya angka, maks 10 digit.',
            'nisn.unique' => 'NISN sudah terdaftar.',
            'rfid_tag.required' => 'RFID wajib diisi.',
            'rfid_tag.regex' => 'RFID harus 6–25 digit angka hasil scan NFC (6H8D/8H10D).',
            'rfid_tag.unique' => 'RFID sudah dipakai siswa lain.',
            'nama.required' => 'Nama wajib diisi.',
            'nama.max' => 'Nama maks 100 karakter.',
            'tempat_lahir.max' => 'Tempat lahir maks 50 karakter.',
            'tanggal_lahir.date' => 'Tanggal lahir tidak valid.',
            'tanggal_lahir.before_or_equal' => 'Tanggal lahir tidak boleh masa depan.',
            'tahun_masuk.integer' => 'Tahun masuk harus angka.',
            'tahun_masuk.min' => 'Tahun masuk minimal 2000.',
            'tahun_masuk.max' => 'Tahun masuk maksimal 2100.',
            'foto.mimes' => 'Pas foto harus jpg/png/webp.',
            'foto.max' => 'Pas foto maks 300 Kb.',
            'kelas_id.required' => 'Pilih kelas dulu.',
            'kelas_id.exists' => 'Kelas tidak valid, buat dulu di menu Kelas.',
            'gender.required' => 'Pilih gender.',
            'gender.in' => 'Gender harus L atau P.',
            'no_hp_ortu.regex' => 'No HP ortu/wali tidak valid.',
        ];
    }

    private function simpanFoto(Request $request): ?string
    {
        if (! $request->hasFile('foto')) {
            return null;
        }
        $f = $request->file('foto');
        if (! $f->isValid()) {
            return null;
        }

        return FotoWebp::simpan($f);
    }

    private function siswaPayload(Siswa $s): array
    {
        $foto = $s->foto;
        $fotoUrl = null;
        if ($foto) {
            if (str_starts_with($foto, 'data:') || preg_match('~^https?://~i', $foto)) {
                $fotoUrl = $foto;
            } else {
                $fotoUrl = url('/media/foto/'.basename($foto));
            }
        }

        // Pastikan tipe numerik konsisten (int) walau input berasal dari multipart
        // Android yang mengirim semua field sebagai string. Tanpa cast ini,
        // kelas_id bisa menjadi string dan memicu TypeError di aplikasi Flutter.
        return [
            'id' => (int) $s->id,
            'nisn' => $s->nisn,
            'rfid_tag' => $s->rfid_tag,
            'nama' => $s->nama,
            'kelas_id' => $s->kelas_id !== null ? (int) $s->kelas_id : null,
            'kelas_nama' => $s->kelas->nama ?? null,
            'gender' => $s->gender,
            'tempat_lahir' => $s->tempat_lahir,
            'tanggal_lahir' => $s->tanggal_lahir?->format('Y-m-d'),
            'tahun_masuk' => $s->tahun_masuk !== null ? (int) $s->tahun_masuk : null,
            'no_hp_ortu' => $s->no_hp_ortu,
            'foto_url' => $fotoUrl,
        ];
    }
}
