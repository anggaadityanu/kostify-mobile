import 'dart:async';
import 'package:flutter/material.dart';
import '../../config/theme/app_colors.dart';
import '../../models/complaint.dart';
import '../../models/complaint_message.dart';
import '../../repositories/owner_repository.dart';
import '../../services/api_client.dart';
import '../../utils/format.dart';
import '../../widgets/info_row.dart';
import '../../widgets/status_badge.dart';

class OwnerComplaintDetailScreen extends StatefulWidget {
  final Map<String, dynamic> data;
  const OwnerComplaintDetailScreen({super.key, required this.data});

  @override
  State<OwnerComplaintDetailScreen> createState() =>
      _OwnerComplaintDetailScreenState();
}

class _OwnerComplaintDetailScreenState
    extends State<OwnerComplaintDetailScreen> {
  Timer? _poll;
  List<ComplaintMessage> _messages = [];
  bool _loaded = false;
  String? _error;

  Complaint get _model {
    final d = widget.data;
    return Complaint(
      id: d['id'] as int,
      ticketNumber: d['ticketNumber'] as String,
      propertyName: d['propertyName'] as String,
      roomNumber: d['roomNumber'] as String,
      title: d['title'] as String,
      description: d['description'] as String,
      category: d['category'] as String,
      priority: d['priority'] as String,
      status: d['status'] as String,
      createdAt: DateTime.parse(d['createdAt'] as String),
      tenantName: d['tenantName'] as String? ?? '-',
    );
  }

  @override
  void initState() {
    super.initState();
    _fetch();
    _poll = Timer.periodic(Duration(seconds: 5), (_) => _fetch());
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  Future<void> _fetch() async {
    try {
      final msgs = await OwnerRepository.messages(_model.id);
      if (!mounted) return;
      setState(() {
        _messages = msgs
            .map((m) => ComplaintMessage(
                  id: m['id'] as int,
                  senderName: m['senderName'] as String,
                  isAdmin: m['isAdmin'] as bool,
                  isMine: false, // owner hanya membaca
                  message: m['message'] as String,
                  createdAt: DateTime.parse(m['createdAt'] as String),
                ))
            .toList();
        _loaded = true;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loaded = true;
        _error = e is ApiException ? e.message : 'Gagal memuat percakapan.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = _model;

    return Scaffold(
      appBar: AppBar(title: Text('Detail Keluhan')),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: EdgeInsets.all(20),
              children: [
                Container(
                  padding: EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.surface(context),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          StatusBadge(label: c.ticketNumber, color: AppColors.textMuted),
                          StatusBadge.complaint(c),
                          StatusBadge.priority(c),
                          StatusBadge.category(c),
                        ],
                      ),
                      SizedBox(height: 12),
                      Text(c.title,
                          style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 18,
                              color: AppColors.dark)),
                      SizedBox(height: 12),
                      InfoRow(label: 'Penyewa', value: c.tenantName),
                      InfoRow(
                          label: 'Kamar',
                          value: '${c.propertyName} - Kamar ${c.roomNumber}'),
                      InfoRow(
                          label: 'Diajukan', value: formatTanggalJam(c.createdAt)),
                      Text('Deskripsi',
                          style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
                      SizedBox(height: 4),
                      Text(c.description),
                    ],
                  ),
                ),
                SizedBox(height: 20),
                Text('Percakapan Penyewa & Admin',
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.dark)),
                SizedBox(height: 12),
                if (!_loaded)
                  Center(child: CircularProgressIndicator())
                else if (_error != null)
                  Text(_error!, style: TextStyle(color: AppColors.danger))
                else if (_messages.isEmpty)
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Center(
                      child: Text('Belum ada percakapan.',
                          style: TextStyle(color: AppColors.textMuted)),
                    ),
                  )
                else
                  for (final m in _messages) _ReadOnlyBubble(message: m),
              ],
            ),
          ),
          Container(
            width: double.infinity,
            color: Color(0xFFE5E7EB),
            padding: EdgeInsets.all(16),
            child: SafeArea(
              top: false,
              child: Text(
                'Mode pantau: pemilik tidak dapat membalas pesan.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFF374151)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReadOnlyBubble extends StatelessWidget {
  final ComplaintMessage message;
  const _ReadOnlyBubble({required this.message});

  @override
  Widget build(BuildContext context) {
    final m = message;
    final right = m.isAdmin;
    final textColor = right ? AppColors.surface(context) : AppColors.dark;

    return Align(
      alignment: right ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints:
            BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
        child: Container(
          margin: EdgeInsets.only(bottom: 10),
          padding: EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: right ? AppColors.primary : AppColors.surface(context),
            borderRadius: BorderRadius.circular(12),
            border: right ? null : Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(m.senderName,
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: textColor.withAlpha(217))),
              SizedBox(height: 4),
              Text(m.message, style: TextStyle(color: textColor)),
              SizedBox(height: 4),
              Text(formatTanggalJam(m.createdAt),
                  style: TextStyle(fontSize: 10, color: textColor.withAlpha(178))),
            ],
          ),
        ),
      ),
    );
  }
}