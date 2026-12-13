import 'package:flutter/material.dart';
import '../../config/theme/app_colors.dart';
import '../../models/complaint.dart';
import '../../repositories/tenant_repository.dart';
import '../../services/api_client.dart';
import '../../utils/format.dart';
import '../../widgets/status_badge.dart';
import 'complaint_detail_screen.dart';
import 'complaint_form_screen.dart';

class ComplaintListScreen extends StatefulWidget {
  const ComplaintListScreen({super.key});

  @override
  State<ComplaintListScreen> createState() => _ComplaintListScreenState();
}

class _ComplaintListScreenState extends State<ComplaintListScreen> {
  late Future<List<Map<String, dynamic>>> _future;

  @override
  void initState() {
    super.initState();
    _future = TenantRepository.complaints();
  }

  Future<void> _reload() async {
    setState(() { _future = TenantRepository.complaints(); });
    await _future;
  }

  Future<void> _openForm() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ComplaintFormScreen()),
    );
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Komplain Saya')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        onPressed: _openForm,
        icon: Icon(Icons.add),
        label: Text('Komplain Baru'),
      ),
      body: RefreshIndicator(
        onRefresh: _reload,
        child: FutureBuilder<List<Map<String, dynamic>>>(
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

            final items = snap.data!;
            if (items.isEmpty) {
              return ListView(
                padding: EdgeInsets.all(32),
                children: [
                  Icon(Icons.check_circle_outline,
                      size: 56, color: AppColors.textMuted),
                  SizedBox(height: 12),
                  Text('Belum ada komplain',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 16)),
                  SizedBox(height: 6),
                  Text('Semoga semuanya berjalan lancar!',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.textMuted)),
                ],
              );
            }

            return ListView.builder(
              padding: EdgeInsets.fromLTRB(20, 16, 20, 100),
              itemCount: items.length,
              itemBuilder: (context, i) => Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: _ComplaintCard(
                  data: items[i],
                  onTap: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ComplaintDetailScreen(data: items[i]),
                      ),
                    );
                    _reload();
                  },
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _ComplaintCard extends StatelessWidget {
  final Map<String, dynamic> data;
  final VoidCallback onTap;
  const _ComplaintCard({required this.data, required this.onTap});

  Complaint get _model => Complaint(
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
      );

  @override
  Widget build(BuildContext context) {
    final c = _model;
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
            Text('${c.propertyName} - Kamar ${c.roomNumber}',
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
                    style: TextStyle(
                        fontSize: 12, color: AppColors.textMuted)),
                Spacer(),
                Text('Lihat Detail',
                    style: TextStyle(
                        color: AppColors.primary, fontWeight: FontWeight.w600)),
                Icon(Icons.chevron_right,
                    size: 18, color: AppColors.primary),
              ],
            ),
          ],
        ),
      ),
    );
  }
}