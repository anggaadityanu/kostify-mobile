import 'package:flutter/material.dart';
import '../../config/theme/app_colors.dart';
import '../../utils/format.dart';
import '../../widgets/info_row.dart';
import '../../widgets/status_badge.dart';

class OwnerPropertyDetailScreen extends StatelessWidget {
  final Map<String, dynamic> data;
  const OwnerPropertyDetailScreen({super.key, required this.data});

  static const _typeLabels = {
    'kos_putra': 'Kos Putra',
    'kos_putri': 'Kos Putri',
    'kos_campur': 'Kos Campur',
    'kontrakan': 'Kontrakan',
  };

  @override
  Widget build(BuildContext context) {
    final rooms = (data['rooms'] as List).cast<Map<String, dynamic>>();
    final active = data['status'] == 'active';

    return Scaffold(
      appBar: AppBar(title: const Text('Detail Properti')),
      body: ListView(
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
                Text(data['name'] as String,
                    style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 12),
                InfoRow(
                    label: 'Tipe',
                    value: _typeLabels[data['type']] ?? '${data['type']}'),
                InfoRow(label: 'Alamat', value: data['address'] as String),
                InfoRow(label: 'Kota', value: data['city'] as String? ?? '-'),
                InfoRow(label: 'Status', value: active ? 'Aktif' : 'Nonaktif'),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text('Daftar Kamar (${rooms.length})',
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.dark)),
          const SizedBox(height: 10),
          if (rooms.isEmpty)
            Text('Belum ada kamar pada properti ini.',
                style: TextStyle(color: AppColors.textMuted)),
          for (final r in rooms)
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surface(context),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Kamar ${r['roomNumber']}',
                            style: const TextStyle(fontWeight: FontWeight.w700)),
                        const SizedBox(height: 2),
                        Text('${formatRupiah(r['priceMonthly'] as int)} / bulan',
                            style: TextStyle(
                                fontSize: 12, color: AppColors.textMuted)),
                      ],
                    ),
                  ),
                  StatusBadge(
                    label: _roomLabel(r['status'] as String),
                    color: _roomColor(r['status'] as String),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  String _roomLabel(String s) => switch (s) {
        'available' => 'Tersedia',
        'booked' => 'Dibooking',
        'occupied' => 'Terisi',
        'maintenance' => 'Perbaikan',
        _ => s,
      };

  Color _roomColor(String s) => switch (s) {
        'available' => AppColors.success,
        'occupied' => AppColors.dark,
        'booked' => AppColors.warning,
        _ => AppColors.textMuted,
      };
}