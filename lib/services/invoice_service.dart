import 'dart:io';
import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'api_client.dart';

class InvoiceService {
  static Future<void> open(BuildContext context, int paymentId, String invoiceNumber) async {
    try {
      final bytes = await ApiClient.getBytes('/payments/$paymentId/invoice');
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/invoice-$invoiceNumber.pdf');
      await file.writeAsBytes(bytes);
      final result = await OpenFilex.open(file.path);
      if (result.type != ResultType.done && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Tidak ada aplikasi PDF di HP ini.')),
        );
      }
    } on ApiException catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }
}