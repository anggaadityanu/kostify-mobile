import 'package:flutter/material.dart';
import '../../config/theme/app_colors.dart';
import '../../utils/format.dart';
import '../../widgets/info_row.dart';
import '../../widgets/status_badge.dart';
import '../../models/booking.dart';

class OwnerBookingDetailScreen extends StatelessWidget {
  final Map<String, dynamic> data;
  const OwnerBookingDetailScreen({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    final checkIn = DateTime.parse(data['checkInDate'] as String);
    final b = Booking(
      id: data['id'] as int,
      bookingCode: data['bookingCode'] as String,
      propertyName: data['propertyName'] as String,
      roomNumber: data['roomNumber'] as String,
      address: '',
      ownerName: '',
      checkIn: checkIn,
      checkOut: checkIn,
      durationMonths: data['durationMonths'] as int,
      totalPrice: data['totalPrice'] as int,
      status: data['status'] as String,
      tenantName: data['tenantName'] as String? ?? '-',
    );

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
                InfoRow(label: 'Penyewa', value: b.tenantName),
                InfoRow(label: 'Nama Kost', value: b.propertyName),
                InfoRow(label: 'Kamar', value: b.roomNumber),
                InfoRow(label: 'Tanggal Masuk', value: formatTanggal(b.checkIn)),
                InfoRow(label: 'Durasi', value: '${b.durationMonths} bulan'),
                InfoRow(label: 'Total', value: formatRupiah(b.totalPrice)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Mode pantau: pemilik hanya dapat melihat data booking.',
            style: TextStyle(fontSize: 12, color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}