import 'package:flutter/material.dart';
import '../config/theme/app_colors.dart';

class AuthHeader extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const AuthHeader({
    super.key,
    this.icon = Icons.apartment,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: AppColors.light,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Icon(icon, color: AppColors.primary, size: 30),
        ),
        SizedBox(height: 16),
        Text(title, style: Theme.of(context).textTheme.headlineMedium),
        SizedBox(height: 8),
        Text(subtitle,
            style: TextStyle(color: AppColors.textMuted, fontSize: 15)),
      ],
    );
  }
}