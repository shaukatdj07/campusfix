import 'complaint.dart';
import 'complaint_priority.dart';
import 'complaint_workflow.dart';

/// Resolution targets. A complaint is overdue when it is still open after the
/// target for its priority has passed, counted from submission.
/// The SRS does not define these targets, so they are proposals to confirm.
abstract final class SlaPolicy {
  static const Map<ComplaintPriority, int> targetHours = {
    ComplaintPriority.critical: 24,
    ComplaintPriority.high: 48,
    ComplaintPriority.medium: 72,
    ComplaintPriority.low: 120,
  };

  static int targetFor(ComplaintPriority priority) =>
      targetHours[priority] ?? 72;

  /// How long past its target [c] is, or null if it is not overdue.
  /// Duplicate reports follow their main ticket, so only main tickets count.
  static Duration? overdueBy(Complaint c, DateTime now) {
    if (ComplaintWorkflow.isFinal(c.status) || c.parentComplaintId != null) {
      return null;
    }
    final due = c.createdAt.add(Duration(hours: targetFor(c.priority)));
    return now.isAfter(due) ? now.difference(due) : null;
  }

  static bool isOverdue(Complaint c, DateTime now) => overdueBy(c, now) != null;
}
