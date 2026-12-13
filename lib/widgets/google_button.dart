import 'package:flutter/material.dart';
import '../config/theme/app_colors.dart';

class GoogleButton extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;

  const GoogleButton({super.key, required this.label, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(48),
        foregroundColor: AppColors.dark,
        backgroundColor: AppColors.surface(context),
        side: BorderSide(color: AppColors.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      onPressed: onPressed,
      icon: const Icon(Icons.g_mobiledata, size: 30, color: Colors.red),
      label: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
    );
  }
}