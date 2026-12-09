import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/status_colors.dart';
import '../../../core/widgets/animated_count.dart';
import '../../../models/complaint_status.dart';


class StatusTileGrid extends StatelessWidget {
  const StatusTileGrid({
    super.key,
    required this.counts,
    required this.selected,
    required this.onSelected,
  });

  final Map<ComplaintStatus, int> counts;
  final ComplaintStatus? selected;
  final ValueChanged<ComplaintStatus?> onSelected;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = (constraints.maxWidth - 12) / 2;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final status in ComplaintStatus.values)
              SizedBox(
                width: width,
                child: _Tile(
                  status: status,
                  count: counts[status] ?? 0,
                  isSelected: selected == status,
                  onTap: () => onSelected(status),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.status,
    required this.count,
    required this.isSelected,
    required this.onTap,
  });

  final ComplaintStatus status;
  final int count;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = StatusColors.ofStatus(status);

    return Semantics(
      button: true,
      selected: isSelected,
      label: '${status.label}: $count',
      child: Material(
        color: palette.background,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: isSelected ? palette.foreground : Colors.transparent,
                width: 1.6,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: const BoxDecoration(
                    color: AppColors.surface,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(StatusColors.iconOfStatus(status),
                      size: 20, color: palette.foreground),
                ),
                const SizedBox(height: 12),
                AnimatedCount(
                  value: count,
                  style: theme.textTheme.headlineMedium,
                ),
                const SizedBox(height: 2),
                Text(
                  status.label,
                  style: theme.textTheme.labelMedium
                      ?.copyWith(color: palette.foreground),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
