import 'package:flutter/material.dart';
import '../../config/theme/app_colors.dart';
import '../../models/payment.dart';
import '../../repositories/tenant_repository.dart';
import '../../services/api_client.dart';
import '../../services/invoice_service.dart';
import '../../utils/format.dart';
import '../../widgets/status_badge.dart';
import 'payment_webview_screen.dart';

class PaymentListScreen extends StatefulWidget {
  const PaymentListScreen({super.key});

  @override
  State<PaymentListScreen> createState() => _PaymentListScreenState();
}

class _PaymentListScreenState extends State<PaymentListScreen> {
  late Future<Map<String, dynamic>> _future;

  @override
  void initState() {
    super.initState();
    _future = TenantRepository.payments(limit: 50);
  }

  Future<void> _reload() async {
    setState(() {
      _future = TenantRepository.payments(limit: 50);
    });
    await _future;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tagihan Saya')),
      body: RefreshIndicator(
        onRefresh: _reload,
        child: FutureBuilder<Map<String, dynamic>>(
          future: _future,
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snap.hasError) {
              return ListView(
                padding: const EdgeInsets.all(32),
                children: [
                  Text(
                    snap.error is ApiException
                        ? snap.error.toString()
                        : 'Terjadi kesalahan.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  Center(
                    child: ElevatedButton(
                      onPressed: _reload,
                      child: const Text('Coba lagi'),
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
    final items = (d['items'] as List).cast<Map<String, dynamic>>();

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _SummaryCard(
                    label: 'Total Belum Bayar',
                    count: d['unpaidCount'] as int,
                    color: AppColors.danger),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _SummaryCard(
                    label: 'Menunggu Konfirmasi',
                    count: d['pendingCount'] as int,
                    color: AppColors.warning),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _SummaryCard(
                    label: 'Sudah Lunas',
                    count: d['paidCount'] as int,
                    color: AppColors.success),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (items.isEmpty)
          Padding(
            padding: EdgeInsets.all(24),
            child: Center(
              child: Text('Belum ada tagihan.',
                  style: TextStyle(color: AppColors.textMuted)),
            ),
          ),
        for (final m in items)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _PaymentCard(data: m, onChanged: _reload),
          ),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String label;
  final int count;
  final Color color;
  const _SummaryCard(
      {required this.label, required this.count, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 30,
            child: Text(label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text('$count tagihan',
                maxLines: 1,
                style: TextStyle(
                    fontSize: 15, fontWeight: FontWeight.w800, color: color)),
          ),
        ],
      ),
    );
  }
}

class _PaymentCard extends StatelessWidget {
  final Map<String, dynamic> data;
  final VoidCallback onChanged;
  const _PaymentCard({required this.data, required this.onChanged});

  Payment get _model => Payment(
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
        isRenewal: data['isRenewal'] as bool,
        status: data['status'] as String,
      );

  Widget _action(BuildContext context, Payment p) {
    switch (p.status) {
      case 'unpaid':
      case 'overdue':
        return ElevatedButton.icon(
          onPressed: () => openPaymentPage(context, p.id, onDone: onChanged),
          icon: const Icon(Icons.credit_card),
          label: const Text('Bayar'),
        );
      case 'paid':
        return OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(48),
            foregroundColor: AppColors.success,
            side: const BorderSide(color: AppColors.success),
          ),
          onPressed: () =>
              InvoiceService.open(context, p.id, p.invoiceNumber),
          icon: const Icon(Icons.download),
          label: const Text('Invoice'),
        );
      case 'pending':
        return const _StatusPill(label: 'Menunggu', color: AppColors.warning);
      default:
        return _StatusPill(label: 'Dibatalkan', color: AppColors.textMuted);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = _model;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              StatusBadge(label: p.invoiceNumber, color: AppColors.textMuted),
              StatusBadge.payment(p),
              if (p.isRenewal)
                StatusBadge(label: 'Perpanjangan', color: AppColors.dark),
            ],
          ),
          const SizedBox(height: 12),
          Text('${p.propertyName} - Kamar ${p.roomNumber}',
              style: TextStyle(
                  fontWeight: FontWeight.w700, color: AppColors.dark)),
          const SizedBox(height: 4),
          Text('Jatuh tempo: ${formatTanggal(p.dueDate)}',
              style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
          if (p.status == 'paid' && p.paidDate != null)
            Text('Dibayar pada ${formatTanggal(p.paidDate!)}',
                style: const TextStyle(fontSize: 12, color: AppColors.success)),
          const Divider(height: 24),
          Text('Total Tagihan',
              style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
          const SizedBox(height: 2),
          Text(
            formatRupiah(p.totalAmount),
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: p.isPaid ? AppColors.success : AppColors.danger,
            ),
          ),
          if (p.lateFee > 0)
            Text('(termasuk denda ${formatRupiah(p.lateFee)})',
                style: const TextStyle(fontSize: 12, color: AppColors.danger)),
          const SizedBox(height: 14),
          _action(context, p),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final String label;
  final Color color;
  const _StatusPill({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: color.withAlpha(31),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        textAlign: TextAlign.center,
        style: TextStyle(color: color, fontWeight: FontWeight.w700),
      ),
    );
  }
}