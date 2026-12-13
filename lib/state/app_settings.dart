import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppSettings {
  static final themeMode = ValueNotifier<ThemeMode>(ThemeMode.system);
  static final seedColor = ValueNotifier<Color>(const Color(0xFF00B98E));
  static final notifEnabled = ValueNotifier<bool>(true);
  static final language = ValueNotifier<String>('id');

  static final isDark = ValueNotifier<bool>(false);

  static void _recalcDark() {
    if (themeMode.value == ThemeMode.dark) {
      isDark.value = true;
    } else if (themeMode.value == ThemeMode.light) {
      isDark.value = false;
    } else {
      isDark.value = WidgetsBinding.instance.platformDispatcher.platformBrightness == Brightness.dark;
    }
  }

  static Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    themeMode.value = ThemeMode.values[p.getInt('theme') ?? 0];
    _recalcDark();
    seedColor.value = Color(p.getInt('seed') ?? 0xFF00B98E);
    notifEnabled.value = p.getBool('notif') ?? true;
    language.value = p.getString('lang') ?? 'id';
  }

  static Future<void> setTheme(ThemeMode m) async {
    themeMode.value = m;
    _recalcDark();
    final p = await SharedPreferences.getInstance();
    await p.setInt('theme', m.index);
  }

  static Future<void> setSeed(Color c) async {
    seedColor.value = c;
    final p = await SharedPreferences.getInstance();
    await p.setInt('seed', c.value);
  }

  static Future<void> setNotif(bool v) async {
    notifEnabled.value = v;
    final p = await SharedPreferences.getInstance();
    await p.setBool('notif', v);
  }

  static Future<void> setLanguage(String code) async {
    language.value = code;
    final p = await SharedPreferences.getInstance();
    await p.setString('lang', code);
  }
}