import 'package:flutter/material.dart';
import '../../config/theme/app_colors.dart';
import '../../models/complaint.dart';
import '../../repositories/owner_repository.dart';
import '../../services/api_client.dart';
import '../../utils/format.dart';
import '../../widgets/filter_chips.dart';
import '../../widgets/status_badge.dart';
import 'owner_complaint_detail_screen.dart';

class OwnerComplaintListScreen extends StatefulWidget {
  const OwnerComplaintListScreen({super.key});

  @override
  State<OwnerComplaintListScreen> createState() => _OwnerComplaintListScreenState();
}

class _OwnerComplaintListScreenState extends State<OwnerComplaintListScreen> {
  String? _status;
  late Future<List<Map<String, dynamic>>> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<List<Map<String, dynamic>>> _load() =>
      OwnerRepository.complaints(status: _status == null ? null : [_status!]);

  void _apply(String? status) {
    setState(() {
      _status = status;
      _future = _load();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Keluhan')),
      body: Column(
        children: [
          SizedBox(height: 8),
          FilterChips(
            options: [
              ('Semua', null),
              ('Open', 'open'),
              ('In Progress', 'in_progress'),
              ('Resolved', 'resolved'),
              ('Closed', 'closed'),
            ],
            selected: _status,
            onChanged: _apply,
          ),
          Expanded(
            child: FutureBuilder<List<Map<String, dynamic>>>(
              future: _future,
              builder: (context, snap) {
                if (snap.connectionState != ConnectionState.done) {
                  return Center(child: CircularProgressIndicator());
                }
                if (snap.hasError) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(snap.error is ApiException
                            ? snap.error.toString()
                            : 'Terjadi kesalahan.'),
                        SizedBox(height: 12),
                        ElevatedButton(
                          onPressed: () => _apply(_status),
                          child: Text('Coba lagi'),
                        ),
                      ],
                    ),
                  );
                }
                final items = snap.data!;
                if (items.isEmpty) {
                  return Center(
                    child: Text('Tidak ada keluhan untuk filter ini.',
                        style: TextStyle(color: AppColors.textMuted)),
                  );
                }
                return ListView.separated(
                  padding: EdgeInsets.fromLTRB(20, 8, 20, 20),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => SizedBox(height: 12),
                  itemBuilder: (_, i) => _OwnerComplaintCard(
                    data: items[i],
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => OwnerComplaintDetailScreen(data: items[i]),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _OwnerComplaintCard extends StatelessWidget {
  final Map<String, dynamic> data;
  final VoidCallback onTap;
  const _OwnerComplaintCard({required this.data, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = Complaint(
      id: data['id'] as int,
      ticketNumber: data['ticketNumber'] as String,
      propertyName: data['propertyName'] as String,
      roomNumber: data['roomNumber'] as String,
      title: data['title'] as String,
      description: data['description'] as String,
      category: data['category'] as String,
      priority: data['priority'] as String,
      status: data['status'] as String,
      createdAt: DateTime.parse(data['createdAt'] as String),
      tenantName: data['tenantName'] as String? ?? '-',
    );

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
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      StatusBadge(label: c.ticketNumber, color: AppColors.textMuted),
                      StatusBadge.priority(c),
                      StatusBadge.category(c),
                    ],
                  ),
                ),
                SizedBox(width: 8),
                StatusBadge.complaint(c),
              ],
            ),
            SizedBox(height: 10),
            Text(c.title,
                style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                    color: AppColors.dark)),
            SizedBox(height: 4),
            Text('${c.tenantName} · ${c.propertyName} - Kamar ${c.roomNumber}',
                style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
            SizedBox(height: 8),
            Text(c.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: AppColors.textMuted)),
            SizedBox(height: 10),
            Row(
              children: [
                Icon(Icons.schedule, size: 14, color: AppColors.textMuted),
                SizedBox(width: 4),
                Text(formatWaktuRelatif(c.createdAt),
                    style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
                Spacer(),
                Text('Lihat Detail',
                    style: TextStyle(
                        color: AppColors.primary, fontWeight: FontWeight.w600)),
                Icon(Icons.chevron_right, size: 18, color: AppColors.primary),
              ],
            ),
          ],
        ),
      ),
    );
  }
}