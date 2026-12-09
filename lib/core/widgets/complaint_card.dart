import 'package:flutter/material.dart';

import '../../models/complaint.dart';
import '../theme/app_colors.dart';
import '../utils/date_formatter.dart';
import 'label_badge.dart';
import 'priority_indicator.dart';
import 'status_badge.dart';

class ComplaintCard extends StatelessWidget {
  const ComplaintCard({
    super.key,
    required this.complaint,
    this.categoryName,
    this.onTap,
    this.showPriority = false,
    this.labels = const [],
  });

  final Complaint complaint;
  final String? categoryName;
  final VoidCallback? onTap;
  final bool showPriority;

  /// Short neutral badges, for example "Potential duplicate".
  final List<String> labels;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final location = [
      if (complaint.building.isNotEmpty) complaint.building,
      if (complaint.roomNumber.isNotEmpty) 'Room ${complaint.roomNumber}',
    ].join(', ');
    final meta = [
      if (categoryName != null && categoryName!.isNotEmpty) categoryName!,
      DateFormatter.shortDate(complaint.createdAt),
    ].join('  |  ');

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      complaint.id,
                      style: theme.textTheme.labelMedium?.copyWith(
                        letterSpacing: 0.4,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 12),
                  StatusBadge(status: complaint.status),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                complaint.title,
                style: theme.textTheme.titleMedium,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              if (location.isNotEmpty) ...[
                const SizedBox(height: 8),
                _InfoLine(icon: Icons.place_outlined, text: location),
              ],
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: _InfoLine(
                        icon: Icons.calendar_today_outlined, text: meta),
                  ),
                  if (showPriority) ...[
                    const SizedBox(width: 12),
                    PriorityIndicator(priority: complaint.priority),
                  ],
                ],
              ),
              if (labels.isNotEmpty) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [for (final l in labels) LabelBadge(label: l)],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 15, color: AppColors.textSecondary),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: Theme.of(context).textTheme.bodySmall,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
