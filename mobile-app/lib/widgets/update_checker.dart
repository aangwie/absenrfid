import 'dart:async';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/app_info.dart';
import '../services/update_service.dart';
import '../theme/app_theme.dart';

/// Pemeriksa pembaruan APK dari GitHub Release.
///
/// Pemeriksaan otomatis berjalan saat aplikasi dibuka (maksimal sekali per 6
/// jam). Android tetap menampilkan konfirmasi pemasangan karena instalasi APK
/// dari luar Play Store tidak bisa dilakukan tanpa izin pengguna.
class UpdateChecker {
  static final UpdateService _service = UpdateService();
  static bool _running = false;

  static Future<void> autoCheck(BuildContext context) async {
    if (_running) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final last = prefs.getInt('last_update_check') ?? 0;
      final now = DateTime.now().millisecondsSinceEpoch;
      if (now - last < const Duration(hours: 6).inMilliseconds) return;
      await prefs.setInt('last_update_check', now);
      if (!context.mounted) return;
      await _check(context, silent: true);
    } catch (_) {
      // Pemeriksaan otomatis tidak boleh mengganggu penggunaan aplikasi.
    }
  }

  static Future<void> manualCheck(BuildContext context) =>
      _check(context, silent: false);

  static Future<void> _check(BuildContext context, {required bool silent}) async {
    if (_running) return;
    _running = true;
    try {
      final info = await _service.appInfo();
      if (!context.mounted) return;

      UpdateInfo? update;
      try {
        update = await _service.check();
      } on UpdateException catch (e) {
        if (!silent && context.mounted) {
          _snack(context, e.message, error: true);
        }
        return;
      } catch (_) {
        if (!silent && context.mounted) {
          _snack(context, 'Gagal memeriksa pembaruan. Coba lagi.', error: true);
        }
        return;
      }

      if (!context.mounted) return;
      if (update == null) {
        if (!silent) {
          _snack(context, 'Aplikasi sudah versi terbaru (${AppVersion.label}).');
        }
        return;
      }

      final lanjut = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          icon: const Icon(Icons.system_update_rounded, color: AppColors.primary, size: 34),
          title: const Text('Pembaruan Tersedia'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Versi ${update!.label} sudah tersedia. Versi terpasang: ${info.versionName}.',
                style: const TextStyle(height: 1.45),
              ),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.09),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      update.notes,
                      style: const TextStyle(fontSize: 12.5, height: 1.4),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Berkas: ${update.assetName}${update.size == null ? '' : ' • ${_formatBytes(update.size!)}'}',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.teal,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'APK diunduh dari GitHub Release resmi aplikasi. Setelah diunduh, Android akan meminta konfirmasi pemasangan.',
                style: TextStyle(fontSize: 11.5, height: 1.4),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Nanti'),
            ),
            FilledButton.icon(
              onPressed: () => Navigator.pop(ctx, true),
              icon: const Icon(Icons.download_rounded, size: 18),
              label: const Text('Perbarui'),
            ),
          ],
        ),
      );

      if (lanjut == true && context.mounted) {
        await _downloadAndInstall(context, update);
      }
    } finally {
      _running = false;
    }
  }

  static Future<void> _downloadAndInstall(
    BuildContext context,
    UpdateInfo update,
  ) async {
    if (!await _service.canInstallPackages()) {
      if (!context.mounted) return;
      final buka = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          icon: const Icon(Icons.security_rounded, color: AppColors.amber, size: 34),
          title: const Text('Izinkan Instalasi APK'),
          content: const Text(
            'Aktifkan opsi "Izinkan dari sumber ini" untuk aplikasi Absen RFID, lalu kembali dan tekan Cek Pembaruan lagi.\n\nAndroid memblokir pemasangan APK dari luar Play Store sampai izin ini diberikan.',
            style: TextStyle(height: 1.45),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal'),
            ),
            FilledButton.icon(
              onPressed: () => Navigator.pop(ctx, true),
              icon: const Icon(Icons.settings_rounded, size: 18),
              label: const Text('Buka Pengaturan'),
            ),
          ],
        ),
      );
      if (buka == true) {
        await _service.openInstallSettings();
      }
      return;
    }

    if (!context.mounted) return;
    final progress = ValueNotifier<double>(0);
    unawaited(
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => PopScope(
          canPop: false,
          child: AlertDialog(
            icon: const Icon(Icons.downloading_rounded, color: AppColors.primary, size: 34),
            title: const Text('Mengunduh Pembaruan'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ValueListenableBuilder<double>(
                  valueListenable: progress,
                  builder: (context, value, _) => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: value <= 0 ? null : value,
                          minHeight: 9,
                          backgroundColor: AppColors.primary.withValues(alpha: 0.14),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        '${(value * 100).toStringAsFixed(0)}% • ${update.assetName}',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          fontFamily: 'monospace',
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Jangan tutup aplikasi selama pengunduhan. Setelah selesai, ikuti petunjuk pemasangan dari Android.',
                  style: TextStyle(fontSize: 11.5, height: 1.4),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    File? file;
    try {
      file = await _service.download(
        update,
        onProgress: (value) => progress.value = value,
      );
    } on UpdateException catch (e) {
      if (context.mounted) {
        Navigator.of(context, rootNavigator: true).pop();
        _snack(context, e.message, error: true);
      }
      _disposeLater(progress);
      return;
    } catch (_) {
      if (context.mounted) {
        Navigator.of(context, rootNavigator: true).pop();
        _snack(context, 'Gagal mengunduh pembaruan. Coba lagi.', error: true);
      }
      _disposeLater(progress);
      return;
    }

    if (!context.mounted) {
      _disposeLater(progress);
      return;
    }
    Navigator.of(context, rootNavigator: true).pop();
    _disposeLater(progress);

    try {
      await _service.install(file);
      if (context.mounted) {
        _snack(
          context,
          'Ikuti petunjuk Android untuk menyelesaikan pemasangan ${update.label}.',
        );
      }
    } on UpdateException catch (e) {
      if (!context.mounted) return;
      if (e.code == 'INSTALL_PERMISSION') {
        final buka = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            icon: const Icon(Icons.security_rounded, color: AppColors.amber, size: 34),
            title: const Text('Izin Instalasi Diperlukan'),
            content: const Text(
              'Izinkan Absen RFID memasang aplikasi dari sumber ini, lalu ulangi pemasangan.',
              style: TextStyle(height: 1.45),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Tutup'),
              ),
              FilledButton.icon(
                onPressed: () => Navigator.pop(ctx, true),
                icon: const Icon(Icons.settings_rounded, size: 18),
                label: const Text('Buka Pengaturan'),
              ),
            ],
          ),
        );
        if (buka == true) {
          await _service.openInstallSettings();
        }
      } else {
        _snack(context, e.message, error: true);
      }
    }
  }

  static void _disposeLater(ValueNotifier<double> notifier) {
    Future<void>.delayed(const Duration(milliseconds: 600), notifier.dispose);
  }

  static String _formatBytes(int bytes) {
    if (bytes >= 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    if (bytes >= 1024) {
      return '${(bytes / 1024).toStringAsFixed(0)} KB';
    }
    return '$bytes B';
  }

  static void _snack(BuildContext context, String message, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: error ? AppColors.rose : null,
      ),
    );
  }
}
