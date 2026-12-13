import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../config/theme/app_colors.dart';
import '../../utils/validators.dart';
import '../../widgets/document_picker_field.dart';
import '../../repositories/profile_repository.dart';
import '../../services/api_client.dart';
import '../../state/sesi.dart';
import '../../repositories/tenant_repository.dart';

class CompleteProfileScreen extends StatefulWidget {
  const CompleteProfileScreen({super.key});

  @override
  State<CompleteProfileScreen> createState() => _CompleteProfileScreenState();
}

class _CompleteProfileScreenState extends State<CompleteProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nikCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _jobCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _ecNameCtrl = TextEditingController();
  final _ecPhoneCtrl = TextEditingController();
  final _ecRelationCtrl = TextEditingController();
  String? _gender;
  String? _ktpPath;
  String? _kkPath;
  bool _sending = false;
  String? _ktpUrl;
  String? _kkUrl;

  @override
  void initState() {
    super.initState();
    _loadExisting();
  }

  Future<void> _loadExisting() async {
    try {
      final p = await TenantRepository.myProfile();
      if (p == null || !mounted) return;
      setState(() {
        _nikCtrl.text = p['nik'] as String? ?? '';
        _phoneCtrl.text = p['phone'] as String? ?? '';
        _jobCtrl.text = p['occupation'] as String? ?? '';
        _addressCtrl.text = p['addressOrigin'] as String? ?? '';
        _ecNameCtrl.text = p['emergencyContactName'] as String? ?? '';
        _ecPhoneCtrl.text = p['emergencyContactPhone'] as String? ?? '';
        _ecRelationCtrl.text = p['emergencyContactRelation'] as String? ?? '';
        _gender = p['gender'] as String?;
        _ktpUrl = p['ktpUrl'] as String?;
        _kkUrl = p['kkUrl'] as String?;
      });
    } catch (_) {
      // Jika gagal dimuat, form tetap kosong dan bisa diisi ulang
    }
  }

  @override
  void dispose() {
    _nikCtrl.dispose();
    _phoneCtrl.dispose();
    _jobCtrl.dispose();
    _addressCtrl.dispose();
    _ecNameCtrl.dispose();
    _ecPhoneCtrl.dispose();
    _ecRelationCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Periksa kembali data yang belum benar.')),
      );
      return;
    }
    setState(() => _sending = true);
    try {
      await ProfileRepository.save(
        fields: {
          'nik': _nikCtrl.text.trim(),
          'phone': _phoneCtrl.text.trim(),
          'gender': _gender ?? '',
          'occupation': _jobCtrl.text.trim(),
          'address_origin': _addressCtrl.text.trim(),
          'emergency_contact_name': _ecNameCtrl.text.trim(),
          'emergency_contact_phone': _ecPhoneCtrl.text.trim(),
          'emergency_contact_relation': _ecRelationCtrl.text.trim(),
        },
        ktpPath: _ktpPath,
        kkPath: _kkPath,
      );
      if (!mounted) return;
      Sesi.profilLengkap.value = true;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profil berhasil disimpan.')),
      );
      Navigator.pop(context);
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Lengkapi Profil')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              'Lengkapi data diri agar kamu bisa melakukan booking kamar.',
              style: TextStyle(color: AppColors.textMuted),
            ),
            const SizedBox(height: 16),

            _FormCard(
              title: 'Data Pribadi',
              children: [
                TextFormField(
                  controller: _nikCtrl,
                  keyboardType: TextInputType.number,
                  maxLength: 16,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  validator: Validators.nik,
                  decoration: const InputDecoration(
                    labelText: 'NIK (16 digit) *',
                    hintText: '3271234567890001',
                  ),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _phoneCtrl,
                  keyboardType: TextInputType.phone,
                  validator: (v) => Validators.phone(v),
                  decoration: const InputDecoration(
                    labelText: 'No. HP *',
                    hintText: '08123456789',
                  ),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: _gender,
                  decoration: const InputDecoration(labelText: 'Jenis Kelamin *'),
                  items: const [
                    DropdownMenuItem(value: 'male', child: Text('Laki-laki')),
                    DropdownMenuItem(value: 'female', child: Text('Perempuan')),
                  ],
                  validator: (v) =>
                      v == null ? 'Jenis kelamin wajib dipilih.' : null,
                  onChanged: (v) => setState(() => _gender = v),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _jobCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Pekerjaan',
                    hintText: 'Mahasiswa, Karyawan, dll',
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _addressCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Alamat Asal',
                    hintText: 'Alamat sesuai KTP',
                  ),
                ),
                const SizedBox(height: 20),
                DocumentPickerField(
                  label: 'Upload Foto KTP',
                  initialUrl: _ktpUrl,
                  onChanged: (p) => _ktpPath = p,
                ),
                const SizedBox(height: 20),
                DocumentPickerField(
                  label: 'Upload Foto KK (Kartu Keluarga)',
                  initialUrl: _kkUrl,
                  onChanged: (p) => _kkPath = p,
                ),
              ],
            ),
            const SizedBox(height: 16),

            _FormCard(
              title: 'Kontak Darurat',
              children: [
                TextFormField(
                  controller: _ecNameCtrl,
                  validator: (v) => Validators.requiredField(v, 'Nama'),
                  decoration: const InputDecoration(
                    labelText: 'Nama *',
                    hintText: 'Nama orang tua/kerabat',
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _ecPhoneCtrl,
                  keyboardType: TextInputType.phone,
                  validator: (v) => Validators.phone(v),
                  decoration: const InputDecoration(
                    labelText: 'No. HP *',
                    hintText: '08123456789',
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _ecRelationCtrl,
                  validator: (v) => Validators.requiredField(v, 'Hubungan'),
                  decoration: const InputDecoration(
                    labelText: 'Hubungan *',
                    hintText: 'Orang Tua, Kakak, dll',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
             ElevatedButton(
               onPressed: _sending ? null : _submit,
               child: _sending
                   ? const SizedBox(
                       height: 20,
                       width: 20,
                       child: CircularProgressIndicator(
                           strokeWidth: 2, color: Colors.white),
                     )
                   : const Text('Simpan Profil'),
             ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}

class _FormCard extends StatelessWidget {
  final String title;
  final List<Widget> children;
  const _FormCard({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.dark)),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }
}