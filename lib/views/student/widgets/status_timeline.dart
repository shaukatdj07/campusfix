import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/status_colors.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../models/complaint_status.dart';
import '../../../models/status_history_entry.dart';


class StatusTimeline extends StatelessWidget {
  const StatusTimeline({super.key, required this.entries});

  final List<StatusHistoryEntry> entries;

  static ComplaintStatus? _nextAfter(ComplaintStatus s) => switch (s) {
        ComplaintStatus.pending => ComplaintStatus.underReview,
        ComplaintStatus.underReview => ComplaintStatus.assigned,
        ComplaintStatus.assigned => ComplaintStatus.inProgress,
        ComplaintStatus.inProgress => ComplaintStatus.resolved,
        _ => null,
      };

  @override
  Widget build(BuildContext context) {
    final next = entries.isEmpty ? null : _nextAfter(entries.last.newStatus);

    return Column(
      children: [
        for (var i = 0; i < entries.length; i++)
          _Item(
            entry: entries[i],
            isLatest: i == entries.length - 1,
            hasNext: i != entries.length - 1 || next != null,
          ),
        if (next != null) _FutureItem(status: next),
      ],
    );
  }
}

class _Item extends StatelessWidget {
  const _Item({
    required this.entry,
    required this.isLatest,
    required this.hasNext,
  });

  final StatusHistoryEntry entry;
  final bool isLatest;
  final bool hasNext;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = StatusColors.ofStatus(entry.newStatus);
    final isDone = entry.newStatus == ComplaintStatus.resolved;
    final isRejected = entry.newStatus == ComplaintStatus.rejected;

    Widget node;
    if (isLatest && !isDone && !isRejected) {
      node = Container(
        width: 24,
        height: 24,
        decoration: BoxDecoration(
          color: AppColors.surface,
          shape: BoxShape.circle,
          border: Border.all(color: palette.foreground, width: 3),
        ),
        child: Center(
          child: Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: palette.foreground,
              shape: BoxShape.circle,
            ),
          ),
        ),
      );
    } else {
      final color = isLatest ? palette.foreground : AppColors.accent;
      node = Container(
        width: 24,
        height: 24,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        child: Icon(isRejected ? Icons.close : Icons.check,
            size: 15, color: Colors.white),
      );
    }

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 28,
            child: Column(
              children: [
                node,
                if (hasNext)
                  Expanded(
                    child: Container(
                      width: 2,
                      color: isLatest ? AppColors.border : AppColors.accent,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: hasNext ? 20 : 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.newStatus.label,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: isLatest ? palette.foreground : null,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(DateFormatter.dateTime(entry.timestamp),
                      style: theme.textTheme.bodySmall),
                  if (entry.remarks.trim().isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(entry.remarks, style: theme.textTheme.bodyMedium),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FutureItem extends StatelessWidget {
  const _FutureItem({required this.status});

  final ComplaintStatus status;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 28,
          child: Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.border, width: 2),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(status.label,
                  style: theme.textTheme.titleMedium
                      ?.copyWith(color: const Color(0xFF8FA0BE))),
              Text('Next step', style: theme.textTheme.bodySmall),
            ],
          ),
        ),
      ],
    );
  }
}
