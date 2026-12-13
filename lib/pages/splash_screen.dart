import 'package:flutter/material.dart';
import '../config/theme/app_colors.dart';
import '../services/token_storage.dart';
import 'auth/login_screen.dart';
import 'owner/owner_shell.dart';
import 'tenant/tenant_shell.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    // Jeda singkat supaya logo sempat terlihat
    await Future.delayed(Duration(milliseconds: 600));
    final refresh = await TokenStorage.refreshToken();
    final role = await TokenStorage.role();
    if (!mounted) return;

    // Ada sesi tersimpan: langsung masuk. Token access yang kedaluwarsa
    // akan diperbarui otomatis oleh ApiClient (lewat refresh token).
    final Widget next;
    if (refresh == null || role == null) {
      next = LoginScreen();
    } else if (role == 'owner') {
      next = OwnerShell();
    } else {
      next = TenantShell();
    }

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => next),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.apartment, size: 72, color: AppColors.primary),
            SizedBox(height: 16),
            Text('Kostify',
                style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    color: AppColors.dark)),
            SizedBox(height: 24),
            CircularProgressIndicator(),
          ],
        ),
      ),
    );
  }
}