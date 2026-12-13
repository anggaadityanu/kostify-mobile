import 'package:flutter/material.dart';
import '../../config/theme/app_colors.dart';
import '../../repositories/auth_repository.dart';
import '../../state/sesi.dart';
import '../account/about_screen.dart';
import '../account/change_password_screen.dart';
import '../account/settings_screen.dart';
import '../auth/login_screen.dart';
import 'complete_profile_screen.dart';
import 'notification_list_screen.dart';

class ProfileScreen extends StatelessWidget {
  final bool isOwner;
  const ProfileScreen({super.key, this.isOwner = false});

  void _confirmLogout(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar dari akun?'),
        content: const Text('Kamu harus masuk lagi untuk mengakses akunmu.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await AuthRepository.logout();
              Sesi.sudahLogin.value = false;
              if (!context.mounted) return;
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const LoginScreen()),
                (route) => false,
              );
            },
            child: const Text('Keluar', style: TextStyle(color: AppColors.danger)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          FutureBuilder<Map<String, dynamic>>(
            future: AuthRepository.me(),
            builder: (context, snap) {
              final name = snap.data?['name'] as String? ?? '...';
              final email = snap.data?['email'] as String? ?? '';
              final initial = name.isEmpty ? '?' : name[0].toUpperCase();
              return Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: cs.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: cs.outlineVariant),
                ),
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 36,
                      backgroundColor: cs.primary,
                      child: Text(initial,
                          style: TextStyle(
                              fontSize: 30,
                              fontWeight: FontWeight.w800,
                              color: cs.onPrimary)),
                    ),
                    const SizedBox(height: 12),
                    Text(name,
                        style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: cs.onSurface)),
                    const SizedBox(height: 2),
                    Text(email,
                        style: TextStyle(color: cs.onSurfaceVariant)),
                    if (!isOwner) ...[
                      const SizedBox(height: 10),
                      ValueListenableBuilder<bool>(
                        valueListenable: Sesi.profilLengkap,
                        builder: (_, lengkap, __) => Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                          decoration: BoxDecoration(
                            color: (lengkap ? AppColors.success : AppColors.warning)
                                .withAlpha(31),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            lengkap ? 'Profil Lengkap' : 'Profil Belum Lengkap',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: lengkap ? AppColors.success : AppColors.warning,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 16),
          Container(
            decoration: BoxDecoration(
              color: cs.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: cs.outlineVariant),
            ),
            child: Column(
              children: [
                if (!isOwner) ...[
                  _MenuTile(
                    icon: Icons.badge_outlined,
                    title: 'Lengkapi / Ubah Data Diri',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const CompleteProfileScreen()),
                    ),
                  ),
                  const Divider(height: 1),
                ],
                _MenuTile(
                  icon: Icons.lock_outline,
                  title: 'Ganti Password',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const ChangePasswordScreen()),
                  ),
                ),
                const Divider(height: 1),
                _MenuTile(
                  icon: Icons.notifications_outlined,
                  title: 'Notifikasi',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const NotificationListScreen()),
                  ),
                ),
                const Divider(height: 1),
                _MenuTile(
                  icon: Icons.settings_outlined,
                  title: 'Pengaturan',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const SettingsScreen()),
                  ),
                ),
                const Divider(height: 1),
                _MenuTile(
                  icon: Icons.info_outline,
                  title: 'Tentang Kostify',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const AboutScreen()),
                  ),
                ),
                const Divider(height: 1),
                _MenuTile(
                  icon: Icons.logout,
                  title: 'Keluar',
                  color: AppColors.danger,
                  onTap: () => _confirmLogout(context),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final Color? color;

  const _MenuTile({
    required this.icon,
    required this.title,
    required this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final c = color ?? cs.onSurface;
    return ListTile(
      leading: Icon(icon, color: c),
      title: Text(title, style: TextStyle(color: c, fontWeight: FontWeight.w600)),
      trailing: Icon(Icons.chevron_right, color: cs.onSurfaceVariant),
      onTap: onTap,
    );
  }
}