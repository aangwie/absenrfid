import 'package:material_ui/material_ui.dart';

import '../core/app_info.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/update_checker.dart';

class ProfilTab extends StatelessWidget {
  const ProfilTab({super.key});

  Future<void> _ubahServer(BuildContext context) async {
    final state = AppScope.read(context);
    var manual = state.manualBaseUrl;
    final ctrl = TextEditingController(
      text: manual ? state.api.baseUrl : AppState.defaultBaseUrl,
    );
    final formKey = GlobalKey<FormState>();
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          icon: const Icon(Icons.dns_rounded, color: AppColors.primary, size: 32),
          title: const Text('Pengaturan URL Server'),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextFormField(
                  controller: ctrl,
                  enabled: manual,
                  keyboardType: TextInputType.url,
                  decoration: InputDecoration(
                    labelText: 'URL Server Laravel',
                    hintText: 'http://192.168.1.10:8000',
                    prefixIcon: Icon(manual ? Icons.link_rounded : Icons.lock_rounded),
                  ),
                  validator: (v) {
                    if (!manual) return null;
                    final t = (v ?? '').trim();
                    if (t.isEmpty) return 'URL server wajib diisi.';
                    final u = Uri.tryParse(t.contains('://') ? t : 'http://$t');
                    if (u == null || !u.hasAuthority) return 'URL tidak valid.';
                    return null;
                  },
                ),
                CheckboxListTile(
                  value: manual,
                  onChanged: (v) {
                    setDialogState(() {
                      manual = v ?? false;
                      if (!manual) {
                        ctrl.text = AppState.defaultBaseUrl;
                      } else if (ctrl.text.trim().isEmpty) {
                        ctrl.text = AppState.defaultBaseUrl;
                      }
                    });
                  },
                  title: const Text(
                    'Gunakan URL server manual',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                  ),
                  subtitle: const Text(
                    'Centang hanya jika memakai server lain / pengembangan.',
                    style: TextStyle(fontSize: 11.5),
                  ),
                  controlAffinity: ListTileControlAffinity.leading,
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  visualDensity: VisualDensity.compact,
                ),
                const SizedBox(height: 8),
                Text(
                  manual
                      ? 'Gunakan IP LAN komputer server (mis. http://192.168.1.10:8000) atau domain HTTPS hosting.'
                      : 'Server resmi: ${AppState.defaultBaseUrl}',
                  style: const TextStyle(fontSize: 11.5, height: 1.4),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
            FilledButton(
              onPressed: () {
                if (formKey.currentState?.validate() ?? false) Navigator.pop(ctx, true);
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
    if (saved == true) {
      await state.setManualMode(manual, baseUrl: ctrl.text);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              manual
                  ? 'URL server manual diperbarui.'
                  : 'Kembali menggunakan server resmi.',
            ),
          ),
        );
      }
    }
    ctrl.dispose();
  }

  Future<void> _logout(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.logout_rounded, color: AppColors.rose, size: 32),
        title: const Text('Keluar dari Akun?'),
        content: const Text('Token di HP akan dihapus dan Anda perlu login kembali untuk mengelola siswa.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.rose,
              minimumSize: const Size(96, 44),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      await AppScope.read(context).logout();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final user = state.user;
    final theme = Theme.of(context);

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        Container(
          decoration: const BoxDecoration(
            gradient: AppColors.primaryGradient,
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(34)),
          ),
          child: Stack(
            children: [
              Positioned(
                top: -50,
                right: -40,
                child: Container(
                  width: 160,
                  height: 160,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: 0.1)),
                ),
              ),
              SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
                  child: Column(
                    children: [
                      Container(
                        width: 78,
                        height: 78,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.22),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white.withValues(alpha: 0.4), width: 2),
                        ),
                        child: Text(
                          user?.initial ?? '?',
                          style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w900),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        user?.name ?? '-',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w900),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        user?.email ?? '-',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white70, fontSize: 12.5, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.verified_user_rounded, color: Colors.white, size: 15),
                            const SizedBox(width: 6),
                            Text(
                              'Role: ${user?.roleLabel ?? '-'}',
                              style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SectionCard(
                title: 'Server & Koneksi',
                icon: Icons.dns_rounded,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'URL Server Aktif',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Pill(
                          label: state.manualBaseUrl ? 'Manual' : 'Default',
                          icon: state.manualBaseUrl ? Icons.tune_rounded : Icons.verified_rounded,
                          color: state.manualBaseUrl ? AppColors.amber : AppColors.teal,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.teal.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: SelectableText(
                        state.api.baseUrl,
                        style: const TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.teal,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () => _ubahServer(context),
                        icon: const Icon(Icons.edit_rounded, size: 18),
                        label: const Text('Ubah URL Server'),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              SectionCard(
                title: 'Pembaruan Aplikasi',
                icon: Icons.system_update_rounded,
                accent: AppColors.green,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Versi terpasang ${AppVersion.label}. Aplikasi memeriksa pembaruan otomatis saat dibuka, lalu menawarkan unduhan APK dari GitHub Release.',
                      style: const TextStyle(fontSize: 12.5, height: 1.45),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () => UpdateChecker.manualCheck(context),
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        label: const Text('Cek Pembaruan Sekarang'),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              SectionCard(
                title: 'Format RFID NFC → RC522',
                icon: Icons.nfc_rounded,
                accent: AppColors.teal,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Saat kartu ditempel ke HP, aplikasi membaca UID mentah lalu mengubahnya menjadi angka desimal big-endian:',
                      style: TextStyle(fontSize: 12.5, height: 1.45),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                      decoration: BoxDecoration(
                        gradient: AppColors.primaryGradient,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'UID hex 853392AA',
                            style: TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.w600),
                          ),
                          SizedBox(height: 4),
                          Text(
                            '2234749610',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              fontFamily: 'monospace',
                              letterSpacing: 1.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Nilai 10 digit itulah yang disimpan sebagai rfid_tag dan dibaca oleh reader RC522, sehingga absensi dari HP maupun reader ESP32 selalu cocok.',
                      style: TextStyle(fontSize: 12.5, height: 1.45),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              SectionCard(
                title: 'Tentang Aplikasi',
                icon: Icons.info_rounded,
                accent: AppColors.pink,
                child: Column(
                  children: [
                    _InfoRow(label: 'Aplikasi', value: 'Absen RFID Mobile'),
                    const Divider(height: 18),
                    _InfoRow(label: 'Versi', value: '${AppVersion.label} (${AppVersion.build})'),
                    const Divider(height: 18),
                    _InfoRow(label: 'Material Design', value: 'Material 3 Colorful'),
                    const Divider(height: 18),
                    _InfoRow(label: 'APK Rilis', value: 'v7 • v8 • x64'),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.rose.withValues(alpha: 0.12),
                    foregroundColor: AppColors.rose,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  onPressed: () => _logout(context),
                  icon: const Icon(Icons.logout_rounded),
                  label: const Text('Keluar Akun'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Text(
          value,
          style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w800),
        ),
      ],
    );
  }
}
