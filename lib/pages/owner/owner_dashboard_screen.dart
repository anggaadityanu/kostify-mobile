import 'package:flutter/material.dart';
import '../../config/theme/app_colors.dart';
import '../../repositories/owner_repository.dart';
import '../../services/api_client.dart';
import '../../state/sesi.dart';
import '../../utils/format.dart';
import '../../widgets/section_card.dart';
import '../../widgets/stat_card.dart';
import '../../widgets/status_badge.dart';
import '../../models/payment.dart';
import '../auth/login_screen.dart';
import '../../services/token_storage.dart';
import '../../repositories/auth_repository.dart';
import '../tenant/notification_list_screen.dart';
import '../account/change_password_screen.dart';

class OwnerDashboardScreen extends StatefulWidget {
  final void Function(int index) onGoToTab;
  const OwnerDashboardScreen({super.key, required this.onGoToTab});

  @override
  State<OwnerDashboardScreen> createState() => _OwnerDashboardScreenState();
}

class _OwnerDashboardScreenState extends State<OwnerDashboardScreen> {
  late Future<Map<String, dynamic>> _future;

  @override
  void initState() {
    super.initState();
    _future = OwnerRepository.dashboard();
  }

  Future<void> _reload() async {
    setState(() { _future = OwnerRepository.dashboard(); });
    await _future;
  }

  void _confirmLogout(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Keluar dari akun?'),
        content: Text('Kamu harus masuk lagi untuk mengakses akunmu.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Batal'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await AuthRepository.logout();
              if (!context.mounted) return;
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => LoginScreen()),
                (route) => false,
              );
            },
            child: Text('Keluar', style: TextStyle(color: AppColors.danger)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Dashboard'),
      ),
      body: RefreshIndicator(
        onRefresh: _reload,
        child: FutureBuilder<Map<String, dynamic>>(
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
            return _content(context, snap.data!);
          },
        ),
      ),
    );
  }

  Widget _content(BuildContext context, Map<String, dynamic> d) {
    final revenue = (d['revenueByMonth'] as List).cast<Map<String, dynamic>>();
    final overdue = (d['overduePayments'] as List).cast<Map<String, dynamic>>();
    final totalRooms = d['totalRooms'] as int;

    return ListView(
      padding: EdgeInsets.all(20),
      children: [
        Container(
          width: double.infinity,
          padding: EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.light,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Text(
            'Pantau kinerja properti Anda. Data hanya dapat dilihat, tidak dapat diubah.',
            style: TextStyle(color: AppColors.textMuted),
          ),
        ),
        SizedBox(height: 16),
        GridView(
          shrinkWrap: true,
          physics: NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            mainAxisExtent: 128,
          ),
          children: [
            StatCard(
              icon: Icons.apartment,
              label: 'Total Properti',
              value: '${d['totalProperties']}',
              caption: 'Properti terdaftar',
            ),
            StatCard(
              icon: Icons.meeting_room_outlined,
              label: 'Total Kamar',
              value: '$totalRooms',
              caption: '${d['availableRooms']} tersedia · ${d['occupiedRooms']} terisi',
            ),
            StatCard(
              icon: Icons.bar_chart,
              label: 'Occupancy Rate',
              value: '${d['occupancyRate']}%',
              caption: 'Tingkat hunian',
            ),
            StatCard(
              icon: Icons.groups_outlined,
              label: 'Total Tenant',
              value: '${d['totalTenants']}',
              caption: 'Tenant aktif',
            ),
            StatCard(
              icon: Icons.hourglass_top,
              label: 'Pending Booking',
              value: '${d['pendingBookings']}',
              caption: 'Menunggu approval',
            ),
            StatCard(
              icon: Icons.payments_outlined,
              label: 'Pendapatan Bulan Ini',
              value: formatRupiah(d['monthlyRevenue'] as int),
              caption: 'Bulan berjalan',
            ),
            StatCard(
              icon: Icons.error_outline,
              label: 'Payment Overdue',
              value: '${d['overdueCount']}',
              caption: 'Perlu ditindaklanjuti',
            ),
          ],
        ),
        SizedBox(height: 16),
        SectionCard(
          title: 'Alur Keuangan',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _RevenueChart(months: revenue),
              SizedBox(height: 8),
              Text(
                'Angka di atas batang = pendapatan (juta Rp). Angka di bawah bulan = jumlah booking.',
                style: TextStyle(fontSize: 11, color: AppColors.textMuted),
              ),
            ],
          ),
        ),
        SizedBox(height: 16),
        SectionCard(
          title: 'Status Kamar',
          child: _RoomStatusBar(
            available: d['availableRooms'] as int,
            occupied: d['occupiedRooms'] as int,
            booked: d['bookedRooms'] as int,
            maintenance: d['maintenanceRooms'] as int,
          ),
        ),
        SizedBox(height: 16),
        SectionCard(
          title: 'Pembayaran Overdue',
          onSeeAll: () => widget.onGoToTab(3),
          child: overdue.isEmpty
              ? Text('Tidak ada pembayaran overdue.',
                  style: TextStyle(color: AppColors.textMuted))
              : Column(
                  children: [
                    for (final m in overdue)
                      Padding(
                        padding: EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(m['tenantName'] as String,
                                      style: TextStyle(fontWeight: FontWeight.w600)),
                                  Text(
                                    '${m['invoiceNumber']} · ${m['propertyName']} - ${m['roomNumber']}',
                                    style: TextStyle(
                                        fontSize: 12, color: AppColors.textMuted),
                                  ),
                                ],
                              ),
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(formatRupiah(m['totalAmount'] as int),
                                    style: TextStyle(fontWeight: FontWeight.w700)),
                                SizedBox(height: 4),
                                StatusBadge.payment(Payment(
                                  id: 0,
                                  invoiceNumber: m['invoiceNumber'] as String,
                                  propertyName: '',
                                  roomNumber: '',
                                  dueDate: DateTime.parse(m['dueDate'] as String),
                                  totalAmount: m['totalAmount'] as int,
                                  status: m['status'] as String,
                                )),
                              ],
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}

class _RevenueChart extends StatelessWidget {
  final List<Map<String, dynamic>> months;
  const _RevenueChart({required this.months});

  @override
  Widget build(BuildContext context) {
    final maxV = months.fold<int>(
        0, (m, s) => (s['revenue'] as int) > m ? s['revenue'] as int : m);

    return SizedBox(
      height: 190,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final s in months)
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    ((s['revenue'] as int) / 1000000)
                        .toStringAsFixed(1)
                        .replaceAll('.', ','),
                    style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: AppColors.dark),
                  ),
                  SizedBox(height: 4),
                  Container(
                    height: maxV == 0
                        ? 4
                        : (110 * (s['revenue'] as int) / maxV).clamp(4, 110).toDouble(),
                    margin: EdgeInsets.symmetric(horizontal: 6),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius:
                          BorderRadius.vertical(top: Radius.circular(6)),
                    ),
                  ),
                  SizedBox(height: 6),
                  Text(s['label'] as String,
                      style: TextStyle(fontSize: 11, color: AppColors.dark)),
                  Text('${s['bookings']}',
                      style: TextStyle(
                          fontSize: 10, color: AppColors.textMuted)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _RoomStatusBar extends StatelessWidget {
  final int available;
  final int occupied;
  final int booked;
  final int maintenance;

  const _RoomStatusBar({
    required this.available,
    required this.occupied,
    required this.booked,
    required this.maintenance,
  });

  @override
  Widget build(BuildContext context) {
    final items = [
      ('Tersedia', available, AppColors.success),
      ('Terisi', occupied, AppColors.dark),
      ('Dibooking', booked, AppColors.warning),
      ('Perbaikan', maintenance, AppColors.textMuted),
    ];
    final visible = items.where((e) => e.$2 > 0).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Row(
            children: [
              for (final e in visible)
                Expanded(
                  flex: e.$2,
                  child: Container(height: 16, color: e.$3),
                ),
            ],
          ),
        ),
        SizedBox(height: 12),
        Wrap(
          spacing: 16,
          runSpacing: 8,
          children: [
            for (final e in items)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(color: e.$3, shape: BoxShape.circle),
                  ),
                  SizedBox(width: 6),
                  Text('${e.$1} (${e.$2})', style: TextStyle(fontSize: 12)),
                ],
              ),
          ],
        ),
      ],
    );
  }
}