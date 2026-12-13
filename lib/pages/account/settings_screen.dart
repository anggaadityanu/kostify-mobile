import 'package:flutter/material.dart';
import '../../state/app_settings.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  static const _colors = {
    'Hijau': Color(0xFF00B98E),
    'Biru': Color(0xFF2563EB),
    'Ungu': Color(0xFF7C3AED),
    'Oranye': Color(0xFFEA580C),
    'Merah': Color(0xFFDC2626),
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: ListView(
        children: [
          const _Header('Notifikasi'),
          ValueListenableBuilder<bool>(
            valueListenable: AppSettings.notifEnabled,
            builder: (_, on, __) => SwitchListTile(
              title: const Text('Terima notifikasi'),
              subtitle: const Text('Pemberitahuan tagihan, booking, dan keluhan'),
              value: on,
              onChanged: AppSettings.setNotif,
            ),
          ),
          const _Header('Bahasa'),
          ValueListenableBuilder<String>(
            valueListenable: AppSettings.language,
            builder: (_, lang, __) => Column(
              children: [
                RadioListTile<String>(
                  title: const Text('Bahasa Indonesia'),
                  value: 'id',
                  groupValue: lang,
                  onChanged: (v) => AppSettings.setLanguage(v!),
                ),
                RadioListTile<String>(
                  title: const Text('English'),
                  value: 'en',
                  groupValue: lang,
                  onChanged: (v) => AppSettings.setLanguage(v!),
                ),
              ],
            ),
          ),
          const _Header('Tema'),
          ValueListenableBuilder<ThemeMode>(
            valueListenable: AppSettings.themeMode,
            builder: (_, mode, __) => Column(
              children: [
                RadioListTile<ThemeMode>(
                  title: const Text('Ikuti sistem'),
                  value: ThemeMode.system,
                  groupValue: mode,
                  onChanged: (v) => AppSettings.setTheme(v!),
                ),
                RadioListTile<ThemeMode>(
                  title: const Text('Terang'),
                  value: ThemeMode.light,
                  groupValue: mode,
                  onChanged: (v) => AppSettings.setTheme(v!),
                ),
                RadioListTile<ThemeMode>(
                  title: const Text('Gelap'),
                  value: ThemeMode.dark,
                  groupValue: mode,
                  onChanged: (v) => AppSettings.setTheme(v!),
                ),
              ],
            ),
          ),
          const _Header('Warna Aksen'),
          ValueListenableBuilder<Color>(
            valueListenable: AppSettings.seedColor,
            builder: (_, seed, __) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Wrap(
                spacing: 12,
                children: [
                  for (final e in _colors.entries)
                    GestureDetector(
                      onTap: () => AppSettings.setSeed(e.value),
                      child: CircleAvatar(
                        radius: 20,
                        backgroundColor: e.value,
                        child: seed.value == e.value.value
                            ? const Icon(Icons.check, color: Colors.white)
                            : null,
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final String text;
  const _Header(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
      child: Text(text,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
    );
  }
}