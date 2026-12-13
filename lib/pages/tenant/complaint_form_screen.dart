import 'package:flutter/material.dart';
import '../../config/theme/app_colors.dart';
import '../../repositories/tenant_repository.dart';
import '../../services/api_client.dart';
import '../../utils/validators.dart';

class ComplaintFormScreen extends StatefulWidget {
  const ComplaintFormScreen({super.key});

  @override
  State<ComplaintFormScreen> createState() => _ComplaintFormScreenState();
}

class _ComplaintFormScreenState extends State<ComplaintFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  late Future<List<Map<String, dynamic>>> _bookingsFuture;
  int? _roomId;
  String? _category;
  String _priority = 'medium';
  bool _sending = false;

  static const _categories = {
    'electrical': 'Listrik',
    'plumbing': 'Air/Pipa',
    'furniture': 'Furnitur',
    'cleanliness': 'Kebersihan',
    'security': 'Keamanan',
    'other': 'Lainnya',
  };

  static const _priorities = {
    'low': 'Rendah',
    'medium': 'Sedang',
    'high': 'Tinggi',
  };

  @override
  void initState() {
    super.initState();
    _bookingsFuture = TenantRepository.bookings();
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _sending = true);
    try {
      final res = await TenantRepository.createComplaint(
        roomId: _roomId!,
        category: _category!,
        priority: _priority,
        title: _titleCtrl.text.trim(),
        description: _descCtrl.text.trim(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res['message'] as String? ?? 'Komplain berhasil dikirim!')),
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
      appBar: AppBar(title: const Text('Form Komplain Baru')),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _bookingsFuture,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return Center(child: Text(snap.error.toString()));
          }
          // Hanya booking aktif yang bisa dikomplain (aturan server juga)
          final active = (snap.data ?? [])
              .where((b) => b['status'] == 'active')
              .toList();

          if (active.isEmpty) {
            return Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Kamu belum punya booking aktif. Komplain hanya bisa dibuat untuk kamar yang sedang kamu sewa.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.textMuted),
                ),
              ),
            );
          }

          return Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                DropdownButtonFormField<int>(
                  value: _roomId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Kamar *'),
                  hint: const Text('Pilih kamar...'),
                  items: active
                      .map((b) => DropdownMenuItem<int>(
                            value: b['roomId'] as int,
                            child: Text(
                                '${b['propertyName']} - Kamar ${b['roomNumber']}'),
                          ))
                      .toList(),
                  validator: (v) => v == null ? 'Kamar wajib dipilih.' : null,
                  onChanged: (v) => setState(() => _roomId = v),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: _category,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Kategori *'),
                  hint: const Text('Pilih kategori...'),
                  items: _categories.entries
                      .map((e) => DropdownMenuItem(value: e.key, child: Text(e.value)))
                      .toList(),
                  validator: (v) => v == null ? 'Kategori wajib dipilih.' : null,
                  onChanged: (v) => setState(() => _category = v),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _titleCtrl,
                  validator: (v) {
                    final err = Validators.requiredField(v, 'Judul');
                    if (err != null) return err;
                    if (v!.trim().length < 5) return 'Judul minimal 5 karakter.';
                    return null;
                  },
                  decoration: const InputDecoration(
                    labelText: 'Judul *',
                    hintText: 'Contoh: AC tidak dingin',
                  ),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: _priority,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Prioritas'),
                  items: _priorities.entries
                      .map((e) => DropdownMenuItem(value: e.key, child: Text(e.value)))
                      .toList(),
                  onChanged: (v) => setState(() => _priority = v ?? 'medium'),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _descCtrl,
                  maxLines: 4,
                  validator: (v) {
                    final err = Validators.requiredField(v, 'Deskripsi');
                    if (err != null) return err;
                    if (v!.trim().length < 10) return 'Deskripsi minimal 10 karakter.';
                    return null;
                  },
                  decoration: const InputDecoration(
                    labelText: 'Deskripsi *',
                    hintText: 'Jelaskan masalah secara detail...',
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                          foregroundColor: AppColors.dark,
                        ),
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Batal'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _sending ? null : _submit,
                        child: _sending
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2, color: Colors.white),
                              )
                            : const Text('Kirim Komplain'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}