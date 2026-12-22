import 'package:material_ui/material_ui.dart';

import '../core/app_info.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _serverCtrl;
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _obscure = true;
  bool _loading = false;
  bool _manual = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final state = AppScope.read(context);
    _manual = state.manualBaseUrl;
    _serverCtrl = TextEditingController(
      text: _manual ? state.api.baseUrl : AppState.defaultBaseUrl,
    );
  }

  @override
  void dispose() {
    _serverCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    final state = AppScope.read(context);
    final err = await state.login(
      _manual ? _serverCtrl.text : AppState.defaultBaseUrl,
      _emailCtrl.text,
      _passwordCtrl.text,
      manual: _manual,
    );
    if (!mounted) return;
    setState(() {
      _loading = false;
      _error = err;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final cardColor = dark ? const Color(0xFF1B1830) : Colors.white;

    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF4527D9), Color(0xFF7B3FFF), Color(0xFFFF4F8B)],
              ),
            ),
          ),
          Positioned(
            top: -90,
            right: -70,
            child: _decorCircle(230, Colors.white.withValues(alpha: 0.11)),
          ),
          Positioned(
            top: 180,
            left: -80,
            child: _decorCircle(180, const Color(0xFF00E5FF).withValues(alpha: 0.14)),
          ),
          Positioned(
            bottom: -100,
            right: -40,
            child: _decorCircle(260, const Color(0xFFFFD54F).withValues(alpha: 0.13)),
          ),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(22, 22, 22, 22 + MediaQuery.of(context).viewInsets.bottom * 0.2),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 64,
                            height: 64,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(22),
                              border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
                            ),
                            child: const Icon(Icons.nfc_rounded, color: Colors.white, size: 36),
                          ),
                          const SizedBox(width: 14),
                          const Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Absen RFID',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 28,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: -0.5,
                                ),
                              ),
                              Text(
                                'Absensi Sekolah Modern',
                                style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 26),
                      Container(
                        padding: const EdgeInsets.all(22),
                        decoration: BoxDecoration(
                          color: cardColor,
                          borderRadius: BorderRadius.circular(28),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.18),
                              blurRadius: 30,
                              offset: const Offset(0, 14),
                            ),
                          ],
                        ),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                'Masuk ke Akun',
                                style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Kelola data siswa dan scan kartu RFID langsung dari HP.',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                  height: 1.4,
                                ),
                              ),
                              if (_error != null) ...[
                                const SizedBox(height: 14),
                                ErrorBanner(
                                  message: _error!,
                                  onClose: () => setState(() => _error = null),
                                ),
                              ],
                              const SizedBox(height: 18),
                              TextFormField(
                                controller: _serverCtrl,
                                enabled: _manual,
                                keyboardType: TextInputType.url,
                                textInputAction: TextInputAction.next,
                                decoration: InputDecoration(
                                  labelText: 'URL Server',
                                  hintText: 'http://192.168.1.10:8000',
                                  helperText: _manual
                                      ? 'Masukkan alamat server manual, contoh http://192.168.1.10:8000'
                                      : 'Server resmi digunakan otomatis.',
                                  prefixIcon: Icon(_manual ? Icons.dns_rounded : Icons.lock_rounded),
                                ),
                                validator: (v) {
                                  if (!_manual) return null;
                                  if (v == null || v.trim().isEmpty) return 'URL server wajib diisi.';
                                  final u = Uri.tryParse(
                                    v.contains('://') ? v.trim() : 'http://${v.trim()}',
                                  );
                                  if (u == null || !u.hasAuthority) {
                                    return 'URL tidak valid. Contoh: http://192.168.1.10:8000';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 4),
                              CheckboxListTile(
                                value: _manual,
                                onChanged: _loading
                                    ? null
                                    : (v) {
                                        setState(() {
                                          _manual = v ?? false;
                                          if (!_manual) {
                                            _serverCtrl.text = AppState.defaultBaseUrl;
                                          } else if (_serverCtrl.text.trim().isEmpty) {
                                            _serverCtrl.text = AppState.defaultBaseUrl;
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
                              const SizedBox(height: 10),
                              TextFormField(
                                controller: _emailCtrl,
                                keyboardType: TextInputType.emailAddress,
                                textInputAction: TextInputAction.next,
                                autofillHints: const [AutofillHints.email],
                                decoration: const InputDecoration(
                                  labelText: 'Email',
                                  hintText: 'admin@sekolah.test',
                                  prefixIcon: Icon(Icons.alternate_email_rounded),
                                ),
                                validator: (v) {
                                  final t = (v ?? '').trim();
                                  if (t.isEmpty) return 'Email wajib diisi.';
                                  if (!t.contains('@') || !t.contains('.')) return 'Format email tidak valid.';
                                  return null;
                                },
                              ),
                              const SizedBox(height: 14),
                              TextFormField(
                                controller: _passwordCtrl,
                                obscureText: _obscure,
                                textInputAction: TextInputAction.done,
                                autofillHints: const [AutofillHints.password],
                                onFieldSubmitted: (_) => _submit(),
                                decoration: InputDecoration(
                                  labelText: 'Password',
                                  prefixIcon: const Icon(Icons.lock_rounded),
                                  suffixIcon: IconButton(
                                    tooltip: _obscure ? 'Tampilkan password' : 'Sembunyikan password',
                                    onPressed: () => setState(() => _obscure = !_obscure),
                                    icon: Icon(
                                      _obscure ? Icons.visibility_rounded : Icons.visibility_off_rounded,
                                    ),
                                  ),
                                ),
                                validator: (v) {
                                  if (v == null || v.isEmpty) return 'Password wajib diisi.';
                                  return null;
                                },
                              ),
                              const SizedBox(height: 20),
                              GradientButton(
                                label: 'Masuk',
                                icon: Icons.login_rounded,
                                loading: _loading,
                                onPressed: _submit,
                              ),
                              const SizedBox(height: 16),
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: AppColors.teal.withValues(alpha: 0.09),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: const Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Icon(Icons.nfc_rounded, size: 18, color: AppColors.teal),
                                    SizedBox(width: 9),
                                    Expanded(
                                      child: Text(
                                        'Scan NFC menghasilkan UID desimal big-endian yang sama persis dengan pembacaan reader RC522.',
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          color: AppColors.teal,
                                          fontWeight: FontWeight.w600,
                                          height: 1.35,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        'Absen RFID Mobile • ${AppVersion.label}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _decorCircle(double size, Color color) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(shape: BoxShape.circle, color: color),
    );
  }
}
