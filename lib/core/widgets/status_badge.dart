import 'package:flutter/material.dart';

import '../../models/complaint_status.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Resolved uses the accent, Rejected uses the error color, and every other
/// status uses the neutral secondary surface.
class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.status});

  final ComplaintStatus status;

  @override
  Widget build(BuildContext context) {
    final (Color background, Color foreground, Color border) = switch (status) {
      ComplaintStatus.resolved => (
          AppColors.accent,
          AppColors.onAccent,
          AppColors.accent
        ),
      ComplaintStatus.rejected => (
          AppColors.surface,
          AppColors.error,
          AppColors.error
        ),
      _ => (AppColors.secondary, AppColors.textPrimary, AppColors.border),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: AppTheme.borderRadius,
        border: Border.all(color: border),
      ),
      child: Text(
        status.label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: foreground,
        ),
      ),
    );
  }
}
