import 'package:flutter/foundation.dart';
import 'dart:io';
import '../services/api_client.dart';

class DeviceRepository {
  static Future<void> register(String token) async {
    try {
      await ApiClient.post('/device-tokens', {
        'fcm_token': token,
        'platform': Platform.isAndroid ? 'android' : 'ios',
      });
    } catch (e) {
      debugPrint('DEVICE REGISTER ERROR: $e');
    }
  }
}