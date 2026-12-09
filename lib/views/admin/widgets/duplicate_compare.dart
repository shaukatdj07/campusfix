import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../models/complaint.dart';

/// Two tickets side by side so the admin can judge whether they match.
class DuplicateCompare extends StatelessWidget {
  const DuplicateCompare({
    super.key,
    required this.thisTicket,
    required this.otherTicket,
  });

  final Complaint thisTicket;
  final Complaint otherTicket;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: _Side(
            heading: 'This ticket',
            complaint: thisTicket,
            highlight: true,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(child: _Side(heading: 'Other ticket', complaint: otherTicket)),
      ],
    );
  }
}

class _Side extends StatelessWidget {
  const _Side({
    required this.heading,
    required this.complaint,
    this.highlight = false,
  });

  final String heading;
  final Complaint complaint;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    Widget field(String label, Widget value) => Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: theme.textTheme.bodyMedium),
              const SizedBox(height: 2),
              value,
            ],
          ),
        );

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: AppTheme.borderRadius,
        border: Border.all(
          color: highlight ? AppColors.accent : AppColors.border,
          width: highlight ? 1.6 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(heading, style: theme.textTheme.titleMedium),
          const SizedBox(height: 12),
          field('Ticket',
              Text(complaint.id, style: theme.textTheme.bodyLarge)),
          field('Status', StatusBadge(status: complaint.status)),
          field(
              'Submitted',
              Text(DateFormatter.dateTime(complaint.createdAt),
                  style: theme.textTheme.bodyLarge)),
          field(
              'Title',
              Text(complaint.title,
                  style: theme.textTheme.bodyLarge,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis)),
          if (complaint.description.trim().isNotEmpty)
            field(
                'Description',
                Text(complaint.description,
                    style: theme.textTheme.bodyLarge,
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis)),
        ],
      ),
    );
  }
}
