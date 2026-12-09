import 'package:flutter/material.dart';

import '../../models/complaint_priority.dart';
import '../../models/complaint_status.dart';

class TonePalette {
  const TonePalette(this.foreground, this.background);
  final Color foreground;
  final Color background;
}


abstract final class StatusColors {
  static TonePalette ofStatus(ComplaintStatus status) => switch (status) {
        ComplaintStatus.pending =>
          const TonePalette(Color(0xFFB76E00), Color(0xFFFFF3DC)),
        ComplaintStatus.underReview =>
          const TonePalette(Color(0xFF4B52D8), Color(0xFFECEDFF)),
        ComplaintStatus.assigned =>
          const TonePalette(Color(0xFF0B7C8C), Color(0xFFDDF4F7)),
        ComplaintStatus.inProgress =>
          const TonePalette(Color(0xFF1B4DDB), Color(0xFFE3ECFF)),
        ComplaintStatus.resolved =>
          const TonePalette(Color(0xFF17805A), Color(0xFFDFF5EB)),
        ComplaintStatus.rejected =>
          const TonePalette(Color(0xFFC23B3B), Color(0xFFFDE7E7)),
      };

  static IconData iconOfStatus(ComplaintStatus status) => switch (status) {
        ComplaintStatus.pending => Icons.schedule_rounded,
        ComplaintStatus.underReview => Icons.manage_search_rounded,
        ComplaintStatus.assigned => Icons.assignment_ind_outlined,
        ComplaintStatus.inProgress => Icons.engineering_outlined,
        ComplaintStatus.resolved => Icons.check_circle_outline_rounded,
        ComplaintStatus.rejected => Icons.cancel_outlined,
      };

  static TonePalette ofPriority(ComplaintPriority priority) =>
      switch (priority) {
        ComplaintPriority.critical =>
          const TonePalette(Color(0xFFC23B3B), Color(0xFFFDE7E7)),
        ComplaintPriority.high =>
          const TonePalette(Color(0xFFB76E00), Color(0xFFFFF3DC)),
        ComplaintPriority.medium =>
          const TonePalette(Color(0xFF1B4DDB), Color(0xFFE3ECFF)),
        ComplaintPriority.low =>
          const TonePalette(Color(0xFF5B6880), Color(0xFFEDF1F8)),
      };
}
