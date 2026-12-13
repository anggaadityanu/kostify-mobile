import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../../repositories/tenant_repository.dart';
import '../../services/api_client.dart';

/// Membuka halaman pembayaran Midtrans Snap di dalam aplikasi.
Future<void> openPaymentPage(
  BuildContext context,
  int paymentId, {
  required VoidCallback onDone,
}) async {
  await Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => PaymentWebViewScreen(paymentId: paymentId)),
  );
  onDone();
}

class PaymentWebViewScreen extends StatefulWidget {
  final int paymentId;
  const PaymentWebViewScreen({super.key, required this.paymentId});

  @override
  State<PaymentWebViewScreen> createState() => _PaymentWebViewScreenState();
}

class _PaymentWebViewScreenState extends State<PaymentWebViewScreen> {
  late final WebViewController _controller;
  bool _loading = true;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(NavigationDelegate(
        onPageStarted: (_) {
          if (mounted) setState(() => _loading = true);
        },
        onPageFinished: (_) {
          if (mounted) setState(() => _loading = false);
        },
        onNavigationRequest: (req) {
          final u = req.url.toLowerCase();
          // Sudah dibayar: tutup layar, jangan buka ulang
          if (u.contains('transaction_status=settlement') ||
              u.contains('transaction_status=capture')) {
            _closeScreen();
            return NavigationDecision.prevent;
          }
          // Dibatalkan (X) atau halaman selesai/batal Midtrans:
          // muat ulang Snap supaya pilihan metode muncul lagi
          if (_isCancelUrl(u)) {
            _reloadSnap();
            return NavigationDecision.prevent;
          }
          return NavigationDecision.navigate;
        },
      ));
    _reloadSnap();
  }

  bool _isCancelUrl(String u) {
    return u.contains('example.com') ||
        u.contains('order_id=') ||
        u.contains('transaction_status=') ||
        u.contains('unfinish') ||
        u.contains('error');
  }

  /// Meminta token Snap baru, lalu memuat halaman pilihan metode.
  Future<void> _reloadSnap() async {
    if (_busy) return;
    _busy = true;
    try {
      final res = await TenantRepository.snapToken(widget.paymentId);
      if (!mounted) return;
      _controller.loadRequest(Uri.parse(res['redirect_url'] as String));
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
      Navigator.of(context).pop();
    } finally {
      _busy = false;
    }
  }

  void _closeScreen() {
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pembayaran'),
        actions: [
          TextButton(
            onPressed: _closeScreen,
            child: const Text('Tutup'),
          ),
        ],
      ),
      body: Stack(
        children: [
          WebViewWidget(controller: _controller),
          if (_loading) const LinearProgressIndicator(),
        ],
      ),
    );
  }
}