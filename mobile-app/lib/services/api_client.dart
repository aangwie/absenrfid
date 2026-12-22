import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../models/models.dart';

class ApiException implements Exception {
  final String message;
  final int? status;
  final Map<String, String> fieldErrors;

  const ApiException(this.message, {this.status, this.fieldErrors = const {}});

  bool get isUnauthorized => status == 401;

  @override
  String toString() => message;
}

String normalizeBaseUrl(String input) {
  var url = input.trim();
  if (url.isEmpty) return url;
  if (!url.startsWith('http://') && !url.startsWith('https://')) {
    url = 'http://$url';
  }
  while (url.endsWith('/')) {
    url = url.substring(0, url.length - 1);
  }
  return url;
}

class ApiClient {
  ApiClient({String baseUrl = ''}) : _baseUrl = normalizeBaseUrl(baseUrl);

  String _baseUrl;
  String? token;
  void Function()? onUnauthorized;
  final http.Client _client = http.Client();

  String get baseUrl => _baseUrl;
  set baseUrl(String value) => _baseUrl = normalizeBaseUrl(value);

  Uri _uri(String path, [Map<String, String>? query]) {
    final base = Uri.parse('$_baseUrl$path');
    if (query == null || query.isEmpty) return base;
    return base.replace(queryParameters: {...base.queryParameters, ...query});
  }

  Map<String, String> _headers({bool auth = true, bool json = true}) {
    return {
      if (json) 'Accept': 'application/json',
      if (auth && token != null) 'Authorization': 'Bearer $token',
    };
  }

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw const ApiException(
        'Koneksi ke server timeout. Periksa alamat server dan jaringan.',
      );
    } on SocketException {
      throw const ApiException(
        'Tidak dapat terhubung ke server. Periksa URL server, WiFi/data, dan pastikan server Laravel berjalan.',
      );
    } on HandshakeException {
      throw const ApiException('Koneksi HTTPS gagal (sertifikat tidak valid).');
    } on http.ClientException catch (e) {
      throw ApiException('Koneksi gagal: ${e.message}');
    } on FormatException {
      throw const ApiException('Respons server tidak valid.');
    }
  }

  Map<String, dynamic> _decode(http.Response res, {bool notifyAuth = true}) {
    Map<String, dynamic> body = {};
    if (res.bodyBytes.isNotEmpty) {
      try {
        final decoded = jsonDecode(utf8.decode(res.bodyBytes));
        if (decoded is Map<String, dynamic>) body = decoded;
      } catch (_) {
        // Biarkan kosong; ditangani di bawah.
      }
    }

    if (res.statusCode >= 200 && res.statusCode < 300) {
      return body;
    }

    if (res.statusCode == 401 && notifyAuth) {
      onUnauthorized?.call();
    }

    final fieldErrors = <String, String>{};
    final errors = body['errors'];
    if (errors is Map) {
      for (final entry in errors.entries) {
        final v = entry.value;
        if (v is List && v.isNotEmpty) {
          fieldErrors[entry.key.toString()] = v.first.toString();
        } else if (v != null) {
          fieldErrors[entry.key.toString()] = v.toString();
        }
      }
    }

    var message = (body['message'] ?? body['pesan'] ?? '').toString().trim();
    if (fieldErrors.isNotEmpty) {
      message = fieldErrors.values.first;
    }
    if (message.isEmpty) {
      message = 'Terjadi kesalahan pada server (HTTP ${res.statusCode}).';
    }
    if (res.statusCode == 401 && fieldErrors.isEmpty && body['kode'] == null) {
      message = 'Email atau password salah.';
    }

    throw ApiException(message, status: res.statusCode, fieldErrors: fieldErrors);
  }

  Future<Map<String, dynamic>> _request(
    String method,
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? query,
    bool auth = true,
    bool notifyAuth = true,
    Duration timeout = const Duration(seconds: 20),
  }) {
    return _guard(() async {
      final uri = _uri(path, query);
      final headers = _headers(auth: auth);
      if (body != null) headers['Content-Type'] = 'application/json';

      late http.Response res;
      switch (method) {
        case 'GET':
          res = await _client.get(uri, headers: headers).timeout(timeout);
        case 'POST':
          res = await _client
              .post(uri, headers: headers, body: body == null ? null : jsonEncode(body))
              .timeout(timeout);
        case 'DELETE':
          res = await _client.delete(uri, headers: headers).timeout(timeout);
        default:
          throw const ApiException('Metode HTTP tidak didukung.');
      }
      return _decode(res, notifyAuth: notifyAuth);
    });
  }

  Future<LoginResult> login(String email, String password) async {
    final body = await _request(
      'POST',
      '/api/mobile/login',
      body: {'email': email.trim(), 'password': password, 'device': 'Android'},
      auth: false,
      notifyAuth: false,
    );
    final user = User.fromJson((body['user'] as Map?)?.cast<String, dynamic>() ?? {});
    return LoginResult(token: (body['token'] ?? '').toString(), user: user);
  }

  Future<User> me() async {
    final body = await _request('GET', '/api/mobile/me');
    return User.fromJson((body['user'] as Map?)?.cast<String, dynamic>() ?? {});
  }

  Future<void> logout() async {
    await _request('POST', '/api/mobile/logout', auth: true, notifyAuth: false);
  }

  Future<DashboardData> dashboard() async {
    final body = await _request('GET', '/api/mobile/dashboard');
    return DashboardData.fromJson(body);
  }

  Future<List<Kelas>> kelas() async {
    final body = await _request('GET', '/api/mobile/kelas');
    final list = (body['data'] as List?) ?? const [];
    return list
        .whereType<Map>()
        .map((e) => Kelas.fromJson(e.cast<String, dynamic>()))
        .toList();
  }

  Future<SiswaPage> siswaList({
    String? q,
    int? kelasId,
    int page = 1,
    int perPage = 20,
  }) async {
    final query = <String, String>{
      'page': '$page',
      'per_page': '$perPage',
      if (q != null && q.trim().isNotEmpty) 'q': q.trim(),
      if (kelasId != null) 'kelas_id': '$kelasId',
    };
    final body = await _request('GET', '/api/mobile/siswa', query: query);
    final list = (body['data'] as List?) ?? const [];
    final meta = (body['meta'] as Map?)?.cast<String, dynamic>() ?? {};
    return SiswaPage(
      items: list
          .whereType<Map>()
          .map((e) => Siswa.fromJson(e.cast<String, dynamic>()))
          .toList(),
      currentPage: (meta['current_page'] as num?)?.toInt() ?? 1,
      lastPage: (meta['last_page'] as num?)?.toInt() ?? 1,
      total: (meta['total'] as num?)?.toInt() ?? 0,
    );
  }

  Future<({bool exists, String? nama, String? nisn})> cekRfid(
    String tag, {
    int? ignoreId,
  }) async {
    final body = await _request(
      'GET',
      '/api/mobile/siswa/cek-rfid',
      query: {
        'rfid_tag': tag,
        if (ignoreId != null) 'ignore_id': '$ignoreId',
      },
    );
    return (
      exists: body['exists'] == true,
      nama: body['nama']?.toString(),
      nisn: body['nisn']?.toString(),
    );
  }

  Future<Siswa> saveSiswa({
    int? id,
    required Map<String, String> fields,
    String? fotoPath,
    bool hapusFoto = false,
  }) {
    return _guard(() async {
      final path = id == null ? '/api/mobile/siswa' : '/api/mobile/siswa/$id';
      final uri = _uri(path);
      final request = http.MultipartRequest('POST', uri);
      request.headers.addAll(_headers());
      request.fields.addAll(fields);
      if (hapusFoto) request.fields['hapus_foto'] = '1';
      if (fotoPath != null && fotoPath.isNotEmpty) {
        request.files.add(await http.MultipartFile.fromPath('foto', fotoPath));
      }

      final streamed = await request.send().timeout(const Duration(seconds: 45));
      final res = await http.Response.fromStream(streamed);
      final body = _decode(res);
      final data = body['data'];
      if (data is! Map) {
        throw const ApiException('Respons server tidak valid.');
      }
      return Siswa.fromJson(data.cast<String, dynamic>());
    });
  }

  Future<void> deleteSiswa(int id) async {
    await _request('DELETE', '/api/mobile/siswa/$id');
  }

  void dispose() => _client.close();
}
