import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class TokenStorage {
  static const _storage = FlutterSecureStorage();
  static const _kAccess = 'access_token';
  static const _kRefresh = 'refresh_token';
  static const _kRole = 'role';

  static Future<void> save({
    required String access,
    required String refresh,
    required String role,
  }) async {
    await _storage.write(key: _kAccess, value: access);
    await _storage.write(key: _kRefresh, value: refresh);
    await _storage.write(key: _kRole, value: role);
  }

  static Future<String?> accessToken() => _storage.read(key: _kAccess);
  static Future<String?> refreshToken() => _storage.read(key: _kRefresh);
  static Future<String?> role() => _storage.read(key: _kRole);

  static Future<void> clear() async {
    await _storage.delete(key: _kAccess);
    await _storage.delete(key: _kRefresh);
    await _storage.delete(key: _kRole);
  }
}