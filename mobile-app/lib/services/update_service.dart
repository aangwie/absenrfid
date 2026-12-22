import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import '../core/app_info.dart';

/// Informasi aplikasi dari sisi native Android (versi, ABI, folder cache).
class AppInfo {
  final String versionName;
  final int versionCode;
  final String abi;
  final String cacheDir;

  const AppInfo({
    required this.versionName,
    required this.versionCode,
    required this.abi,
    required this.cacheDir,
  });
}

/// Rilis GitHub yang lebih baru beserta aset APK sesuai ABI perangkat.
class UpdateInfo {
  final String version;
  final String tag;
  final String assetName;
  final String downloadUrl;
  final int? size;
  final String notes;

  const UpdateInfo({
    required this.version,
    required this.tag,
    required this.assetName,
    required this.downloadUrl,
    this.size,
    required this.notes,
  });

  String get label => 'V.$version';
}

class UpdateException implements Exception {
  final String message;
  final String? code;

  const UpdateException(this.message, {this.code});

  @override
  String toString() => message;
}

/// Pilih nama aset APK berdasarkan ABI perangkat.
String? assetNameForAbi(String abi) {
  final a = abi.toLowerCase();
  if (a.contains('arm64') || a.contains('aarch64')) return 'absenrfid-v8.apk';
  if (a.contains('armeabi') || a.contains('armv7')) return 'absenrfid-v7.apk';
  if (a.contains('x86_64') || a.contains('x64')) return 'absenrfid-x64.apk';
  return null;
}

/// Ubah "V.26.12.1" / "mobile-v26.12.1" menjadi [26, 12, 1].
List<int> parseVersion(String input) {
  final cleaned = input.trim().replaceFirst(RegExp(r'^[vV]\.?'), '');
  return cleaned
      .split(RegExp(r'[^0-9]+'))
      .where((e) => e.isNotEmpty)
      .map((e) => int.tryParse(e) ?? 0)
      .toList();
}

/// True bila [candidate] lebih baru daripada [current].
bool isNewerVersion(String candidate, String current) {
  final a = parseVersion(candidate);
  final b = parseVersion(current);
  final length = a.length > b.length ? a.length : b.length;
  for (var i = 0; i < length; i++) {
    final x = i < a.length ? a[i] : 0;
    final y = i < b.length ? b[i] : 0;
    if (x != y) return x > y;
  }
  return false;
}

class UpdateService {
  static const MethodChannel _channel = MethodChannel('id.sekolah.absenrfid/app');
  static const String _releaseBase =
      'https://github.com/${AppVersion.githubOwner}/${AppVersion.githubRepo}';
  static const String _apiBase =
      'https://api.github.com/repos/${AppVersion.githubOwner}/${AppVersion.githubRepo}';

  /// Ambil versi, ABI, dan cacheDir dari native Android.
  Future<AppInfo> appInfo() async {
    try {
      final raw = await _channel.invokeMapMethod<String, Object?>('getAppInfo');
      if (raw != null) {
        return AppInfo(
          versionName: (raw['versionName'] ?? AppVersion.name).toString(),
          versionCode: (raw['versionCode'] as num?)?.toInt() ?? AppVersion.build,
          abi: (raw['abi'] ?? '').toString(),
          cacheDir: (raw['cacheDir'] ?? Directory.systemTemp.path).toString(),
        );
      }
    } on PlatformException {
      // Fallback di bawah.
    } on MissingPluginException {
      // Fallback di bawah (mis. saat unit test).
    }
    return AppInfo(
      versionName: AppVersion.name,
      versionCode: AppVersion.build,
      abi: '',
      cacheDir: Directory.systemTemp.path,
    );
  }

  /// Periksa rilis terbaru. Mengembalikan null bila sudah versi terbaru.
  Future<UpdateInfo?> check() async {
    final info = await appInfo();
    final tag = await _latestReleaseTag();
    if (tag == null) return null;
    if (!tag.startsWith(AppVersion.releaseTagPrefix)) return null;

    final version = tag.substring(AppVersion.releaseTagPrefix.length);
    if (!isNewerVersion(version, info.versionName)) return null;

    final asset = assetNameForAbi(info.abi);
    if (asset == null) {
      throw UpdateException(
        'Arsitektur perangkat (${info.abi.isEmpty ? 'tidak dikenal' : info.abi}) belum didukung oleh APK pembaruan.',
      );
    }

    return UpdateInfo(
      version: version,
      tag: tag,
      assetName: asset,
      downloadUrl: '$_releaseBase/releases/download/$tag/$asset',
      notes: 'Pembaruan Absen RFID Mobile V.$version tersedia di GitHub Release.',
    );
  }

  /// Cari tag rilis terbaru lewat redirect halaman /releases/latest agar tidak
  /// terkena rate limit API GitHub, lalu fallback ke API bila perlu.
  Future<String?> _latestReleaseTag() async {
    final client = http.Client();
    try {
      final request = http.Request('GET', Uri.parse('$_releaseBase/releases/latest'))
        ..followRedirects = false;
      final response = await client
          .send(request)
          .timeout(const Duration(seconds: 20));
      await response.stream.drain<void>();

      if (response.statusCode >= 300 && response.statusCode < 400) {
        final location =
            response.headers['location'] ?? response.headers['Location'];
        if (location != null && location.isNotEmpty) {
          final resolved = Uri.parse('$_releaseBase/releases/latest').resolve(location);
          final tag = resolved.pathSegments.isNotEmpty ? resolved.pathSegments.last : null;
          if (tag != null && tag.startsWith(AppVersion.releaseTagPrefix)) {
            return tag;
          }
        }
      }
      return await _latestReleaseTagFromApi(client);
    } on TimeoutException {
      throw const UpdateException(
        'Pemeriksaan pembaruan timeout. Periksa koneksi internet lalu coba lagi.',
      );
    } on SocketException {
      throw const UpdateException(
        'Tidak dapat menghubungi GitHub untuk memeriksa pembaruan. Periksa koneksi internet.',
      );
    } on http.ClientException catch (e) {
      throw UpdateException('Gagal memeriksa pembaruan: ${e.message}');
    } finally {
      client.close();
    }
  }

  Future<String?> _latestReleaseTagFromApi(http.Client client) async {
    final response = await client.get(
      Uri.parse('$_apiBase/releases?per_page=20'),
      headers: const {
        'Accept': 'application/vnd.github+json',
        'User-Agent': 'AbsenRFID-Mobile',
      },
    ).timeout(const Duration(seconds: 20));

    if (response.statusCode != 200) {
      throw UpdateException(
        'Gagal memeriksa pembaruan (HTTP ${response.statusCode}). Coba lagi nanti.',
      );
    }

    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! List) return null;

    String? best;
    for (final item in decoded.whereType<Map>()) {
      if (item['draft'] == true || item['prerelease'] == true) continue;
      final tag = (item['tag_name'] ?? '').toString();
      if (!tag.startsWith(AppVersion.releaseTagPrefix)) continue;
      final version = tag.substring(AppVersion.releaseTagPrefix.length);
      if (best == null) {
        best = tag;
      } else {
        final bestVersion = best.substring(AppVersion.releaseTagPrefix.length);
        if (isNewerVersion(version, bestVersion)) best = tag;
      }
    }
    return best;
  }

  /// Unduh APK pembaruan ke cache aplikasi dan laporkan progres 0..1.
  Future<File> download(
    UpdateInfo update, {
    void Function(double progress)? onProgress,
  }) async {
    final info = await appInfo();
    final dir = Directory(
      '${info.cacheDir}${Platform.pathSeparator}updates',
    );
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    final file = File(
      '${dir.path}${Platform.pathSeparator}${update.assetName}',
    );
    if (await file.exists()) {
      await file.delete();
    }

    final client = http.Client();
    try {
      final request = http.Request('GET', Uri.parse(update.downloadUrl));
      final response = await client
          .send(request)
          .timeout(const Duration(seconds: 30));
      if (response.statusCode != 200) {
        throw UpdateException(
          'Gagal mengunduh APK (HTTP ${response.statusCode}). Coba lagi nanti.',
        );
      }

      final total = response.contentLength ?? update.size ?? 0;
      final sink = file.openWrite();
      var received = 0;
      try {
        await for (final chunk in response.stream.timeout(const Duration(seconds: 90))) {
          sink.add(chunk);
          received += chunk.length;
          if (total > 0) {
            onProgress?.call((received / total).clamp(0.0, 1.0).toDouble());
          }
        }
      } finally {
        await sink.flush();
        await sink.close();
      }

      if (received == 0) {
        throw const UpdateException('Berkas APK kosong. Coba lagi.');
      }
      onProgress?.call(1);
      return file;
    } on TimeoutException {
      throw const UpdateException('Unduhan timeout. Periksa koneksi lalu coba lagi.');
    } on SocketException {
      throw const UpdateException(
        'Tidak dapat mengunduh APK. Periksa koneksi internet lalu coba lagi.',
      );
    } finally {
      client.close();
    }
  }

  /// Cek apakah aplikasi boleh memasang APK (Android 8+).
  Future<bool> canInstallPackages() async {
    try {
      return await _channel.invokeMethod<bool>('canInstallPackages') ?? true;
    } on PlatformException {
      return true;
    } on MissingPluginException {
      return true;
    }
  }

  Future<void> openInstallSettings() async {
    try {
      await _channel.invokeMethod('openInstallSettings');
    } on PlatformException {
      // Abaikan: pengguna tetap bisa membuka pengaturan secara manual.
    } on MissingPluginException {
      // Abaikan.
    }
  }

  Future<void> install(File file) async {
    try {
      await _channel.invokeMethod('installApk', {'path': file.path});
    } on PlatformException catch (e) {
      throw UpdateException(
        e.message ?? 'Gagal membuka pemasang APK.',
        code: e.code,
      );
    } on MissingPluginException {
      throw const UpdateException('Fitur pemasangan APK tidak tersedia.');
    }
  }
}
