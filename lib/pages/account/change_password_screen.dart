import 'package:flutter/material.dart';
import '../../repositories/auth_repository.dart';
import '../../services/api_client.dart';
import '../../widgets/password_field.dart';

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _currentCtrl = TextEditingController();
  final _newCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _currentCtrl.dispose();
    _newCtrl.dispose();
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

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      await AuthRepository.changePassword(
        current: _currentCtrl.text,
        newPassword: _newCtrl.text,
        confirmation: _confirmCtrl.text,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Password berhasil diubah.')),
      );
      Navigator.pop(context);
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
      appBar: AppBar(title: const Text('Ganti Password')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            PasswordField(
              controller: _currentCtrl,
              label: 'Password Lama',
              validator: (v) => (v == null || v.isEmpty) ? 'Wajib diisi.' : null,
            ),
            const SizedBox(height: 16),
            PasswordField(
              controller: _newCtrl,
              label: 'Password Baru',
              hint: 'Min. 8 karakter',
              validator: (v) => (v == null || v.isEmpty) ? 'Wajib diisi.' : null,
            ),
            const SizedBox(height: 16),
            PasswordField(
              controller: _confirmCtrl,
              label: 'Konfirmasi Password Baru',
              textInputAction: TextInputAction.done,
              validator: (v) => (v == null || v.isEmpty) ? 'Wajib diisi.' : null,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _loading ? null : _submit,
              child: _loading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                  : const Text('Simpan Password'),
            ),
          ],
        ),
      ),
    );
  }
}