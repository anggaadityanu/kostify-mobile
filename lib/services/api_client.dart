import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import 'token_storage.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final Map<String, dynamic>? errors; // error validasi per field
  ApiException(this.message, {this.statusCode, this.errors});

  @override
  String toString() => message;
}

class ApiClient {
  // ----- REST -----
  static Future<dynamic> post(String path, Map<String, dynamic> body,
      {bool auth = true}) async {
    return _send(() async {
      final headers = await _headers(auth);
      return http.post(Uri.parse('${ApiConfig.baseUrl}$path'),
          headers: headers, body: jsonEncode(body));
    }, auth: auth);
  }

  static Future<dynamic> get(String path) async {
    return _send(() async {
      return http.get(Uri.parse('${ApiConfig.baseUrl}$path'),
          headers: await _headers(true));
    }, auth: true);
  }

  // ----- GraphQL (satu alamat, kirim query + variables) -----
  static Future<Map<String, dynamic>> query(String gql,
      {Map<String, dynamic>? variables}) async {
    final res = await _send(() async {
      return http.post(Uri.parse(ApiConfig.graphqlUrl),
          headers: await _headers(true),
          body: jsonEncode({'query': gql, 'variables': variables ?? {}}));
    }, auth: true);

    final map = res as Map<String, dynamic>;
    // GraphQL membalas 200 walau ada error: cek field "errors"
    if (map['errors'] != null) {
      final first = (map['errors'] as List).first as Map<String, dynamic>;
      throw ApiException(first['message'] as String? ?? 'Terjadi kesalahan.');
    }
    return map['data'] as Map<String, dynamic>;
  }

  // ----- Upload file (multipart) -----
  static Future<dynamic> multipart(
    String path, {
    required Map<String, String> fields,
    List<http.MultipartFile> files = const [],
  }) async {
    final token = await TokenStorage.accessToken();
    final req = http.MultipartRequest('PUT', Uri.parse('${ApiConfig.baseUrl}$path'));
    req.headers['Accept'] = 'application/json';
    req.headers['ngrok-skip-browser-warning'] = 'true';
    if (token != null) req.headers['Authorization'] = 'Bearer $token';
    req.fields.addAll(fields);
    req.files.addAll(files);

    http.Response res;
    try {
      final streamed = await req.send().timeout(const Duration(seconds: 30));
      res = await http.Response.fromStream(streamed);
    } catch (_) {
      throw ApiException('Tidak dapat terhubung ke server. Cek koneksi kamu.');
    }

    dynamic body;
    try {
      body = res.body.isEmpty ? null : jsonDecode(res.body);
    } catch (_) {
      throw ApiException('Server tidak dapat dihubungi (${res.statusCode}).');
    }
    if (res.statusCode >= 200 && res.statusCode < 300) return body;

    final detail = body is Map ? body['detail'] : null;
    if (detail is Map) {
      throw ApiException(
        detail['message'] as String? ?? 'Validasi gagal.',
        statusCode: res.statusCode,
        errors: (detail['errors'] as Map?)?.cast<String, dynamic>(),
      );
    }
    throw ApiException(
      detail is String ? detail : 'Terjadi kesalahan (${res.statusCode}).',
      statusCode: res.statusCode,
    );
  }

  // ----- Unduh file biner (PDF) -----
  static Future<List<int>> getBytes(String path) async {
    final token = await TokenStorage.accessToken();
    final headers = <String, String>{
      'ngrok-skip-browser-warning': 'true',
      if (token != null) 'Authorization': 'Bearer $token',
    };
    http.Response res;
    try {
      res = await http
          .get(Uri.parse('${ApiConfig.baseUrl}$path'), headers: headers)
          .timeout(const Duration(seconds: 30));
    } catch (_) {
      throw ApiException('Tidak dapat terhubung ke server.');
    }
    if (res.statusCode == 200) return res.bodyBytes;
    throw ApiException('Gagal mengunduh invoice (${res.statusCode}).',
        statusCode: res.statusCode);
  }

  // ----- internal -----
  static Future<Map<String, String>> _headers(bool auth) async {
    final h = {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      'ngrok-skip-browser-warning': 'true',
    };
    if (auth) {
      final token = await TokenStorage.accessToken();
      if (token != null) h['Authorization'] = 'Bearer $token';
    }
    return h;
  }

  static Future<dynamic> _send(Future<http.Response> Function() call,
      {required bool auth}) async {
    http.Response res;
    try {
      res = await call().timeout(const Duration(seconds: 15));
    } catch (_) {
      throw ApiException('Tidak dapat terhubung ke server. Cek koneksi kamu.');
    }

    // Token kedaluwarsa: coba tukar refresh token sekali, lalu ulangi
    if (res.statusCode == 401 && auth && await _refreshSession()) {
      try {
        res = await call().timeout(const Duration(seconds: 15));
      } catch (_) {
        throw ApiException('Tidak dapat terhubung ke server.');
      }
    }

    final body = res.body.isEmpty ? null : jsonDecode(res.body);
    if (res.statusCode >= 200 && res.statusCode < 300) return body;

    // Format error FastAPI: {"detail": "..."} atau {"detail": {"message", "errors"}}
    final detail = body is Map ? body['detail'] : null;
    if (detail is Map) {
      throw ApiException(
        detail['message'] as String? ?? 'Validasi gagal.',
        statusCode: res.statusCode,
        errors: (detail['errors'] as Map?)?.cast<String, dynamic>(),
      );
    }
    throw ApiException(
      detail is String ? detail : 'Terjadi kesalahan (${res.statusCode}).',
      statusCode: res.statusCode,
    );
  }

  static Future<bool> _refreshSession() async {
    final refresh = await TokenStorage.refreshToken();
    if (refresh == null) return false;
    try {
      final res = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/auth/refresh'),
        headers: {
          'Content-Type': 'application/json',
          'ngrok-skip-browser-warning': 'true',
        },
        body: jsonEncode({'refresh_token': refresh}),
      );
      if (res.statusCode != 200) {
        await TokenStorage.clear();
        return false;
      }
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      await TokenStorage.save(
        access: data['access_token'] as String,
        refresh: data['refresh_token'] as String,
        role: (data['user'] as Map)['role'] as String,
      );
      return true;
    } catch (_) {
      return false;
    }
  }
}