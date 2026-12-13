import 'package:flutter/foundation.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import '../repositories/device_repository.dart';
import 'package:flutter/foundation.dart';

class PushService {
  static String? _token;

  static Future<void> init() async {
    await Firebase.initializeApp();
    final messaging = FirebaseMessaging.instance;
    await messaging.requestPermission();
    _token = await messaging.getToken();

    messaging.onTokenRefresh.listen((t) {
      _token = t;
      DeviceRepository.register(t);
    });
  }

  /// Dipanggil setelah login berhasil, karena API butuh token login.
  static Future<void> sendToken() async {
    try {
      final t = _token ?? await FirebaseMessaging.instance.getToken();
      if (t == null) {
        debugPrint('PUSH: token FCM belum tersedia');
        return;
      }
      _token = t;
      await DeviceRepository.register(t);
      debugPrint('PUSH: token dikirim ke server');
    } catch (e) {
      debugPrint('PUSH ERROR: $e');
    }
  }
}