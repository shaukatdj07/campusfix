import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../models/complaint_status.dart';

class StatusFilterChips extends StatelessWidget {
  const StatusFilterChips({
    super.key,
    required this.total,
    required this.counts,
    required this.selected,
    required this.onSelected,
    this.statuses = ComplaintStatus.values,
  });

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
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
            decoration: BoxDecoration(
              color: isSelected ? const Color(0x33FFFFFF) : AppColors.secondary,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              '$count',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: isSelected ? Colors.white : AppColors.navyLight,
              ),
            ),
          ),
        ],
      ),
      selected: isSelected,
      onSelected: (_) => onTap(),
      showCheckmark: false,
      elevation: 0,
      pressElevation: 0,
      shadowColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      backgroundColor: AppColors.surface,
      selectedColor: AppColors.navy,
      shape: StadiumBorder(
        side: BorderSide(
          color: isSelected ? AppColors.navy : AppColors.border,
        ),
      ),
      labelStyle: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: isSelected ? Colors.white : AppColors.textPrimary,
      ),
    );
  }
}
