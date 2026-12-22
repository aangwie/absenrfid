# Absen RFID Mobile (Android) — V.26.12.1

Aplikasi Android ringan berbasis Flutter + Material 3 untuk mengelola data siswa dan membaca kartu RFID lewat NFC HP. UID kartu dikonversi ke angka desimal big-endian sehingga **sama persis dengan keluaran reader RC522 (ESP32)** yang dipakai di server Laravel.

Server default: **https://absen.smpn6sudimoro-pct.sch.id**. URL manual tersedia lewat checkbox di layar login atau menu Akun.

## Fitur

- Login akun Laravel (email + password) dengan token Bearer tersimpan aman di `SharedPreferences`.
- Server resmi dipakai otomatis; centang **Gunakan URL server manual** bila memakai server lain / pengembangan.
- Beranda: sapaan, nama sekolah, 6 kartu statistik hari ini (total siswa, kelas, masuk, pulang, terlambat, belum absen), aksi cepat tambah siswa.
- Data siswa: pencarian (nama/NISN/RFID/kelas), filter kelas, paginasi "Muat Lebih Banyak", pull-to-refresh, kartu siswa dengan foto/avatar, edit, dan hapus dengan konfirmasi.
- Form siswa: NISN, nama, kelas, gender, tempat/tanggal lahir, tahun masuk, no HP ortu/wali, foto (maks 300 KB, server ubah ke WebP).
- **Scan NFC**: tombol Scan Kartu NFC membaca UID mentah kartu via `NfcAdapter.enableReaderMode`, mengubahnya ke desimal 10 digit, menolak duplikat lewat API `cek-rfid`, dan tetap bisa input manual.
- Kompatibilitas data lama: saat edit siswa, RFID lama yang bukan 10 digit (data seed) tetap boleh dipakai; RFID baru wajib 10 digit angka.
- **Pembaruan otomatis**: memeriksa rilis GitHub `mobile-v*` maksimal sekali per 6 jam, menawarkan unduhan APK sesuai ABI, lalu membuka pemasang Android.
- Tema colorful modern Material 3 (light & dark mengikuti sistem), gradasi lembut, tanpa dependency berat.

## Server Default & URL Manual

| Kondisi | URL yang dipakai |
|---|---|
| Checkbox tidak dicentang (default) | `https://absen.smpn6sudimoro-pct.sch.id` |
| Checkbox dicentang | URL yang diisi pengguna, mis. `http://192.168.1.10:8000` untuk LAN |

Pilihan manual disimpan di `SharedPreferences`. Jika checkbox dimatikan lagi (di layar login atau menu **Akun → Ubah URL Server**), aplikasi kembali ke server resmi. Token login tetap tersimpan; jika server berubah dan token tidak valid, aplikasi otomatis logout.

## Pembaruan Otomatis

- Aplikasi memeriksa `https://github.com/aangwie/absenrfid/releases/latest` saat dibuka dan saat kembali dari background, maksimal sekali per 6 jam.
- Tag rilis harus memakai format **`mobile-v<versi>`**, mis. `mobile-v26.12.1`; aset APK harus bernama `absenrfid-v7.apk`, `absenrfid-v8.apk`, dan `absenrfid-x64.apk`.
- Aplikasi memilih APK sesuai ABI perangkat (`arm64-v8a` → v8, `armeabi-v7a` → v7, `x86_64` → x64), mengunduh ke cache, lalu membuka pemasang Android lewat `FileProvider`.
- Android tetap meminta konfirmasi pemasangan dan izin **Install unknown apps**. Buka **Akun → Cek Pembaruan Sekarang** untuk pemeriksaan manual.
- APK pembaruan **harus ditandatangani dengan keystore yang sama** agar bisa menimpa instalasi lama. Build rilis saat ini memakai debug keystore mesin build; untuk distribusi jangka panjang, gunakan keystore rilis tetap dan simpan di tempat aman.

## Konversi UID NFC → format RC522

Firmware `docs/esp32_tap/esp32_tap.ino` membentuk UID dari byte MFRC522 secara **big-endian**:

```cpp
uint64_t uid = 0;
for (int i = 0; i < uidByte.size(); i++) uid = (uid << 8) | uidByte[i];
// dicetak %llu -> contoh 85 33 92 AA = 2234749610
```

Aplikasi Android membaca `Tag.id` apa adanya (`lib/services/nfc_service.dart`):

```dart
String uidToDecimal(String hex) => BigInt.parse(hex, radix: 16).toString();
```

Contoh:

| UID hex (urutan byte kartu) | Desimal (tanpa nol depan) | Keterangan |
|---|---|---|
| `85 33 92 AA` | `2234749610` | Cocok dengan data seed/siswa |
| `85 32 A6 AA` | `2234689194` | 10 digit |
| `04 A1 B2 C3` | `77705923` | 8 digit (harus 10 digit) |
| `04 A1 B2 C3 D4 E5 F6` | `1303689068602870` | UID 7 byte, ditolak |

> Kartu MIFARE Classic/Ultralight 4 byte menghasilkan UID desimal 10 digit (maks `4294967295`). UID 7 byte (kartu NTAG/desfire) akan menghasilkan >10 digit dan aplikasi meminta kartu 4 byte agar sinkron dengan RC522.

## Kebutuhan

- Flutter `3.50+` (Dart `^3.14.0`), JDK 17+, Android SDK (compile/target SDK 36, minSdk 24 / Android 7.0).
- Server Laravel Absen RFID sudah terbarui (migrasi `users.api_token`) dan bisa diakses HP.
- HP Android dengan NFC untuk fitur scan; tanpa NFC tetap bisa input RFID manual.

## Menjalankan Backend

Dari root repo:

```powershell
php artisan migrate --force
php artisan serve --host=0.0.0.0 --port=8000
```

- Emulator Android: URL server `http://10.0.2.2:8000` (default aplikasi).
- HP fisik di WiFi yang sama: `http://<IP-LAN-komputer>:8000`, mis. `http://192.168.1.10:8000`.
- Produksi: gunakan domain HTTPS, mis. `https://absen.sekolah.sch.id`.
- Akun contoh seed: `admin@sekolah.test` / `admin123`.

## Build APK

```powershell
cd mobile-app
flutter pub get
flutter analyze
flutter test
flutter build apk --release --split-per-abi
```

Hasil di `build/app/outputs/flutter-apk/` lalu disalin ke `dist/`:

| Berkas | ABI | Perangkat | Ukuran kurang lebih |
|---|---|---|---|
| `dist/absenrfid-v7.apk` | `armeabi-v7a` | HP Android 32-bit (lama) | 15.8 MB |
| `dist/absenrfid-v8.apk` | `arm64-v8a` | HP Android 64-bit (umum) | 18.0 MB |
| `dist/absenrfid-x64.apk` | `x86_64` | Emulator Android x86_64 | 19.2 MB |

APK juga disalin ke `public/downloads/android/` agar bisa diunduh dari halaman dashboard web Laravel (`/dashboard` → kartu **Aplikasi Android Absen RFID**).

Salinan manual:

```powershell
Copy-Item build\app\outputs\flutter-apk\app-armeabi-v7a-release.apk dist\absenrfid-v7.apk
Copy-Item build\app\outputs\flutter-apk\app-arm64-v8a-release.apk dist\absenrfid-v8.apk
Copy-Item build\app\outputs\flutter-apk\app-x86_64-release.apk dist\absenrfid-x64.apk
```

`mobile-app/dist/` tidak di-commit ke Git; APK diunggah sebagai aset GitHub Release. Salinan untuk web berada di `public/downloads/android/` dan ikut di-commit agar dashboard bisa menyajikan unduhan langsung. Build release saat ini ditandatangani debug keystore agar bisa sideload dan saling menimpa saat update; ganti `signingConfig` di `android/app/build.gradle.kts` dengan keystore rilis tetap bila perlu distribusi jangka panjang / Play Store.

> Catatan build Windows: `android/gradle.properties` memakai `kotlin.incremental=false` dan `-Xmx4G` agar Gradle stabil saat menutup cache Kotlin.

## API Laravel yang Dipakai

Semua endpoint mobile mengembalikan JSON. Endpoint selain login membutuhkan header `Authorization: Bearer <token>` (atau `X-API-Token`).

| Method | Path | Fungsi |
|---|---|---|
| `POST` | `/api/mobile/login` | Login email + password + device → `token`, `user` (throttle 20/menit) |
| `POST` | `/api/mobile/logout` | Cabut token aktif |
| `GET` | `/api/mobile/me` | Profil pengguna login |
| `GET` | `/api/mobile/dashboard` | Ringkasan hari ini + nama sekolah |
| `GET` | `/api/mobile/kelas` | Daftar kelas |
| `GET` | `/api/mobile/siswa` | Daftar siswa (`q`, `kelas_id`, `page`, `per_page` 10/20/50/100) |
| `GET` | `/api/mobile/siswa/cek-rfid` | Cek duplikat RFID (`rfid_tag`, `ignore_id`) |
| `GET` | `/api/mobile/siswa/{id}` | Detail siswa |
| `POST` | `/api/mobile/siswa` | Tambah siswa (multipart, field `foto`) |
| `POST` | `/api/mobile/siswa/{id}` | Update siswa (multipart, `hapus_foto=1` untuk hapus foto) |
| `DELETE` | `/api/mobile/siswa/{id}` | Hapus siswa |

## Struktur Singkat

```
lib/
  main.dart / app.dart          # bootstrap + MaterialApp
  core/app_info.dart            # versi V.26.12.1, server default, repo GitHub
  core/format.dart              # format tanggal Indonesia, nama depan
  models/models.dart            # User, Kelas, Siswa, DashboardData, dll.
  services/api_client.dart      # HTTP + multipart + error Indonesia
  services/nfc_service.dart     # MethodChannel NFC + konversi UID -> desimal
  services/update_service.dart  # cek rilis GitHub, unduh APK, pilih ABI
  state/app_state.dart          # sesi, token, URL default/manual, SharedPreferences
  theme/app_theme.dart          # Material 3 colorful (light/dark) + AppBackground
  screens/                      # login, home shell, dashboard, siswa, form siswa, profil
  widgets/common.dart           # GradientButton, SectionCard, Pill, StateMessage, dll.
  widgets/update_checker.dart   # dialog pembaruan + progres unduhan + install
android/app/src/main/kotlin/.../MainActivity.kt  # NFC reader mode + install APK native
android/app/src/main/res/xml/file_paths.xml      # FileProvider untuk APK pembaruan
test/nfc_uid_test.dart          # uji vektor konversi UID (RC522)
test/update_service_test.dart   # uji versi, tag rilis, dan pemilihan ABI
```

## Izin & Keamanan

- Izin Android: `INTERNET`, `NFC`, dan `REQUEST_INSTALL_PACKAGES` untuk pemasangan APK pembaruan (`android.hardware.nfc` tidak wajib).
- `usesCleartextTraffic="true"` agar server Laravel lokal `http://` bisa diakses; server default sudah HTTPS.
- Password tidak disimpan di HP; hanya token hasil login (tersimpan di SharedPreferences) dan profil ringkas.
- Token disimpan di server sebagai hash SHA-256 (`users.api_token`), bisa dicabut lewat logout atau regenerasi login.
- APK pembaruan disediakan lewat `FileProvider` dengan authority `<applicationId>.fileprovider` dan hanya dari folder cache `updates/`.
