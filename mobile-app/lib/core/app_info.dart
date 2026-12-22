/// Identitas aplikasi dan konfigurasi rilis.
///
/// Versi Android memakai [name] (versionName) dan [label] untuk tampilan.
/// Naikkan nilai ini bersamaan dengan `version:` di `pubspec.yaml` dan tag
/// rilis GitHub `mobile-v<versi>` agar pembaruan otomatis mendeteksi rilis baru.
class AppVersion {
  static const String name = '26.12.3';
  static const String label = 'V.26.12.3';
  static const int build = 261203;

  /// Server produksi default. Pengguna dapat mengaktifkan URL manual di layar
  /// login atau menu Akun bila memakai server lain / lingkungan pengembangan.
  static const String defaultServer = 'https://absen.smpn6sudimoro-pct.sch.id';

  static const String githubOwner = 'aangwie';
  static const String githubRepo = 'absenrfid';
  static const String releaseTagPrefix = 'mobile-v';
}
