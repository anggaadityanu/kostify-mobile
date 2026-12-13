import 'package:flutter/material.dart';
import '../../config/theme/app_colors.dart';
import '../../repositories/owner_repository.dart';
import '../../services/api_client.dart';
import '../../utils/format.dart';
import '../../widgets/filter_chips.dart';
import '../../widgets/status_badge.dart';
import '../../models/payment.dart';

class OwnerPaymentListScreen extends StatefulWidget {
  const OwnerPaymentListScreen({super.key});

  @override
  State<OwnerPaymentListScreen> createState() => _OwnerPaymentListScreenState();
}

class _OwnerPaymentListScreenState extends State<OwnerPaymentListScreen> {
  String? _status;
  late Future<Map<String, dynamic>> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<Map<String, dynamic>> _load() =>
      OwnerRepository.payments(status: _status == null ? null : [_status!], limit: 50);

  void _apply(String? status) {
    setState(() {
      _status = status;
      _future = _load();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Pendapatan')),
      body: RefreshIndicator(
        onRefresh: () async {
          setState(() { _future = _load(); });
          await _future;
        },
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
                  Text(snap.error is ApiException
                      ? snap.error.toString()
                      : 'Terjadi kesalahan.',
                      textAlign: TextAlign.center),
                  SizedBox(height: 16),
                  Center(
                    child: ElevatedButton(
                      onPressed: () => _apply(_status),
                      child: Text('Coba lagi'),
                    ),
                  ),
                ],
              );
            }
            final d = snap.data!;
            final items = (d['items'] as List).cast<Map<String, dynamic>>();

            return ListView(
              padding: EdgeInsets.only(bottom: 20),
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(20, 16, 20, 12),
                  child: Container(
                    padding: EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Pendapatan Bulan Ini',
                            style: TextStyle(color: Colors.white70)),
                        SizedBox(height: 4),
                        Text(formatRupiah(d['monthlyRevenue'] as int),
                            style: TextStyle(
                                color: AppColors.surface(context),
                                fontSize: 26,
                                fontWeight: FontWeight.w800)),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20),
                  child: IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: _MiniStat(
                              label: 'Lunas',
                              value: d['paidCount'] as int,
                              color: AppColors.success),
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: _MiniStat(
                              label: 'Belum / Menunggu',
                              value: d['waitingCount'] as int,
                              color: AppColors.warning),
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: _MiniStat(
                              label: 'Menunggak',
                              value: d['overdueCount'] as int,
                              color: AppColors.danger),
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: 12),
                FilterChips(
                  options: [
                    ('Semua', null),
                    ('Lunas', 'paid'),
                    ('Belum Bayar', 'unpaid'),
                    ('Menunggu', 'pending'),
                    ('Menunggak', 'overdue'),
                  ],
                  selected: _status,
                  onChanged: _apply,
                ),
                SizedBox(height: 8),
                if (items.isEmpty)
                  Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(
                      child: Text('Tidak ada pembayaran untuk filter ini.',
                          style: TextStyle(color: AppColors.textMuted)),
                    ),
                  ),
                for (final p in items)
                  Padding(
                    padding: EdgeInsets.fromLTRB(20, 0, 20, 12),
                    child: _OwnerPaymentCard(data: p),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final int value;
  final Color color;
  const _MiniStat({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              maxLines: 2,
              style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
          SizedBox(height: 6),
          Text('$value tagihan',
              style: TextStyle(
                  fontSize: 15, fontWeight: FontWeight.w800, color: color)),
        ],
      ),
    );
  }
}

class _OwnerPaymentCard extends StatelessWidget {
  final Map<String, dynamic> data;
  const _OwnerPaymentCard({required this.data});

  @override
  Widget build(BuildContext context) {
    final p = Payment(
      id: data['id'] as int,
      invoiceNumber: data['invoiceNumber'] as String,
      propertyName: data['propertyName'] as String,
      roomNumber: data['roomNumber'] as String,
      dueDate: DateTime.parse(data['dueDate'] as String),
      paidDate: data['paidDate'] == null
          ? null
          : DateTime.parse(data['paidDate'] as String),
      totalAmount: data['totalAmount'] as int,
      lateFee: data['fineAmount'] as int,
      status: data['status'] as String,
      tenantName: data['tenantName'] as String? ?? '-',
    );

    return Container(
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
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: StatusBadge(
                      label: p.invoiceNumber, color: AppColors.textMuted),
                ),
              ),
              StatusBadge.payment(p),
            ],
          ),
          SizedBox(height: 10),
          Text(p.tenantName,
              style: TextStyle(
                  fontWeight: FontWeight.w700, color: AppColors.dark)),
          SizedBox(height: 2),
          Text('${p.propertyName} - Kamar ${p.roomNumber}',
              style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
          SizedBox(height: 2),
          Text('Jatuh tempo: ${formatTanggal(p.dueDate)}',
              style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
          if (p.status == 'paid' && p.paidDate != null)
            Text('Dibayar pada ${formatTanggal(p.paidDate!)}',
                style: TextStyle(fontSize: 12, color: AppColors.success)),
          Divider(height: 22),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Total', style: TextStyle(color: AppColors.textMuted)),
              Text(formatRupiah(p.totalAmount),
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: p.isPaid ? AppColors.success : AppColors.danger,
                  )),
            ],
          ),
          if (p.lateFee > 0)
            Align(
              alignment: Alignment.centerRight,
              child: Text('(termasuk denda ${formatRupiah(p.lateFee)})',
                  style: TextStyle(fontSize: 12, color: AppColors.danger)),
            ),
        ],
      ),
    );
  }
}