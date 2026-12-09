import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Small neutral pill, for example "Inactive" or "Potential duplicate".
class LabelBadge extends StatelessWidget {
  const LabelBadge({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.secondary,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: AppColors.navyLight,
        ),
      ),
    );
  }
}
