import 'package:flutter/material.dart';
import '../../config/theme/app_colors.dart';
import '../../repositories/owner_repository.dart';
import '../../services/api_client.dart';
import '../../widgets/status_badge.dart';
import 'owner_property_detail_screen.dart';

class OwnerPropertyListScreen extends StatefulWidget {
  const OwnerPropertyListScreen({super.key});

  @override
  State<OwnerPropertyListScreen> createState() => _OwnerPropertyListScreenState();
}

class _OwnerPropertyListScreenState extends State<OwnerPropertyListScreen> {
  late Future<List<Map<String, dynamic>>> _future;

  static const _typeLabels = {
    'kos_putra': 'Kos Putra',
    'kos_putri': 'Kos Putri',
    'kos_campur': 'Kos Campur',
    'kontrakan': 'Kontrakan',
  };

  @override
  void initState() {
    super.initState();
    _future = OwnerRepository.properties();
  }

  Future<void> _reload() async {
    setState(() { _future = OwnerRepository.properties(); });
    await _future;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Properti Saya')),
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
            return ListView(
              padding: EdgeInsets.all(20),
              children: [
                Text('Properti yang terdaftar atas nama Anda',
                    style: TextStyle(color: AppColors.textMuted)),
                SizedBox(height: 16),
                for (final p in items)
                  Padding(
                    padding: EdgeInsets.only(bottom: 12),
                    child: _PropertyCard(
                      data: p,
                      typeLabel: _typeLabels[p['type']] ?? '${p['type']}',
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => OwnerPropertyDetailScreen(data: p),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _PropertyCard extends StatelessWidget {
  final Map<String, dynamic> data;
  final String typeLabel;
  final VoidCallback onTap;
  const _PropertyCard({
    required this.data,
    required this.typeLabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final active = data['status'] == 'active';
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
              children: [
                Expanded(
                  child: Text(data['name'] as String,
                      style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.dark)),
                ),
                StatusBadge(
                  label: active ? 'Aktif' : 'Nonaktif',
                  color: active ? AppColors.success : AppColors.textMuted,
                ),
              ],
            ),
            SizedBox(height: 6),
            StatusBadge(label: typeLabel, color: AppColors.primary),
            SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.location_on_outlined,
                    size: 16, color: AppColors.textMuted),
                SizedBox(width: 4),
                Expanded(
                  child: Text(
                    '${data['address']}${data['city'] == null ? '' : ', ${data['city']}'}',
                    style: TextStyle(
                        fontSize: 12, color: AppColors.textMuted),
                  ),
                ),
              ],
            ),
            Divider(height: 24),
            Row(
              children: [
                Text(
                    '${data['roomsCount']} kamar · ${data['availableCount']} tersedia',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                Spacer(),
                Icon(Icons.chevron_right, color: AppColors.textMuted),
              ],
            ),
          ],
        ),
      ),
    );
  }
}