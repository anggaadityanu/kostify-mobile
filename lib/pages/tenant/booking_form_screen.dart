import 'package:flutter/material.dart';
import '../../config/theme/app_colors.dart';
import '../../utils/format.dart';
import 'tenant_shell.dart';
import '../../repositories/tenant_repository.dart';
import '../../services/api_client.dart';

class BookingFormScreen extends StatefulWidget {
  final int roomId;
  final Map<String, dynamic> roomData;
  const BookingFormScreen({super.key, required this.roomId, required this.roomData});

  @override
  State<BookingFormScreen> createState() => _BookingFormScreenState();
}

class _BookingFormScreenState extends State<BookingFormScreen> {
  final _notesCtrl = TextEditingController();
  late DateTime _checkIn;
  int _months = 1;

  // Data kamar dari API
  int get _pricePerMonth => widget.roomData['priceMonthly'] as int;
  String get _propertyName => (widget.roomData['property'] as Map)['name'] as String;
  String get _roomNumber => widget.roomData['roomNumber'] as String;
  String get _city => ((widget.roomData['property'] as Map)['city'] as String?) ?? '-';

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _checkIn = DateTime(now.year, now.month, now.day);
  }

  @override
  void dispose() {
    _notesCtrl.dispose();
    super.dispose();
  }

  int get _total => _pricePerMonth * _months;

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: _checkIn,
      firstDate: today,
      lastDate: today.add(Duration(days: 365)),
    );
    if (picked != null) setState(() => _checkIn = picked);
  }

  void _confirm() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Kirim booking?'),
        content: Text(
          '$_propertyName · Kamar $_roomNumber\n'
          'Masuk ${formatTanggal(_checkIn)}, $_months bulan\n'
          'Total ${formatRupiah(_total)}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Batal'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _submit();
            },
            child: Text('Kirim'),
          ),
        ],
      ),
    );
  }

  bool _sending = false;

  Future<void> _submit() async {
    setState(() => _sending = true);
    try {
      final res = await TenantRepository.createBooking(
        roomId: widget.roomId,
        checkIn: _checkIn,
        durationMonths: _months,
        notes: _notesCtrl.text,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          duration: Duration(seconds: 5),
          content: Text(res['message'] as String? ?? 'Booking berhasil dibuat!'),
        ),
      );
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => TenantShell()),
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
    return Scaffold(
      appBar: AppBar(title: Text('Form Booking')),
      body: ListView(
        padding: EdgeInsets.all(20),
        children: [
          // Kamar yang dipilih
          Container(
            padding: EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surface(context),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: AppColors.light,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.bed_outlined,
                      color: AppColors.primary, size: 28),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$_propertyName · Kamar $_roomNumber',
                        style: TextStyle(
                            fontWeight: FontWeight.w700, color: AppColors.dark),
                      ),
                      SizedBox(height: 2),
                      Text('${formatRupiah(_pricePerMonth)}/bulan',
                          style: TextStyle(
                              color: AppColors.primary, fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 16),

          // Isian
          Container(
            padding: EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface(context),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                InkWell(
                  onTap: _pickDate,
                  borderRadius: BorderRadius.circular(12),
                  child: InputDecorator(
                    decoration: InputDecoration(
                      labelText: 'Tanggal Masuk *',
                      suffixIcon: Icon(Icons.calendar_today_outlined),
                    ),
                    child: Text(formatTanggal(_checkIn)),
                  ),
                ),
                SizedBox(height: 16),
                DropdownButtonFormField<int>(
                  value: _months,
                  decoration: InputDecoration(labelText: 'Durasi Sewa *'),
                  items: [1, 3, 6, 12]
                      .map((m) => DropdownMenuItem(value: m, child: Text('$m Bulan')))
                      .toList(),
                  onChanged: (v) => setState(() => _months = v ?? 1),
                ),
                SizedBox(height: 16),
                TextField(
                  controller: _notesCtrl,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: 'Catatan (opsional)',
                    hintText: 'Kebutuhan khusus, pertanyaan, dll',
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 16),

          // Ringkasan biaya
          Container(
            padding: EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.light,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _SummaryRow(label: 'Harga/bulan', value: formatRupiah(_pricePerMonth)),
                SizedBox(height: 8),
                _SummaryRow(label: 'Durasi', value: '$_months bulan'),
                Divider(height: 24),
                _SummaryRow(label: 'Total', value: formatRupiah(_total), bold: true),
                SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline, size: 16, color: AppColors.textMuted),
                    SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Pembayaran pertama akan jatuh tempo 2 hari setelah booking disetujui.',
                        style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          SizedBox(height: 20),

          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: Size.fromHeight(48),
                    foregroundColor: AppColors.dark,
                  ),
                  onPressed: () => Navigator.pop(context),
                  child: Text('Batal'),
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: _sending ? null : _confirm,
                  child: _sending
                      ? SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white),
                        )
                      : Text('Kirim Booking'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;
  const _SummaryRow({required this.label, required this.value, this.bold = false});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: TextStyle(
                color: bold ? AppColors.dark : AppColors.textMuted,
                fontWeight: bold ? FontWeight.w700 : FontWeight.w400)),
        Text(value,
            style: TextStyle(
                fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
                fontSize: bold ? 18 : 14,
                color: bold ? AppColors.primary : AppColors.dark)),
      ],
    );
  }
}