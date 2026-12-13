import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../config/api_config.dart';
import '../config/theme/app_colors.dart';

class DocumentPickerField extends StatefulWidget {
  final String label;
  final String helper;
  final String? initialUrl;
  final ValueChanged<String?>? onChanged;

  const DocumentPickerField({
    super.key,
    required this.label,
    this.helper = 'Format JPG/PNG, maksimal 2 MB',
    this.initialUrl,
    this.onChanged,
  });

  @override
  State<DocumentPickerField> createState() => _DocumentPickerFieldState();
}

class _DocumentPickerFieldState extends State<DocumentPickerField> {
  final _picker = ImagePicker();
  XFile? _file;
  String? _error;

  Future<void> _pick(ImageSource source) async {
    final picked = await _picker.pickImage(
      source: source,
      maxWidth: 1600,
      imageQuality: 80,
    );
    if (picked == null) return;

    final size = await picked.length();
    if (size > 2 * 1024 * 1024) {
      setState(() {
        _file = null;
        _error = 'Ukuran file maksimal 2 MB.';
      });
      widget.onChanged?.call(null);
      return;
    }
    setState(() {
      _file = picked;
      _error = null;
    });
    widget.onChanged?.call(picked.path);
  }

  void _showSources() {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(Icons.photo_camera_outlined),
              title: Text('Ambil dari Kamera'),
              onTap: () {
                Navigator.pop(ctx);
                _pick(ImageSource.camera);
              },
            ),
            ListTile(
              leading: Icon(Icons.photo_library_outlined),
              title: Text('Pilih dari Galeri'),
              onTap: () {
                Navigator.pop(ctx);
                _pick(ImageSource.gallery);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _preview() {
    if (_file != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.file(File(_file!.path), fit: BoxFit.contain,),
      );
    }
    final url = ApiConfig.fileUrl(widget.initialUrl);
    if (url != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.network(
          url,
          headers: ApiConfig.imageHeaders,
          fit: BoxFit.contain,
          errorBuilder: (_, __, ___) => Center(
            child: Icon(Icons.broken_image_outlined, color: AppColors.textMuted),
          ),
        ),
      );
    }
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.add_a_photo_outlined, size: 32, color: AppColors.primary),
        SizedBox(height: 8),
        Text('Ketuk untuk memilih foto',
            style: TextStyle(color: AppColors.textMuted)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(widget.label,
            style: TextStyle(
                fontWeight: FontWeight.w600, color: AppColors.dark)),
        SizedBox(height: 8),
        InkWell(
          onTap: _showSources,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            height: 150,
            width: double.infinity,
            decoration: BoxDecoration(
              color: AppColors.light,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: _preview(),
          ),
        ),
        SizedBox(height: 6),
        Text(
          _error ?? widget.helper,
          style: TextStyle(
            fontSize: 12,
            color: _error != null ? AppColors.danger : AppColors.textMuted,
          ),
        ),
      ],
    );
  }
}