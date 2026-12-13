import '../services/api_client.dart';
import '../services/token_storage.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthRepository {
  static Future<String> login(String email, String password) async {
    final data = await ApiClient.post(
      '/auth/login',
      {'email': email, 'password': password},
      auth: false,
    ) as Map<String, dynamic>;
    return _store(data);
  }

  static Future<String> register({
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
  }) async {
    final data = await ApiClient.post(
      '/auth/register',
      {
        'name': name,
        'email': email,
        'password': password,
        'password_confirmation': passwordConfirmation,
      },
      auth: false,
    ) as Map<String, dynamic>;
    return _store(data);
  }

  static Future<String> loginWithGoogle(String accessToken) async {
    final data = await ApiClient.post(
      '/auth/google',
      {'access_token': accessToken},
      auth: false,
    ) as Map<String, dynamic>;
    return _store(data);
  }

  static Future<void> logout() async {
    final refresh = await TokenStorage.refreshToken();
    if (refresh != null) {
      try {
        await ApiClient.post('/auth/logout', {'refresh_token': refresh}, auth: false);
      } catch (_) {}
    }
    await TokenStorage.clear();
    try {
      await GoogleSignIn().signOut();
    } catch (_) {}
  }

  static Future<Map<String, dynamic>> me() async {
    final data = await ApiClient.query('{ me { id name email role } }');
    return data['me'] as Map<String, dynamic>;
  }

  static Future<void> changePassword({
    required String current,
    required String newPassword,
    required String confirmation,
  }) async {
    await ApiClient.post('/auth/change-password', {
      'current_password': current,
      'new_password': newPassword,
      'new_password_confirmation': confirmation,
    });
  }

  static Future<String> _store(Map<String, dynamic> data) async {
    final role = (data['user'] as Map)['role'] as String;
    await TokenStorage.save(
      access: data['access_token'] as String,
      refresh: data['refresh_token'] as String,
      role: role,
    );
    return role;
  }
}