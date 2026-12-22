import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/app_info.dart';
import '../models/models.dart';
import '../services/api_client.dart';

class AppState extends ChangeNotifier {
  static const String defaultBaseUrl = AppVersion.defaultServer;

  final ApiClient api = ApiClient(baseUrl: defaultBaseUrl);
  final ValueNotifier<int> siswaChanged = ValueNotifier<int>(0);

  SharedPreferences? _prefs;
  User? user;
  String? token;
  bool manualBaseUrl = false;
  bool initialized = false;
  bool _clearing = false;

  bool get isLoggedIn => token != null && user != null;

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    manualBaseUrl = _prefs!.getBool('manual_base_url') ?? false;
    final savedBase = _prefs!.getString('base_url');
    api.baseUrl = manualBaseUrl && savedBase != null && savedBase.trim().isNotEmpty
        ? normalizeBaseUrl(savedBase)
        : defaultBaseUrl;
    token = _prefs!.getString('token');
    final rawUser = _prefs!.getString('user');
    if (rawUser != null && rawUser.isNotEmpty) {
      try {
        user = User.fromJson((jsonDecode(rawUser) as Map).cast<String, dynamic>());
      } catch (_) {
        user = null;
      }
    }
    api.token = token;
    api.onUnauthorized = _onUnauthorized;
    initialized = true;

    if (isLoggedIn) {
      unawaited(_validateSession());
    }
  }

  Future<void> _validateSession() async {
    try {
      final fresh = await api.me();
      user = fresh;
      await _persistUser();
      notifyListeners();
    } on ApiException catch (e) {
      if (e.status == 401) {
        await _clearSession();
      }
    } catch (_) {
      // Offline: biarkan sesi tersimpan, layar utama akan menampilkan tombol coba lagi.
    }
  }

  Future<String?> login(
    String baseUrlInput,
    String email,
    String password, {
    bool manual = false,
  }) async {
    final normalized = normalizeBaseUrl(manual ? baseUrlInput : defaultBaseUrl);
    if (normalized.isEmpty) {
      return 'URL server wajib diisi.';
    }
    final parsed = Uri.tryParse(normalized);
    if (parsed == null || !parsed.hasAuthority) {
      return 'URL server tidak valid. Contoh: http://192.168.1.10:8000';
    }
    try {
      api.baseUrl = normalized;
      final res = await api.login(email, password);
      token = res.token;
      user = res.user;
      api.token = token;
      manualBaseUrl = manual;
      await _prefs!.setBool('manual_base_url', manual);
      await _prefs!.setString('base_url', api.baseUrl);
      await _prefs!.setString('token', token!);
      await _persistUser();
      notifyListeners();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Login gagal. Coba lagi.';
    }
  }

  /// Ubah mode URL server. Bila [manual] false, selalu kembali ke server resmi.
  Future<void> setManualMode(bool manual, {String? baseUrl}) async {
    var normalized = normalizeBaseUrl(baseUrl ?? api.baseUrl);
    if (manual && normalized.isEmpty) {
      normalized = defaultBaseUrl;
    }
    manualBaseUrl = manual;
    api.baseUrl = manual ? normalized : defaultBaseUrl;
    await _prefs?.setBool('manual_base_url', manual);
    await _prefs?.setString('base_url', api.baseUrl);
    notifyListeners();
  }

  Future<void> logout() async {
    try {
      if (api.token != null) {
        await api.logout();
      }
    } catch (_) {
      // Tetap logout lokal walau server tidak bisa dihubungi.
    }
    await _clearSession();
  }

  void _onUnauthorized() {
    if (_clearing) return;
    unawaited(_clearSession());
  }

  Future<void> _clearSession() async {
    if (_clearing) return;
    _clearing = true;
    final prefs = _prefs;
    token = null;
    user = null;
    api.token = null;
    if (prefs != null) {
      try {
        await prefs.remove('token');
        await prefs.remove('user');
      } catch (_) {
        // abaikan
      }
    }
    _clearing = false;
    notifyListeners();
  }

  Future<void> _persistUser() async {
    if (user == null) return;
    await _prefs?.setString('user', jsonEncode(user!.toJson()));
  }

  void notifySiswaChanged() {
    siswaChanged.value = siswaChanged.value + 1;
  }

  @override
  void dispose() {
    siswaChanged.dispose();
    api.dispose();
    super.dispose();
  }
}

class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child})
      : super(notifier: state);

  static AppState of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope tidak ditemukan di widget tree.');
    return scope!.notifier!;
  }

  static AppState read(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope tidak ditemukan di widget tree.');
    return scope!.notifier!;
  }
}
