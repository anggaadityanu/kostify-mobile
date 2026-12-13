import '../../services/push_service.dart';
import 'package:flutter/material.dart';
import '../../config/theme/app_colors.dart';
import '../../utils/validators.dart';
import '../../widgets/auth_header.dart';
import '../../widgets/google_button.dart';
import '../../widgets/password_field.dart';
import 'login_screen.dart';
import '../../repositories/auth_repository.dart';
import '../../services/api_client.dart';
import '../../state/sesi.dart';
import '../tenant/tenant_shell.dart';
import 'package:google_sign_in/google_sign_in.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  String _pesanError(ApiException e) {
    final errs = e.errors;
    if (errs == null || errs.isEmpty) return e.message;
    final first = errs.values.first;
    if (first is List && first.isNotEmpty) return first.first.toString();
    return e.message;
  }

  Future<void> _loginGoogle() async {
    setState(() => _loading = true);
    try {
      final gsi = GoogleSignIn(
        scopes: ['email', 'profile'],
      );
      final account = await gsi.signIn();
      if (account == null) {
        debugPrint('GOOGLE: account null');
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Tidak ada akun Google yang dipilih.')),
        );
        return;
      }

      final idToken = (await account.authentication).accessToken;
      if (idToken == null) {
        throw ApiException('Google tidak mengembalikan token.');
      }

      await AuthRepository.loginWithGoogle(idToken);
      await PushService.sendToken();
      if (!mounted) return;
      Sesi.sudahLogin.value = true;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => TenantShell()),
        (route) => false,
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Daftar dengan Google gagal: $e')));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      await AuthRepository.register(
        name: _nameCtrl.text.trim(),
        email: _emailCtrl.text.trim(),
        password: _passCtrl.text,
        passwordConfirmation: _confirmCtrl.text,
      );
      if (!mounted) return;
      Sesi.sudahLogin.value = true;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => TenantShell()),
        (route) => false,
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(_pesanError(e))));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }
  

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(24, 8, 24, 24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AuthHeader(
                  icon: Icons.person_add_alt_1_outlined,
                  title: 'Buat Akun Baru',
                  subtitle: 'Daftar gratis dan mulai cari kamar impianmu.',
                ),
                SizedBox(height: 28),
                TextFormField(
                  controller: _nameCtrl,
                  textInputAction: TextInputAction.next,
                  textCapitalization: TextCapitalization.words,
                  validator: (v) =>
                      Validators.requiredField(v, 'Nama lengkap'),
                  decoration: InputDecoration(
                    labelText: 'Nama Lengkap',
                    hintText: 'Nama lengkap Anda',
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                ),
                SizedBox(height: 16),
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
                  hint: 'Min. 8 karakter',
                  validator: Validators.password,
                ),
                SizedBox(height: 16),
                PasswordField(
                  controller: _confirmCtrl,
                  label: 'Konfirmasi Password',
                  hint: 'Ulangi password',
                  textInputAction: TextInputAction.done,
                  validator: (v) {
                    if (v == null || v.isEmpty) {
                      return 'Konfirmasi password wajib diisi.';
                    }
                    if (v != _passCtrl.text) return 'Konfirmasi password tidak sama.';
                    return null;
                  },
                ),
                SizedBox(height: 24),
                ElevatedButton(
                  onPressed: _loading ? null : _submit,
                  child: Text('Daftar'),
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
                GoogleButton(label: 'Daftar dengan Google', onPressed: () => _loginGoogle()),
                SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('Sudah punya akun? ',
                        style: TextStyle(color: AppColors.textMuted)),
                    GestureDetector(
                      onTap: () => Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(builder: (_) => LoginScreen()),
                      ),
                      child: Text(
                        'Masuk',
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