import 'package:flutter/material.dart';
import '../../config/theme/app_colors.dart';
import '../../models/booking.dart';
import '../../repositories/tenant_repository.dart';
import '../../services/api_client.dart';
import '../../utils/format.dart';
import '../../widgets/status_badge.dart';
import '../rooms/room_list_screen.dart';
import 'booking_detail_screen.dart';

class BookingListScreen extends StatefulWidget {
  const BookingListScreen({super.key});

  @override
  State<BookingListScreen> createState() => _BookingListScreenState();
}

class _BookingListScreenState extends State<BookingListScreen> {
  late Future<List<Map<String, dynamic>>> _future;

  @override
  void initState() {
    super.initState();
    _future = TenantRepository.bookings();
  }

  Future<void> _reload() async {
    setState(() { _future = TenantRepository.bookings(); });
    await _future;
  }

  void _openRooms(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => RoomListScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Booking Saya'),
        actions: [
          IconButton(
            tooltip: 'Cari kamar',
            icon: Icon(Icons.search),
            onPressed: () => _openRooms(context),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _reload,
        child: FutureBuilder<List<Map<String, dynamic>>>(
          future: _future,
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return Center(child: CircularProgressIndicator());
            }
            if (snap.hasError) {
              return ListView(
                padding: EdgeInsets.all(32),
                children: [
                  Text(
                    snap.error is ApiException
                        ? snap.error.toString()
                        : 'Terjadi kesalahan.',
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: 16),
                  Center(
                    child: ElevatedButton(
                      onPressed: _reload,
                      child: Text('Coba lagi'),
                    ),
                  ),
                ],
              );
            }

            final items = snap.data!;
            if (items.isEmpty) {
              return ListView(
                padding: EdgeInsets.all(32),
                children: [
                  Icon(Icons.event_busy,
                      size: 56, color: AppColors.textMuted),
                  SizedBox(height: 12),
                  Text('Belum ada booking',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 16)),
                  SizedBox(height: 16),
                  Center(
                    child: ElevatedButton(
                      onPressed: () => _openRooms(context),
                      child: Text('Cari Kamar'),
                    ),
                  ),
                ],
              );
            }

            return ListView.separated(
              padding: EdgeInsets.all(20),
              itemCount: items.length,
              separatorBuilder: (_, __) => SizedBox(height: 12),
              itemBuilder: (context, i) => _BookingCard(
                data: items[i],
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => BookingDetailScreen(data: items[i]),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _BookingCard extends StatelessWidget {
  final Map<String, dynamic> data;
  final VoidCallback onTap;
  const _BookingCard({required this.data, required this.onTap});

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
                  child: Text(b.bookingCode,
                      style: TextStyle(
                          fontWeight: FontWeight.w700, color: AppColors.dark)),
                ),
                StatusBadge.booking(b),
              ],
            ),
            SizedBox(height: 8),
            Text('${b.propertyName} · Kamar ${b.roomNumber}',
                style: TextStyle(fontWeight: FontWeight.w600)),
            SizedBox(height: 4),
            Text(
              data['checkOutDate'] == null
                  ? 'Masuk ${formatTanggal(b.checkIn)}'
                  : '${formatTanggal(b.checkIn)} – ${formatTanggal(b.checkOut)}',
              style: TextStyle(fontSize: 12, color: AppColors.textMuted),
            ),
            Divider(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('${b.durationMonths} bulan',
                    style: TextStyle(color: AppColors.textMuted)),
                Text(formatRupiah(b.totalPrice),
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