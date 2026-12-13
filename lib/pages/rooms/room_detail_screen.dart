import 'package:flutter/material.dart';
import '../../config/theme/app_colors.dart';
import '../../repositories/tenant_repository.dart';
import '../../services/api_client.dart';
import '../../state/sesi.dart';
import '../../utils/format.dart';
import '../../widgets/info_row.dart';
import '../auth/login_screen.dart';
import '../tenant/booking_form_screen.dart';
import '../tenant/complete_profile_screen.dart';
import '../../config/api_config.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'photo_viewer_screen.dart';

class RoomDetailScreen extends StatefulWidget {
  final int roomId;
  const RoomDetailScreen({super.key, required this.roomId});

  @override
  State<RoomDetailScreen> createState() => _RoomDetailScreenState();
}

class _RoomDetailScreenState extends State<RoomDetailScreen> {
  late Future<Map<String, dynamic>?> _future;

  @override
  void initState() {
    super.initState();
    _future = TenantRepository.roomDetail(widget.roomId);
  }

  void _reload() => setState(() {
        _future = TenantRepository.roomDetail(widget.roomId);
      });

  void _needDialog(
    BuildContext context, {
    required String title,
    required String message,
    required String action,
    required VoidCallback onAction,
  }) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Nanti'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              onAction();
            },
            child: Text(action),
          ),
        ],
      ),
    );
  }

  void _onBooking(BuildContext context, Map<String, dynamic> room) {
    if (!Sesi.profilLengkap.value) {
      _needDialog(
        context,
        title: 'Lengkapi profil dulu',
        message: 'Lengkapi profil sebelum booking kamar!',
        action: 'Lengkapi',
        onAction: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => CompleteProfileScreen()),
        ),
      );
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BookingFormScreen(roomId: room['id'] as int, roomData: room),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Detail Kamar')),
      body: FutureBuilder<Map<String, dynamic>?>(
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
                  ElevatedButton(onPressed: _reload, child: Text('Coba lagi')),
                ],
              ),
            );
          }
          final room = snap.data;
          if (room == null) {
            return Center(
              child: Text('Kamar tidak ditemukan atau sudah tidak tersedia.'),
            );
          }
          return _body(context, room);
        },
      ),
      bottomNavigationBar: FutureBuilder<Map<String, dynamic>?>(
        future: _future,
        builder: (context, snap) {
          final room = snap.data;
          if (room == null) return SizedBox.shrink();
          final available = room['status'] == 'available';
          return SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: ElevatedButton(
                onPressed: available ? () => _onBooking(context, room) : null,
                child: Text(available ? 'Booking Sekarang' : 'Tidak Tersedia'),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _body(BuildContext context, Map<String, dynamic> room) {
    final prop = room['property'] as Map<String, dynamic>;
    final facilities = (room['facilities'] as List? ?? []).cast<String>();
    final available = room['status'] == 'available';
    final cover = room['coverPhoto'] as String?;

    return ListView(
      children: [
        SizedBox(
          height: 240,
          child: PageView(
            children: [
              for (int i = 0; i < ((room['photos'] as List?) ?? []).length; i++)
                GestureDetector(
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => PhotoViewerScreen(
                        photos: ((room['photos'] as List?) ?? []).cast<String>(),
                        initialIndex: i,
                      ),
                    ),
                  ),
                  child: Image.network(
                    ApiConfig.fileUrl(((room['photos'] as List?) ?? []).cast<String>()[i]) ?? '',
                    headers: ApiConfig.imageHeaders,
                    fit: BoxFit.cover,
                  ),
                ),
              if (((room['photos'] as List?) ?? []).isEmpty)
                ColoredBox(
                  color: AppColors.light,
                  child: Center(
                    child: Icon(Icons.bed_outlined, size: 72, color: AppColors.primary),
                  ),
                ),
            ],
          ),
        ),
        Padding(
          padding: EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(prop['name'] as String,
                            style: Theme.of(context).textTheme.titleLarge),
                        SizedBox(height: 4),
                        Text(
                            'Kamar ${room['roomNumber']} · ${prop['city'] ?? '-'}',
                            style: TextStyle(color: AppColors.textMuted)),
                      ],
                    ),
                  ),
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: available ? AppColors.success : AppColors.danger,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(available ? 'Tersedia' : 'Tidak tersedia',
                        style: TextStyle(
                            color: AppColors.surface(context),
                            fontSize: 12,
                            fontWeight: FontWeight.w600)),
                  ),
                ],
              ),
              SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.light,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(formatRupiah(room['priceMonthly'] as int),
                        style: TextStyle(
                            color: AppColors.primary,
                            fontSize: 26,
                            fontWeight: FontWeight.w800)),
                    SizedBox(width: 6),
                    Padding(
                      padding: EdgeInsets.only(bottom: 4),
                      child: Text('/ bulan',
                          style: TextStyle(color: AppColors.textMuted)),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 24),
              _SectionTitle('Deskripsi'),
              Text((room['description'] as String?) ?? '-',
                  style: TextStyle(height: 1.5)),
              SizedBox(height: 24),
              _SectionTitle('Fasilitas'),
              facilities.isEmpty
                  ? Text('-', style: TextStyle(color: AppColors.textMuted))
                  : Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final f in facilities)
                          Container(
                            padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: AppColors.surface(context),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.check_circle,
                                    size: 16, color: AppColors.primary),
                                SizedBox(width: 6),
                                Text(f),
                              ],
                            ),
                          ),
                      ],
                    ),
              SizedBox(height: 24),
              _SectionTitle('Informasi Properti'),
              InfoRow(label: 'Nama', value: prop['name'] as String),
              InfoRow(label: 'Alamat', value: prop['address'] as String),
              InfoRow(label: 'Kota', value: prop['city'] as String? ?? '-'),
              SizedBox(height: 16),
              if (prop['latitude'] != null && prop['longitude'] != null)
                SizedBox(
                  height: 200,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: GoogleMap(
                      initialCameraPosition: CameraPosition(
                        target: LatLng(
                          (prop['latitude'] as num).toDouble(),
                          (prop['longitude'] as num).toDouble(),
                        ),
                        zoom: 16,
                      ),
                      markers: {
                        Marker(
                          markerId: MarkerId('kost'),
                          position: LatLng(
                            (prop['latitude'] as num).toDouble(),
                            (prop['longitude'] as num).toDouble(),
                          ),
                        ),
                      },
                      myLocationButtonEnabled: false,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: 10),
      child: Text(text,
          style: TextStyle(
              fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.dark)),
    );
  }
}