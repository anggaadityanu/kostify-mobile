import 'package:flutter/material.dart';
import '../../config/theme/app_colors.dart';
import '../../repositories/tenant_repository.dart';
import '../../services/api_client.dart';
import '../../utils/format.dart';
import '../rooms/room_detail_screen.dart';
import '../../config/api_config.dart';

class RoomListScreen extends StatefulWidget {
  const RoomListScreen({super.key});

  @override
  State<RoomListScreen> createState() => _RoomListScreenState();
}

class _RoomListScreenState extends State<RoomListScreen> {
  final _searchCtrl = TextEditingController();
  String? _type;
  String _sort = 'PRICE_ASC';
  late Future<Map<String, dynamic>> _future;

  static const _typeOptions = {
    'kos_putra': 'Kos Putra',
    'kos_putri': 'Kos Putri',
    'kos_campur': 'Kos Campur',
    'kontrakan': 'Kontrakan',
  };

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<Map<String, dynamic>> _load() {
    final search = _searchCtrl.text.trim();
    return TenantRepository.rooms(
      filter: {
        if (search.isNotEmpty) 'search': search,
        if (_type != null) 'type': _type,
      },
      sort: _sort,
    );
  }

  void _apply() => setState(() { _future = _load(); });
  Future<void> _reload() async {
    setState(() => _future = _load());
    await _future;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Daftar Kamar')),
      body: Column(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(20, 12, 20, 8),
            child: TextField(
              controller: _searchCtrl,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _apply(),
              decoration: InputDecoration(
                hintText: 'Cari nama kos, kota, alamat...',
                prefixIcon: Icon(Icons.search),
              ),
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.symmetric(horizontal: 20),
              children: [
                _chip('Semua', null),
                ..._typeOptions.entries.map((e) => _chip(e.value, e.key)),
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _reload,
            child: FutureBuilder<Map<String, dynamic>>(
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
                        ElevatedButton(onPressed: _apply, child: Text('Coba lagi')),
                      ],
                    ),
                  );
                }
                final items = (snap.data!['items'] as List).cast<Map<String, dynamic>>();
                  if (items.isEmpty) {
                    return ListView(
                      padding: EdgeInsets.all(32),
                      children: [
                        Center(child: Text('Tidak ada kamar yang sesuai.')),
                      ],
                    );
                  }
                return ListView.separated(
                  padding: EdgeInsets.fromLTRB(20, 8, 20, 20),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => SizedBox(height: 12),
                  itemBuilder: (_, i) => InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => RoomDetailScreen(roomId: items[i]['id'] as int),
                      ),
                    ),
                    child: _RoomTile(room: items[i]),
                  ),
                );
              },
            ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _chip(String label, String? value) {
    final selected = _type == value;
    return Padding(
      padding: EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        selectedColor: AppColors.primary,
        labelStyle: TextStyle(color: selected ? Colors.white : AppColors.dark),
        onSelected: (_) {
          _type = value;
          _apply();
        },
      ),
    );
  }
}

class _RoomTile extends StatelessWidget {
  final Map<String, dynamic> room;
  const _RoomTile({required this.room});

  @override
  Widget build(BuildContext context) {
    final prop = room['property'] as Map<String, dynamic>;
    return Container(
      padding: EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              width: 72,
              height: 72,
              child: room['coverPhoto'] == null
                  ? ColoredBox(
                      color: AppColors.light,
                      child: Icon(Icons.bed_outlined, color: AppColors.primary),
                    )
                  : Image.network(
                      ApiConfig.fileUrl(room['coverPhoto'] as String) ?? '',
                      headers: ApiConfig.imageHeaders,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => ColoredBox(
                        color: AppColors.light,
                        child: Icon(Icons.broken_image_outlined),
                      ),
                    ),
            ),
          ),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${prop['name']} · Kamar ${room['roomNumber']}',
                    style: TextStyle(fontWeight: FontWeight.w700)),
                Text('${prop['city'] ?? '-'}',
                    style: TextStyle(color: AppColors.textMuted)),
                SizedBox(height: 4),
                Text('${formatRupiah(room['priceMonthly'] as int)} / bulan',
                    style: TextStyle(
                        color: AppColors.primary, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}