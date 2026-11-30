import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../models/complaint_status.dart';

/// Horizontally scrolling status filter. "All" clears the filter.
class StatusFilterChips extends StatelessWidget {
  const StatusFilterChips({
    super.key,
    required this.total,
    required this.counts,
    required this.selected,
    required this.onSelected,
    this.statuses = ComplaintStatus.values,
  });

  /// Statuses shown as chips. Staff only need a few of them.
  final List<ComplaintStatus> statuses;
  final int total;
  final Map<ComplaintStatus, int> counts;
  final ComplaintStatus? selected;
  final ValueChanged<ComplaintStatus?> onSelected;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          _chip('All', total, selected == null, () => onSelected(null)),
          for (final status in statuses) ...[
            const SizedBox(width: 8),
            _chip(
              status.label,
              counts[status] ?? 0,
              selected == status,
              () => onSelected(status),
            ),
          ],
        ],
      ),
    );
  }

  Widget _chip(String label, int count, bool isSelected, VoidCallback onTap) {
    return ChoiceChip(
      label: Text('$label $count'),
      selected: isSelected,
      onSelected: (_) => onTap(),
      showCheckmark: false,
      elevation: 0,
      pressElevation: 0,
      shadowColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      backgroundColor: AppColors.surface,
      selectedColor: AppColors.secondary,
      side: BorderSide(
        color: isSelected ? AppColors.accent : AppColors.border,
      ),
      shape: const RoundedRectangleBorder(borderRadius: AppTheme.borderRadius),
      labelStyle: TextStyle(
        color: AppColors.textPrimary,
        fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
      ),
    );
  }
}
