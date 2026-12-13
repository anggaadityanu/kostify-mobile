import 'package:flutter/material.dart';
import '../../config/theme/app_colors.dart';
import '../../utils/validators.dart';
import '../../widgets/auth_header.dart';
import '../../widgets/google_button.dart';
import '../../widgets/password_field.dart';
import 'forgot_password_screen.dart';
import 'register_screen.dart';
import '../tenant/tenant_shell.dart';
import '../../state/sesi.dart';
import '../owner/owner_shell.dart';
import '../../repositories/auth_repository.dart';
import '../../services/api_client.dart';
import '../owner/owner_shell.dart';
import '../tenant/tenant_shell.dart';
import '../../services/push_service.dart';
import 'package:google_sign_in/google_sign_in.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _remember = false;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  bool _loading = false;

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      final role = await AuthRepository.login(
        _emailCtrl.text.trim(),
        _passCtrl.text,
      );
      if (!mounted) return;
      await PushService.sendToken();
      _goHome(role);
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loginGoogle() async {
    setState(() => _loading = true);
    try {
      final gsi = GoogleSignIn(
        scopes: ['email', 'profile'],
      );
      // Putuskan sesi Google sebelumnya agar pilihan akun selalu muncul

      final account = await gsi.signIn();
      if (account == null) {
        debugPrint('GOOGLE: account null');
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Tidak ada akun Google yang dipilih.')),
        );
        return;
      }

      final auth = await account.authentication;
      final accessToken = (await account.authentication).accessToken;
      if (accessToken == null) {
        throw ApiException('Google tidak mengembalikan token.');
      }
      final role = await AuthRepository.loginWithGoogle(accessToken);
      await PushService.sendToken();
      if (!mounted) return;
      _goHome(role);
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Login Google gagal: $e')));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _goHome(String role) {
    final page = role == 'owner' ? OwnerShell() : TenantShell();
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => page),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(24, 48, 24, 24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AuthHeader(
                  title: 'Selamat Datang Kembali!',
                  subtitle: 'Masuk untuk melanjutkan ke akun Kostify kamu.',
                ),
                SizedBox(height: 28),
                TextFormField(
                  controller: _emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  validator: Validators.email,
                  decoration: InputDecoration(
                    labelText: 'Email',
                    hintText: 'contoh@gmail.com',
                    prefixIcon: Icon(Icons.mail_outline),
                  ),
                ),
                SizedBox(height: 16),
                PasswordField(
                  controller: _passCtrl,
                  textInputAction: TextInputAction.done,
                  validator: (v) =>
                      Validators.requiredField(v, 'Password'),
                ),
                SizedBox(height: 8),
                Row(
                  children: [
                    Checkbox(
                      value: _remember,
                      activeColor: AppColors.primary,
                      onChanged: (v) => setState(() => _remember = v ?? false),
                    ),
                    Text('Ingat Saya'),
                    Spacer(),
                    TextButton(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => ForgotPasswordScreen()),
                      ),
                      child: Text('Lupa Password?'),
                    ),
                  ],
                ),
                SizedBox(height: 8),
                ElevatedButton(
                  onPressed: _loading ? null : _submit,
                  child: _loading
                      ? SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white),
                        )
                      : Text('Masuk ke Akun Saya'),
                ),
                SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(child: Divider()),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 12),
                      child: Text('atau',
                          style: TextStyle(color: AppColors.textMuted)),
                    ),
                    Expanded(child: Divider()),
                  ],
                ),
                SizedBox(height: 20),
                GoogleButton(
                  label: 'Masuk dengan Google',
                  onPressed: _loading ? () {} : () => _loginGoogle(),
                ),
                SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('Belum punya akun? ',
                        style: TextStyle(color: AppColors.textMuted)),
                    GestureDetector(
                      onTap: () => Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                            builder: (_) => RegisterScreen()),
                      ),
                      child: Text(
                        'Daftar sekarang',
                        style: TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}