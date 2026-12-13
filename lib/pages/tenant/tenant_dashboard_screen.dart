import 'package:flutter/material.dart';
import '../../config/theme/app_colors.dart';
import '../../repositories/tenant_repository.dart';
import '../../services/api_client.dart';
import '../../utils/format.dart';
import '../../widgets/info_row.dart';
import '../../widgets/section_card.dart';
import '../../widgets/stat_card.dart';
import '../../widgets/status_badge.dart';
import '../../models/payment.dart';
import 'booking_detail_screen.dart';
import 'booking_list_screen.dart';
import 'complete_profile_screen.dart';
import 'tenant_shell.dart';

class TenantDashboardScreen extends StatefulWidget {
  final void Function(int index) onGoToTab;
  const TenantDashboardScreen({super.key, required this.onGoToTab});

  @override
  State<TenantDashboardScreen> createState() => _TenantDashboardScreenState();
}

class _TenantDashboardScreenState extends State<TenantDashboardScreen> {
  late Future<Map<String, dynamic>> _future;

  @override
  void initState() {
    super.initState();
    _future = TenantRepository.dashboard();
  }

  Future<void> _reload() async {
    setState(() { _future = TenantRepository.dashboard(); });
    await _future;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Dashboard')),
      body: RefreshIndicator(
        onRefresh: _reload,
        child: FutureBuilder<Map<String, dynamic>>(
          future: _future,
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snap.hasError) {
              return _ErrorView(
                message: snap.error is ApiException
                    ? snap.error.toString()
                    : 'Terjadi kesalahan.',
                onRetry: _reload,
              );
            }
            return _content(context, snap.data!);
          },
        ),
      ),
    );
  }

  Widget _content(BuildContext context, Map<String, dynamic> d) {
    final complete = d['profileComplete'] as bool;
    final active = d['activeBooking'] as Map<String, dynamic>?;
    final current = d['currentPayment'] as Map<String, dynamic>?;
    final lastPaid = d['lastPaidPayment'] as Map<String, dynamic>?;
    final latest = (d['latestPayments'] as List).cast<Map<String, dynamic>>();
    final complaints = (d['openComplaints'] as List).cast<Map<String, dynamic>>();

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        if (!complete) ...[
          _ProfileBanner(
            onTap: () async {
              await Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const CompleteProfileScreen()));
              _reload();
            },
          ),
          const SizedBox(height: 16),
        ],
        GridView(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            mainAxisExtent: 160,
          ),
          children: [
            StatCard(
              icon: Icons.receipt_long_outlined,
              label: 'Tagihan Bulan Ini',
              value: current == null ? 'Rp 0' : formatRupiah(current['totalAmount'] as int),
              caption: current == null
                  ? null
                  : 'Jatuh tempo ${formatTanggal(DateTime.parse(current['dueDate'] as String))}',
            ),
            StatCard(
              icon: Icons.verified_outlined,
              label: 'Status Pembayaran',
              value: (d['hasOverdue'] as bool) ? 'Terlambat' : 'Lancar',
              caption: lastPaid == null
                  ? 'Belum ada pembayaran'
                  : 'Terakhir dibayar ${formatTanggal(DateTime.parse(lastPaid['paidDate'] as String))}',
            ),
            StatCard(
              icon: Icons.meeting_room_outlined,
              label: 'Kamar',
              value: active?['roomNumber'] as String? ?? '-',
              caption: active?['propertyName'] as String? ?? 'Belum ada kamar aktif',
            ),
            StatCard(
              icon: Icons.support_agent_outlined,
              label: 'Keluhan Aktif',
              value: '${d['openComplaintCount']}',
              caption: (d['openComplaintCount'] as int) > 0
                  ? 'Dalam proses penanganan'
                  : 'Tidak ada keluhan aktif',
            ),
          ],
        ),
        const SizedBox(height: 16),
        SectionCard(
          title: 'Pembayaran Terbaru',
          onSeeAll: () => widget.onGoToTab(2),
          child: latest.isEmpty
              ? const Text('Belum ada pembayaran.',
                  style: TextStyle(color: Colors.grey))
              : Column(
                  children: [
                    for (int i = 0; i < latest.length; i++) ...[
                      if (i > 0) const Divider(height: 1),
                      _PaymentRow(p: latest[i]),
                    ],
                  ],
                ),
        ),
        const SizedBox(height: 16),
        SectionCard(
          title: 'Informasi Kost',
          child: active == null
              ? const Text('Belum ada kost aktif.',
                  style: TextStyle(color: Colors.grey))
              : Column(
                  children: [
                    InfoRow(label: 'Nama Kost', value: active['propertyName'] as String),
                    InfoRow(label: 'Alamat', value: active['propertyAddress'] as String),
                    InfoRow(label: 'Pemilik Kost', value: active['ownerName'] as String? ?? '-'),
                    InfoRow(label: 'No. Telepon', value: d['contactPhone'] as String? ?? '-'),
                  ],
                ),
        ),
        const SizedBox(height: 16),
        SectionCard(
          title: 'Keluhan Terbaru',
          onSeeAll: () => widget.onGoToTab(3),
          child: complaints.isEmpty
              ? const Text('Belum ada keluhan.',
                  style: TextStyle(color: Colors.grey))
              : Text('${complaints.first['title']} (${complaints.first['ticketNumber']})'),
        ),
      ],
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  final Future<void> Function() onRetry;
  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(32),
      children: [
        const Icon(Icons.cloud_off, size: 56, color: Colors.grey),
        const SizedBox(height: 12),
        Text(message, textAlign: TextAlign.center),
        const SizedBox(height: 16),
        Center(
          child: ElevatedButton(
            onPressed: onRetry,
            child: const Text('Coba lagi'),
          ),
        ),
      ],
    );
  }
}

class _ProfileBanner extends StatelessWidget {
  final VoidCallback onTap;
  const _ProfileBanner({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF3C7),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFCD34D)),
      ),
      child: Row(
        children: [
          const Icon(Icons.warning_amber_rounded, color: Color(0xFFD97706), size: 28),
          const SizedBox(width: 12),
          const Expanded(
            child: Text('Profil belum lengkap! Lengkapi data diri untuk bisa booking.',
                style: TextStyle(color: Color(0xFF92400E))),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(minimumSize: const Size(0, 36)),
            onPressed: onTap,
            child: const Text('Lengkapi'),
          ),
        ],
      ),
    );
  }
}

class _PaymentRow extends StatelessWidget {
  final Map<String, dynamic> p;
  const _PaymentRow({required this.p});

  @override
  Widget build(BuildContext context) {
    final status = p['status'] as String;
    final payment = Payment(
      id: 0,
      invoiceNumber: p['invoiceNumber'] as String,
      propertyName: '',
      roomNumber: '',
      dueDate: DateTime.parse(p['dueDate'] as String),
      paidDate: p['paidDate'] == null ? null : DateTime.parse(p['paidDate'] as String),
      totalAmount: p['totalAmount'] as int,
      status: status,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: Text(payment.invoiceNumber,
                style: const TextStyle(fontWeight: FontWeight.w600)),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(formatRupiah(payment.totalAmount),
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              StatusBadge.payment(payment),
            ],
          ),
        ],
      ),
    );
  }
}