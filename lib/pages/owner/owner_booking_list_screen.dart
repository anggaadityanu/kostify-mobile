import 'package:flutter/material.dart';
import '../../config/theme/app_colors.dart';
import '../../models/booking.dart';
import '../../repositories/owner_repository.dart';
import '../../services/api_client.dart';
import '../../utils/format.dart';
import '../../widgets/filter_chips.dart';
import '../../widgets/status_badge.dart';
import 'owner_booking_detail_screen.dart';

class OwnerBookingListScreen extends StatefulWidget {
  const OwnerBookingListScreen({super.key});

  @override
  State<OwnerBookingListScreen> createState() => _OwnerBookingListScreenState();
}

class _OwnerBookingListScreenState extends State<OwnerBookingListScreen> {
  String? _status;
  late Future<Map<String, dynamic>> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<Map<String, dynamic>> _load() =>
      OwnerRepository.bookings(status: _status == null ? null : [_status!]);

  void _apply(String? status) {
    setState(() {
      _status = status;
      _future = _load();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Booking')),
      body: Column(
        children: [
          SizedBox(height: 8),
          FilterChips(
            options: [
              ('Semua', null),
              ('Menunggu', 'pending'),
              ('Aktif', 'active'),
              ('Selesai', 'completed'),
              ('Dibatalkan', 'cancelled'),
            ],
            selected: _status,
            onChanged: _apply,
          ),
          Expanded(
            child: FutureBuilder<Map<String, dynamic>>(
              future: _future,
              builder: (context, snap) {
                if (snap.connectionState != ConnectionState.done) {
                  return Center(child: CircularProgressIndicator());
                }
                if (snap.hasError) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(snap.error is ApiException
                            ? snap.error.toString()
                            : 'Terjadi kesalahan.'),
                        SizedBox(height: 12),
                        ElevatedButton(
                          onPressed: () => _apply(_status),
                          child: Text('Coba lagi'),
                        ),
                      ],
                    ),
                  );
                }
                final items = (snap.data!['items'] as List).cast<Map<String, dynamic>>();
                final total = snap.data!['total'] as int;
                return Column(
                  children: [
                    Padding(
                      padding: EdgeInsets.fromLTRB(20, 4, 20, 8),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text('$total booking',
                            style: TextStyle(color: AppColors.textMuted)),
                      ),
                    ),
                    Expanded(
                      child: items.isEmpty
                          ? Center(
                              child: Text('Tidak ada booking untuk filter ini.',
                                  style: TextStyle(color: AppColors.textMuted)),
                            )
                          : ListView.separated(
                              padding: EdgeInsets.fromLTRB(20, 0, 20, 20),
                              itemCount: items.length,
                              separatorBuilder: (_, __) => SizedBox(height: 12),
                              itemBuilder: (_, i) => _OwnerBookingCard(
                                data: items[i],
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        OwnerBookingDetailScreen(data: items[i]),
                                  ),
                                ),
                              ),
                            ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _OwnerBookingCard extends StatelessWidget {
  final Map<String, dynamic> data;
  final VoidCallback onTap;
  const _OwnerBookingCard({required this.data, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final checkIn = DateTime.parse(data['checkInDate'] as String);
    final model = Booking(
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

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface(context),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(model.bookingCode,
                      style: TextStyle(
                          fontWeight: FontWeight.w700, color: AppColors.dark)),
                ),
                StatusBadge.booking(model),
              ],
            ),
            SizedBox(height: 8),
            Row(
              children: [
                Icon(Icons.person_outline,
                    size: 16, color: AppColors.textMuted),
                SizedBox(width: 4),
                Text(model.tenantName,
                    style: TextStyle(fontWeight: FontWeight.w600)),
              ],
            ),
            SizedBox(height: 4),
            Text('${model.propertyName} - Kamar ${model.roomNumber}',
                style: TextStyle(fontSize: 13)),
            SizedBox(height: 4),
            Text('Masuk ${formatTanggal(checkIn)}',
                style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
            Divider(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('${model.durationMonths} bulan',
                    style: TextStyle(color: AppColors.textMuted)),
                Text(formatRupiah(model.totalPrice),
                    style: TextStyle(
                        fontWeight: FontWeight.w800, color: AppColors.primary)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}