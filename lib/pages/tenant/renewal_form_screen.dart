import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../config/theme/app_colors.dart';
import '../../repositories/tenant_repository.dart';
import '../../services/api_client.dart';
import '../../utils/format.dart';
import 'tenant_shell.dart';

class RenewalFormScreen extends StatefulWidget {
  final Map<String, dynamic> booking;
  const RenewalFormScreen({super.key, required this.booking});

  @override
  State<RenewalFormScreen> createState() => _RenewalFormScreenState();
}

class _RenewalFormScreenState extends State<RenewalFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _monthsCtrl = TextEditingController(text: '1');
  bool _sending = false;

  @override
  void dispose() {
    _monthsCtrl.dispose();
    super.dispose();
  }

  int get _pricePerMonth => widget.booking['pricePerMonth'] as int? ?? 0;
  int get _extra => int.tryParse(_monthsCtrl.text) ?? 0;
  int get _total => _pricePerMonth * _extra;

  String? _validateMonths(String? v) {
    if (v == null || v.trim().isEmpty) return 'Durasi perpanjangan wajib diisi.';
    final n = int.tryParse(v.trim());
    if (n == null || n < 1) return 'Minimal perpanjangan 1 bulan.';
    if (n > 24) return 'Maksimal perpanjangan 24 bulan sekaligus.';
    return null;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _sending = true);
    try {
      final res = await TenantRepository.renewBooking(
        bookingId: widget.booking['id'] as int,
        extraMonths: _extra,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res['message'] as String? ?? 'Sewa diperpanjang.')),
      );
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => TenantShell(initialIndex: 2)),
        (route) => false,
      );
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
    final b = widget.booking;
    final checkOut = b['checkOutDate'] == null
        ? '-'
        : formatTanggal(DateTime.parse(b['checkOutDate'] as String));

    return Scaffold(
      appBar: AppBar(title: Text('Perpanjang Sewa')),
      body: ListView(
        padding: EdgeInsets.all(20),
        children: [
          Text('${b['propertyName']} • Kamar ${b['roomNumber']}',
              style: TextStyle(color: AppColors.textMuted)),
          SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.light,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Sisa Sewa Saat Ini',
                    style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
                SizedBox(height: 4),
                Text(
                  '${b['durationMonths']} bulan (s/d $checkOut)',
                  style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.dark),
                ),
              ],
            ),
          ),
          SizedBox(height: 16),
          Form(
            key: _formKey,
            child: Container(
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surface(context),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                children: [
                  TextFormField(
                    controller: _monthsCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(2),
                    ],
                    validator: _validateMonths,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      labelText: 'Tambah Durasi (bulan)',
                      helperText: 'Minimal 1, maksimal 24 bulan',
                    ),
                  ),
                  SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Total Tambahan Biaya',
                          style: TextStyle(color: AppColors.textMuted)),
                      Text(formatRupiah(_total),
                          style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primary)),
                    ],
                  ),
                  SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: _sending ? null : _submit,
                    child: _sending
                        ? SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white),
                          )
                        : Text('Perpanjang Sekarang'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}