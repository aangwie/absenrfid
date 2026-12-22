# Absen RFID

Absensi sekolah via RFID / NISN. Laravel 12 + MySQL. Timezone default `Asia/Jakarta` (`APP_TIMEZONE`).

## Fitur

- `/tap` catat Masuk / Terlambat / Pulang by jam. Tolak di luar jam, tolak pulang tanpa masuk, tolak tap ganda.
- `/` home publik: rekap hari ini per siswa.
- `/dashboard` statistik: total siswa, masuk, pulang, terlambat, belum absen, rekap per kelas, 8 tap terakhir.
- `/siswa` CRUD + cek RFID duplikat + import + template. Search `q`, paginasi `withQueryString()`. Pas foto disimpan sebagai WebP di `storage/app/public/foto` (bukan base64).
- `/kelas` CRUD.
- `/laporan` filter `harian|periode|bulanan`, paginasi 15. Edit `Tanpa Keterangan` -> `Sakit|Ijin` saja. Ekspor `.xlsx` (ZipArchive stdlib) + PDF murni tanpa lib, `target=_blank`, `portrait|landscape`.
- `/pengaturan` 6 tab: `institusi|waktu|update|perawatan|backup|impor`.
  - Institusi: nama/alamat/no_hp + logo `jpg,jpeg,png,webp max:400KB` simpan `data:mime;base64` di `tb_pengaturan.logo_sekolah` (`LONGTEXT`).
  - Waktu: 6 kolom `masuk_mulai/selesai`, `terlambat_mulai/selesai`, `pulang_mulai/selesai` format `H:i`.
  - Update: `git fetch + reset --hard origin/{branch}` via token (tak disimpan, log `***`).
  - Perawatan: `optimize:clear`, `migrate --force`, symlink storage (`public/storage` → `storage/app/public`; opsional — foto siswa disajikan lewat route `/media/foto/…`).
  - Backup: dump `.sql` via PDO (`SHOW TABLES` + `SHOW CREATE TABLE` + `lazy(500)`).
  - Impor: `.sql max:10MB`, split batch 200 dalam transaksi.
- `/profil` update nama/password. `/login` email+password.
- `/api/tap` + `/api/ping` untuk perangkat **ESP32 + MFRC522** (header `X-API-Key`, JSON). Kunci per reader dikelola di **Pengaturan → API Perangkat** (tambah/nonaktifkan/regenerasi/hapus + log 50 tap terakhir). Aturan tap sama dengan kios. Dokumentasi: [`docs/api-rfid.md`](docs/api-rfid.md), firmware: [`docs/esp32_tap/esp32_tap.ino`](docs/esp32_tap/esp32_tap.ino), panduan dalam aplikasi: **Dokumentasi → API RFID**.

- **Aplikasi Android V.26.12.3** [`mobile-app/`](mobile-app) (Flutter + Material 3): login token Bearer, dashboard, CRUD siswa, foto, scan semua kartu RFID via NFC HP (mode 8H10D / 6H8D dengan kunci utama desimal little-endian; varian big-endian lama tetap dikenali), server default `https://absen.smpn6sudimoro-pct.sch.id` (URL manual lewat checkbox, URL disembunyikan saat tidak dicentang), dan pembaruan otomatis dari GitHub Release. API mobile: `/api/mobile/*`.

## Stack

- PHP 8.2, Composer 2.10, Laravel 12, MySQL, Blade.
- Tanpa lib ekspor PDF/Excel. `ZipArchive` + PDF manual.
- Tabel: `tb_kelas`, `tb_siswa`, `tb_absensi`, `tb_pengaturan`, `users`.

## Install (Windows + XAMPP)

Persyaratan: PHP ^8.2, Composer, MySQL jalan, Git.

```powershell
cd "d:\PROYEK LARAVEL\absenrfid"
composer install
copy .env.example .env
php artisan key:generate
```

Edit `.env`:

```env
APP_NAME=AbsenRFID
APP_URL=http://localhost:8000
APP_TIMEZONE=Asia/Jakarta
DB_CONNECTION=mysql
DB_HOST=127.0.0.1
DB_PORT=3306
DB_DATABASE=absenrfid
DB_USERNAME=root
DB_PASSWORD=
```

Buat DB bila belum ada:

```powershell
mysql -u root -e "CREATE DATABASE IF NOT EXISTS absenrfid;"
php artisan migrate --force
php artisan db:seed --force
php artisan storage:link
php artisan serve --host=127.0.0.1 --port=8000
```

`storage:link` membuat `public/storage → storage/app/public` (opsional). Foto siswa tetap tampil tanpa symlink karena disajikan lewat route `/media/foto/…`. Symlink bisa juga dibuat dari menu Pengaturan → Perawatan → Symlink Storage.

Seed buat:

- User `admin@sekolah.test` / `admin123`.
- 5 kelas: `XII RPL 1`, `XII RPL 2`, `XI TKJ 2`, `X AKL 3`, `X IPA 1`.
- 6 siswa contoh (NISN `0082234749` = RFID `2234749610` dst).

## Tes

Tes memakai database terpisah `absenrfid_testing` (lihat `phpunit.xml`) agar database utama `absenrfid` tidak ikut terhapus oleh `RefreshDatabase`.

```powershell
mysql -u root -e "CREATE DATABASE IF NOT EXISTS absenrfid_testing;"
php artisan test
```

## Cara Akses

Base `http://localhost:8000`.

| URL | Akses | Fungsi |
|---|---|---|
| `/` | publik | rekap hari ini |
| `/login` | guest | login `admin@sekolah.test` / `admin123` |
| `/dashboard` | auth | statistik + tap terakhir |
| `/siswa?q=` | auth | CRUD + import |
| `/kelas` | auth | CRUD |
| `/laporan?mode=harian&tanggal=YYYY-MM-DD` | auth | filter + paginasi |
| `/laporan?mode=periode&dari=&sampai=` | auth | range (auto swap bila terbalik) |
| `/laporan?mode=bulanan&bulan=YYYY-MM` | auth | bulanan |
| `/laporan/ekspor?mode=&format=xlsx|pdf&orientasi=` | auth | unduh, buka tab baru |
| `/laporan/{id}/edit` | auth | ubah `Tanpa Keterangan` -> `Sakit|Ijin` |
| `/pengaturan?tab=institusi` | auth | nama/alamat/no_hp/logo |
| `/pengaturan?tab=waktu` | auth | jam kategori |
| `/pengaturan?tab=backup` | auth | unduh `.sql` |
| `/pengaturan?tab=impor` | auth | upload `.sql` |
| `/pengaturan?tab=api` | admin | kelola perangkat RFID + kunci + log tap |
| `/dokumentasi?tab=api` | auth | panduan API RFID di dalam aplikasi |
| `POST /tap` | publik | `tag`/`rfid_tag` -> JSON / redirect |
| `POST /api/tap` | header `X-API-Key` | tap perangkat RFID -> JSON status |
| `GET /api/ping` | header `X-API-Key` | uji koneksi + jam server |

Jam default (`WaktuAbsensi::rentang()`):

- Masuk `06:30-07:30` -> `Tepat Waktu`.
- Terlambat `07:31-13:29` -> `Terlambat`.
- Pulang `13:30-14:30` -> catat `jam_pulang` / `Selesai`.
- Luar itu -> `Tanpa Keterangan`, tap ditolak 422.

Contoh tap:

```powershell
curl -X POST http://localhost:8000/tap -H "Accept: application/json" -d "tag=2234749610"
```

## API Perangkat RFID (ESP32 + MFRC522)

Endpoint khusus perangkat, tanpa sesi/CSRF, autentikasi lewat `RFID_API_KEY` di `.env`:

```bash
# cek koneksi + kunci
curl -H "X-API-Key: $RFID_API_KEY" https://domain-anda.com/api/ping

# tap kartu -> JSON MASUK / TERLAMBAT / PULANG / GAGAL
curl -X POST https://domain-anda.com/api/tap \
  -H "X-API-Key: $RFID_API_KEY" -d "tag=2234749610"
```

Respons selalu JSON dengan `ok` + `kode`. Hasil bisnis memakai HTTP 200 agar firmware mudah memproses; hanya 401/429/503 untuk masalah kunci/throttling.

| `kode` | Arti |
|---|---|
| `MASUK` / `TERLAMBAT` | Tap masuk berhasil |
| `PULANG` | Tap pulang berhasil |
| `SUDAH_ABSEN` | Sudah masuk & pulang |
| `SUDAH_MASUK` | Sudah masuk, belum jam pulang |
| `PULANG_TANPA_MASUK` | Pulang sebelum masuk |
| `DI_LUAR_JAM` | Di luar rentang absensi |
| `TAG_TIDAK_DIKENAL` | RFID/NISN tidak terdaftar |
| `GAGAL` | Tag kosong / error lain |

Kunci perangkat dibuat otomatis di **Pengaturan → API Perangkat** (satu kunci per reader, bisa dicabut tanpa mengganggu reader lain). Kunci induk opsional untuk uji cepat:

```bash
php -r "echo bin2hex(random_bytes(24));"
# lalu isi RFID_API_KEY di .env, dan: php artisan config:clear
```

Detail lengkap + contoh firmware: [`docs/api-rfid.md`](docs/api-rfid.md).

## Aplikasi Android (Absen RFID Mobile)

Sumber aplikasi ada di [`mobile-app/`](mobile-app) (Flutter + Material 3). Panduan lengkap: [`mobile-app/README.md`](mobile-app/README.md).

Fitur: login akun Laravel, dashboard hari ini, daftar/cari/filter siswa, tambah/edit/hapus siswa + foto, dan scan kartu RFID lewat NFC HP. Semua kartu NFC didukung dengan mode 8H10D (4 byte → 10 digit) dan 6H8D (3 byte → 8 digit). Kunci utama RFID adalah desimal **reverse / little-endian**, contoh UID `85 33 92 AA` → `2861708165`; varian big-endian lama (`2234749610`) tetap dikenali server lewat `app/Support/RfidTag.php`. Saat edit, RFID lama tetap diizinkan.

Versi **V.26.12.3** memakai server default `https://absen.smpn6sudimoro-pct.sch.id`. URL server disembunyikan di layar login dan hanya muncul setelah checkbox **Gunakan URL server manual** dicentang (juga di **Akun → Ubah URL Server**). Aplikasi memeriksa rilis GitHub `mobile-v*` secara otomatis (maksimal tiap 6 jam) dan menawarkan unduhan APK pembaruan sesuai ABI. Tampilan admin web, halaman depan (kios absensi), dan halaman login memakai tema colorful gradasi.

### Perbaikan V.26.12.3 — Update Siswa Gagal ("Gagal menyimpan siswa. Coba lagi.")

**Gejala:** di aplikasi Android, menyimpan perubahan data siswa (edit) ke server gagal dengan pesan umum `Gagal menyimpan siswa. Coba lagi.`

**Penyebab akar:** aplikasi Android mengirim data siswa lewat `http.MultipartRequest`, sehingga semua field (termasuk `kelas_id`) tiba di server sebagai string. Di respons JSON, `MobileSiswaController::siswaPayload()` mengembalikan `kelas_id` masih bertipe string (`"1"`), sedangkan model Flutter `Siswa.fromJson()` membaca `(json['kelas_id'] as num?)`. Cast tersebut melempar `TypeError` yang tidak tertangkap sebagai `ApiException`, lalu jatuh ke `catch` umum di `siswa_form_screen.dart` dan menampilkan pesan generic tersebut.

**Perbaikan:**
- Backend: `App\Models\Siswa` memberi cast `kelas_id => integer`, dan `MobileSiswaController::siswaPayload()` memastikan `id`, `kelas_id`, serta `tahun_masuk` selalu dikirim sebagai angka JSON (`int`/`null`), baik untuk tambah maupun update siswa.
- Android/Flutter: `lib/models/models.dart` memakai parser `_toIntOrNull()` yang menerima angka bertipe `int`, `double`, maupun string numerik untuk `User`, `Kelas`, `Siswa`, dan `DashboardData`; `ApiClient.saveSiswa()` juga menolak respons tanpa objek `data` sebagai `ApiException` agar tidak dianggap sukses palsu.
- Tes regresi: `MobileApiTest::test_store_dan_update_dari_android_multipart_mengembalikan_tipe_data_sesuai` (simulasi field multipart string) dan `mobile-app/test/models_test.dart` (parsing angka string).
- Rilis: `mobile-v26.12.3` (`versionName 26.12.3`, `versionCode 261203`) dengan APK v7/v8/x64 diperbarui. Jika server produksi belum di-deploy, update backend ke commit rilis ini agar tipe data respons ikut diperbaiki; APK lama V.26.12.2 tetap berfungsi setelah server diperbarui karena server kembali mengirim angka JSON sesuai parser lama; APK V.26.12.3 juga tahan terhadap respons angka maupun string.

Migrasi baru menambah kolom `users.api_token` (hash SHA-256 token). Jalankan `php artisan migrate --force`. Untuk pengembangan lokal, centang URL manual lalu isi:

- Emulator: `http://10.0.2.2:8000`
- HP fisik: `http://<IP-LAN-server>:8000` (atau domain HTTPS)

### API Mobile (`/api/mobile/*`)

Autentikasi token Bearer (`Authorization: Bearer <token>` atau `X-API-Token`), token dibuat saat login dan disimpan sebagai hash SHA-256. Login dibatasi 20 percobaan/menit.

| Method | Path | Fungsi |
|---|---|---|
| `POST` | `/api/mobile/login` | `email`, `password`, `device` → `token` + `user` |
| `POST` | `/api/mobile/logout` | Cabut token |
| `GET` | `/api/mobile/me` | Profil pengguna |
| `GET` | `/api/mobile/dashboard` | Ringkasan hari ini + `sekolah` |
| `GET` | `/api/mobile/kelas` | Daftar kelas |
| `GET` | `/api/mobile/siswa` | `q`, `kelas_id`, `page`, `per_page` → `data` + `meta` |
| `GET` | `/api/mobile/siswa/cek-rfid` | `rfid_tag`, `ignore_id` → `exists`, `nama`, `nisn` |
| `GET` | `/api/mobile/siswa/{id}` | Detail siswa |
| `POST` | `/api/mobile/siswa` | Tambah siswa (multipart, opsional `foto`) |
| `POST` | `/api/mobile/siswa/{id}` | Update siswa (multipart, `hapus_foto=1`) |
| `DELETE` | `/api/mobile/siswa/{id}` | Hapus siswa |

APK release per ABI tersedia di aset GitHub Release dan juga bisa diunduh langsung dari dashboard web (`/dashboard` → kartu **Aplikasi Android Absen RFID**): `absenrfid-v7.apk` (armeabi-v7a), `absenrfid-v8.apk` (arm64-v8a), `absenrfid-x64.apk` (x86_64). Salinan web disimpan di `public/downloads/android/`. Build ulang: `cd mobile-app; flutter build apk --release --split-per-abi`.

## Peringatan

- Tab Update `reset --hard` hapus perubahan lokal permanen.
- Tab Perawatan `migrate --force` ubah struktur langsung.
- Tab Impor timpa semua data. Backup dulu.

`ponytail:` dump PDO + load ekspor sekaligus OK skala sekolah. Pindah `mysqldump` + chunk stream bila >10rb baris.
