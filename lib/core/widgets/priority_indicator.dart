import 'package:flutter/material.dart';

import '../../models/complaint_priority.dart';
import '../theme/app_colors.dart';

/// Flag icon with the priority label. Only Critical uses the error color.
class PriorityIndicator extends StatelessWidget {
  const PriorityIndicator({super.key, required this.priority});

  final ComplaintPriority priority;

  @override
  Widget build(BuildContext context) {
    final color = switch (priority) {
      ComplaintPriority.critical => AppColors.error,
      ComplaintPriority.high => AppColors.textPrimary,
      _ => AppColors.textSecondary,
    };
    final weight = priority == ComplaintPriority.low
        ? FontWeight.w500
        : FontWeight.w700;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.flag_outlined, size: 16, color: color),
        const SizedBox(width: 4),
        Text(
          priority.label,
          style: TextStyle(fontSize: 12, fontWeight: weight, color: color),
        ),
      ],
    );
  }
}
