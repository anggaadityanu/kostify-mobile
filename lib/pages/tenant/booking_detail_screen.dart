import 'package:flutter/material.dart';
import '../../config/theme/app_colors.dart';
import '../../models/booking.dart';
import '../../utils/format.dart';
import '../../widgets/info_row.dart';
import '../../widgets/status_badge.dart';
import 'renewal_form_screen.dart';

class BookingDetailScreen extends StatelessWidget {
  final Map<String, dynamic> data;
  const BookingDetailScreen({super.key, required this.data});

  Booking get _model => Booking(
        id: data['id'] as int,
        bookingCode: data['bookingCode'] as String,
        propertyName: data['propertyName'] as String,
        roomNumber: data['roomNumber'] as String,
        address: data['propertyAddress'] as String? ?? '-',
        ownerName: data['ownerName'] as String? ?? '-',
        checkIn: DateTime.parse(data['checkInDate'] as String),
        checkOut: data['checkOutDate'] == null
            ? DateTime.parse(data['checkInDate'] as String)
            : DateTime.parse(data['checkOutDate'] as String),
        durationMonths: data['durationMonths'] as int,
        totalPrice: data['totalPrice'] as int,
        status: data['status'] as String,
      );

  @override
  Widget build(BuildContext context) {
    final b = _model;
    final pricePerMonth = data['pricePerMonth'] as int? ?? 0;

    return Scaffold(
      appBar: AppBar(title: const Text('Detail Booking')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.light,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Kode Booking',
                          style: TextStyle(
                              fontSize: 12, color: AppColors.textMuted)),
                      const SizedBox(height: 2),
                      Text(b.bookingCode,
                          style: Theme.of(context).textTheme.titleLarge),
                    ],
                  ),
                ),
                StatusBadge.booking(b),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface(context),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                InfoRow(label: 'Nama Kost', value: b.propertyName),
                InfoRow(label: 'Kamar', value: b.roomNumber),
                InfoRow(label: 'Alamat', value: b.address),
                InfoRow(label: 'Pemilik Kost', value: b.ownerName),
                InfoRow(label: 'Tanggal Masuk', value: formatTanggal(b.checkIn)),
                InfoRow(
                    label: 'Tanggal Keluar',
                    value: data['checkOutDate'] == null
                        ? '-'
                        : formatTanggal(b.checkOut)),
                InfoRow(label: 'Durasi', value: '${b.durationMonths} bulan'),
                InfoRow(label: 'Harga/bulan', value: formatRupiah(pricePerMonth)),
                InfoRow(label: 'Total', value: formatRupiah(b.totalPrice)),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (b.status == 'pending')
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF3C7),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFFCD34D)),
              ),
              child: const Text(
                'Menunggu verifikasi admin. Tagihan akan muncul di menu Tagihan setelah booking disetujui.',
                style: TextStyle(color: Color(0xFF92400E)),
              ),
            ),
          if (b.status == 'active')
            ElevatedButton.icon(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  // RenewalFormScreen masih memakai model Booking lama (lihat catatan)
                  builder: (_) => RenewalFormScreen(booking: data),
                ),
              ),
              icon: const Icon(Icons.update),
              label: const Text('Perpanjang Sewa'),
            ),
        ],
      ),
    );
  }
}