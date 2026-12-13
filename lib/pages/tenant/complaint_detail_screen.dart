import 'dart:async';
import 'package:flutter/material.dart';
import '../../config/theme/app_colors.dart';
import '../../models/complaint.dart';
import '../../models/complaint_message.dart';
import '../../repositories/tenant_repository.dart';
import '../../services/api_client.dart';
import '../../utils/format.dart';
import '../../widgets/status_badge.dart';

class ComplaintDetailScreen extends StatefulWidget {
  final Map<String, dynamic> data;
  const ComplaintDetailScreen({super.key, required this.data});

  @override
  State<ComplaintDetailScreen> createState() => _ComplaintDetailScreenState();
}

class _ComplaintDetailScreenState extends State<ComplaintDetailScreen> {
  final _scrollCtrl = ScrollController();
  Timer? _poll;
  List<ComplaintMessage> _messages = [];
  bool _loaded = false;
  String? _error;

  final _msgCtrl = TextEditingController();
  bool _sending = false;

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
    );
  }

  @override
  void initState() {
    super.initState();
    _fetch();
    _poll = Timer.periodic(const Duration(seconds: 5), (_) => _fetch());
  }

  @override
  void dispose() {
    _poll?.cancel();
    _msgCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _fetch() async {
    try {
      final msgs = await TenantRepository.messages(_model.id);
      if (!mounted) return;
      setState(() {
        _messages = msgs
            .map((m) => ComplaintMessage(
                  id: m['id'] as int,
                  senderName: m['senderName'] as String,
                  isAdmin: m['isAdmin'] as bool,
                  isMine: m['isMine'] as bool,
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

  Future<void> _send() async {
    final text = _msgCtrl.text.trim();
    if (text.isEmpty) return;
    setState(() => _sending = true);
    try {
      await TenantRepository.sendMessage(_model.id, text);
      _msgCtrl.clear();
      await _fetch();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = _model;

    return Scaffold(
      appBar: AppBar(title: const Text('Detail Komplain')),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              controller: _scrollCtrl,
              padding: const EdgeInsets.all(20),
              children: [
                Container(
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
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          StatusBadge(
                              label: c.ticketNumber, color: AppColors.textMuted),
                          StatusBadge.complaint(c),
                          StatusBadge.priority(c),
                          StatusBadge.category(c),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(c.title,
                          style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 18,
                              color: AppColors.dark)),
                      const SizedBox(height: 4),
                      Text('${c.propertyName} - Kamar ${c.roomNumber}',
                          style: TextStyle(
                              fontSize: 12, color: AppColors.textMuted)),
                      const SizedBox(height: 10),
                      Text(c.description,
                          style: TextStyle(color: AppColors.dark)),
                      const SizedBox(height: 10),
                      Text('Diajukan ${formatTanggalJam(c.createdAt)}',
                          style: TextStyle(
                              fontSize: 12, color: AppColors.textMuted)),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Text('Percakapan dengan Admin',
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.dark)),
                const SizedBox(height: 12),
                if (!_loaded)
                  const Center(child: CircularProgressIndicator())
                else if (_error != null)
                  Text(_error!, style: TextStyle(color: AppColors.danger))
                else if (_messages.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Center(
                      child: Text('Belum ada percakapan.',
                          style: TextStyle(color: AppColors.textMuted)),
                    ),
                  )
                else
                  for (final m in _messages) _Bubble(message: m),
              ],
            ),
          ),
          if (c.isLocked)
            Container(
              width: double.infinity,
              color: const Color(0xFFE5E7EB),
              padding: const EdgeInsets.all(16),
              child: SafeArea(
                top: false,
                child: Text(
                  'Komplain ini sudah ${c.status == 'resolved' ? 'diselesaikan' : 'ditutup'}, percakapan dikunci.',
                  textAlign: TextAlign.center,
                ),
              ),
            )
          else
            Container(
              padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
              decoration: BoxDecoration(
                color: AppColors.surface(context),
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: SafeArea(
                top: false,
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _msgCtrl,
                        maxLength: 2000,
                        minLines: 1,
                        maxLines: 4,
                        decoration: const InputDecoration(
                          hintText: 'Tulis pesan...',
                          counterText: '',
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    IconButton.filled(
                      style: IconButton.styleFrom(
                          backgroundColor: AppColors.primary),
                      onPressed: _sending ? null : _send,
                      icon: const Icon(Icons.send),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  final ComplaintMessage message;
  const _Bubble({required this.message});

  @override
  Widget build(BuildContext context) {
    final m = message;
    final textColor = m.isMine ? Colors.white : AppColors.dark;

    return Align(
      alignment: m.isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints:
            BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
        child: Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: m.isMine ? AppColors.primary : AppColors.surface(context),
            borderRadius: BorderRadius.circular(12),
            border: m.isMine ? null : Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(m.senderName,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: textColor.withAlpha(217))),
                  ),
                  if (m.isAdmin) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding:
                          const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                      decoration: BoxDecoration(
                        color: AppColors.textMuted,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Text('Admin',
                          style: TextStyle(color: Colors.white, fontSize: 10)),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 4),
              Text(m.message, style: TextStyle(color: textColor)),
              const SizedBox(height: 4),
              Text(formatTanggalJam(m.createdAt),
                  style: TextStyle(
                      fontSize: 10, color: textColor.withAlpha(178))),
            ],
          ),
        ),
      ),
    );
  }
}