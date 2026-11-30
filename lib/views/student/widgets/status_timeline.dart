import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../models/status_history_entry.dart';

/// Vertical timeline, oldest entry first. The latest entry is highlighted.
class StatusTimeline extends StatelessWidget {
  const StatusTimeline({super.key, required this.entries});

  final List<StatusHistoryEntry> entries;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < entries.length; i++)
          _TimelineItem(
            entry: entries[i],
            isLatest: i == entries.length - 1,
            isLast: i == entries.length - 1,
          ),
      ],
    );
  }
}

class _TimelineItem extends StatelessWidget {
  const _TimelineItem({
    required this.entry,
    required this.isLatest,
    required this.isLast,
  });

  final StatusHistoryEntry entry;
  final bool isLatest;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 24,
            child: Column(
              children: [
                const SizedBox(height: 4),
                Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isLatest ? AppColors.accent : AppColors.secondary,
                    border: Border.all(
                      color: isLatest ? AppColors.accent : AppColors.border,
                      width: 2,
                    ),
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(width: 2, color: AppColors.border),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(entry.newStatus.label,
                      style: isLatest
                          ? theme.textTheme.titleMedium
                          : theme.textTheme.bodyLarge
                              ?.copyWith(fontWeight: FontWeight.w600)),
                  if (entry.remarks.trim().isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(entry.remarks, style: theme.textTheme.bodyLarge),
                  ],
                  const SizedBox(height: 2),
                  Text(DateFormatter.dateTime(entry.timestamp),
                      style: theme.textTheme.bodyMedium),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
