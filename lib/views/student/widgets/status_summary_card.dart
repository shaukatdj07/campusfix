import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../models/complaint_status.dart';

/// One card listing the count for each status. Tapping a row filters by it.
class StatusSummaryCard extends StatelessWidget {
  const StatusSummaryCard({
    super.key,
    required this.total,
    required this.counts,
    required this.selected,
    required this.onSelected,
  });

  final int total;
  final Map<ComplaintStatus, int> counts;
  final ComplaintStatus? selected;
  final ValueChanged<ComplaintStatus?> onSelected;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[
      _SummaryRow(
        label: 'All complaints',
        count: total,
        isSelected: selected == null,
        onTap: () => onSelected(null),
      ),
      for (final status in ComplaintStatus.values) ...[
        const Divider(),
        _SummaryRow(
          label: status.label,
          count: counts[status] ?? 0,
          isSelected: selected == status,
          onTap: () => onSelected(status),
        ),
      ],
    ];

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(children: rows),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.count,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      child: Container(
        color: isSelected ? AppColors.secondary : Colors.transparent,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: isSelected
                    ? theme.textTheme.titleMedium
                    : theme.textTheme.bodyLarge,
              ),
            ),
            Text('$count', style: theme.textTheme.titleMedium),
          ],
        ),
      ),
    );
  }
}
