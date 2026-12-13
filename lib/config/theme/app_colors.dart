import 'package:flutter/material.dart';
import '../../state/app_settings.dart';

class AppColors {
  static Color get primary => AppSettings.seedColor.value;
  static const primaryDark = Color(0xFF00966F);

  static bool get _dark => AppSettings.isDark.value;

  static Color get light => _dark ? const Color(0xFF1B2A24) : const Color(0xFFEFFDF5);
  static Color get dark => _dark ? const Color(0xFFF1F5F4) : const Color(0xFF0E2E50);
  static Color get background => _dark ? const Color(0xFF0F1412) : const Color(0xFFF8FAFC);
  static Color get card => _dark ? const Color(0xFF1A221F) : Colors.white;
  static Color get textMuted => _dark ? const Color(0xFFB7C2BE) : const Color(0xFF6B7280);
  static Color get border => _dark ? const Color(0xFF2A332F) : const Color(0xFFEDF0F3);

  static const success = Color(0xFF16A34A);
  static const warning = Color(0xFFF59E0B);
  static const danger = Color(0xFFDC2626);

  static Color surface(BuildContext c) => card;
}