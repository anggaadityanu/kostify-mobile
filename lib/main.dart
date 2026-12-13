import 'package:flutter/material.dart';
import 'pages/splash_screen.dart';
import 'services/push_service.dart';
import 'state/app_settings.dart';
import 'config/theme/app_colors.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppSettings.load();
  await PushService.init();
  runApp(const KostifyApp());
}

ThemeData _buildTheme(Color seed, Brightness brightness) {
  final isDark = brightness == Brightness.dark;
  final bg = isDark ? const Color(0xFF0F1412) : const Color(0xFFF7F9FB);
  final card = isDark ? const Color(0xFF161D1A) : Colors.white;
  final border = isDark ? const Color(0xFF2A332F) : const Color(0xFFEDF0F3);
  final fg = isDark ? const Color(0xFFF1F5F4) : const Color(0xFF0E2E50);

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: ColorScheme.fromSeed(seedColor: seed, brightness: brightness),
    scaffoldBackgroundColor: bg,
    cardColor: card,
    dividerTheme: DividerThemeData(
      color: border,
      thickness: 0.8,
      space: 1,
    ),
    cardTheme: CardTheme(
      color: card,
      elevation: 0,
      shadowColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: border, width: 0.8),
      ),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: bg,
      foregroundColor: fg,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: TextStyle(
        color: fg,
        fontSize: 20,
        fontWeight: FontWeight.w700,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: card,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: border, width: 0.8),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: border, width: 0.8),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: seed, width: 1.4),
      ),
    ),
    chipTheme: ChipThemeData(
      side: BorderSide(color: border, width: 0.8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: card,
      indicatorColor: seed.withAlpha(45),
      surfaceTintColor: Colors.transparent,
      elevation: 0,
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: seed,
        foregroundColor: Colors.white,
        elevation: 0,
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
  );
}

class KostifyApp extends StatelessWidget {
  const KostifyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Color>(
      valueListenable: AppSettings.seedColor,
      builder: (_, seed, __) => ValueListenableBuilder<ThemeMode>(
        valueListenable: AppSettings.themeMode,
        builder: (_, mode, __) => MaterialApp(
          key: ValueKey('${seed.value}-${mode.index}'),
          title: 'Kostify',
          debugShowCheckedModeBanner: false,
          themeMode: mode,
          theme: _buildTheme(seed, Brightness.light),
          darkTheme: _buildTheme(seed, Brightness.dark),
          home: const SplashScreen(),
        ),
      ),
    );
  }
}