import 'package:flutter/material.dart';
import '../config/theme/app_colors.dart';

class FilterChips extends StatelessWidget {
  // Setiap opsi: (teks yang tampil, nilai filter). Nilai null = "Semua".
  final List<(String, String?)> options;
  final String? selected;
  final void Function(String?) onChanged;

  const FilterChips({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: 20),
        children: [
          for (final o in options)
            Padding(
              padding: EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(o.$1),
                selected: selected == o.$2,
                showCheckmark: false,
                selectedColor: AppColors.primary,
                backgroundColor: AppColors.surface(context),
                side: BorderSide(color: AppColors.border),
                labelStyle: TextStyle(
                  color: selected == o.$2 ? AppColors.surface(context) : AppColors.dark,
                  fontWeight: FontWeight.w600,
                ),
                onSelected: (_) => onChanged(o.$2),
              ),
            ),
        ],
      ),
    );
  }
}