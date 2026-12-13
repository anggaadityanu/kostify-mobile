import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../config/theme/app_colors.dart';
import '../../services/api_client.dart';

class AboutScreen extends StatefulWidget {
  const AboutScreen({super.key});

  @override
  State<AboutScreen> createState() => _AboutScreenState();
}

class _AboutScreenState extends State<AboutScreen> {
  late Future<Map<String, dynamic>> _future;

  @override
  void initState() {
    super.initState();
    _future = ApiClient.get('/about').then((v) => v as Map<String, dynamic>);
  }

  Uri? _telUri(dynamic v) {
    if (v == null) return null;
    final n = v.toString().replaceAll(RegExp(r'[^0-9+]'), '');
    return n.isEmpty ? null : Uri(scheme: 'tel', path: n);
  }

  Uri? _waUri(dynamic v) {
    if (v == null) return null;
    final n = v.toString().replaceAll(RegExp(r'[^0-9]'), '');
    return n.isEmpty ? null : Uri.parse('https://wa.me/$n');
  }

  Uri? _mailUri(dynamic v) {
    if (v == null || v.toString().isEmpty) return null;
    return Uri(scheme: 'mailto', path: v.toString());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tentang Kostify')),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return Center(child: Text('Gagal memuat: ${snap.error}'));
          }
          final d = snap.data!;
          return ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Icon(Icons.apartment, size: 72, color: AppColors.primary),
              const SizedBox(height: 12),
              Text(d['title'] as String,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: AppColors.dark)),
              const SizedBox(height: 24),
              Text(d['description'] as String,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.dark)),
              const SizedBox(height: 24),
              _Info(label: 'Alamat', value: d['address']),
              _Info(
                label: 'Telepon',
                value: d['phone'],
                link: _telUri(d['phone']),
              ),
              _Info(
                label: 'WhatsApp',
                value: d['whatsapp'],
                link: _waUri(d['whatsapp']),
              ),
              _Info(
                label: 'Email',
                value: d['email'],
                link: _mailUri(d['email']),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Info extends StatelessWidget {
  final String label;
  final dynamic value;
  final Uri? link;
  const _Info({required this.label, required this.value, this.link});

  @override
  Widget build(BuildContext context) {
    final text = value?.toString() ?? '-';
    final clickable = link != null && value != null;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 90,
            child: Text(label, style: TextStyle(color: AppColors.textMuted)),
          ),
          Expanded(
            child: InkWell(
              onTap: clickable
                  ? () => launchUrl(link!, mode: LaunchMode.externalApplication)
                  : null,
              child: Text(
                text,
                style: TextStyle(
                  color: clickable ? AppColors.primary : AppColors.dark,
                  fontWeight: FontWeight.w600,
                  decoration: clickable ? TextDecoration.underline : null,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}