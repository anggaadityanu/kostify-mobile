import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import '../repositories/device_repository.dart';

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
    if (_token != null) await DeviceRepository.register(_token!);
  }
}