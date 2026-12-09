import 'package:flutter/material.dart';

import '../../models/complaint_priority.dart';
import '../theme/status_colors.dart';

/// Small pill with a flag and the priority label.
class PriorityIndicator extends StatelessWidget {
  const PriorityIndicator({super.key, required this.priority});

  final ComplaintPriority priority;

  @override
  Widget build(BuildContext context) {
    final palette = StatusColors.ofPriority(priority);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: palette.background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.flag_rounded, size: 14, color: palette.foreground),
          const SizedBox(width: 4),
          Text(
            priority.label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: palette.foreground,
            ),
          ),
        ],
      ),
    );
  }
}
