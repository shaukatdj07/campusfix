import 'complaint_priority.dart';
import 'complaint_status.dart';

/// An admin change to a complaint. The target values are always complete;
/// unchanged fields simply repeat their current value.
class ComplaintUpdate {
  const ComplaintUpdate({
    required this.complaintId,
    required this.expectedStatus,
    required this.newStatus,
    required this.priority,
    required this.assignedDepartmentId,
    required this.remarks,
  });

  final String complaintId;

  /// The status the admin was looking at. If the stored status differs, the
  /// update is refused instead of overwriting someone else's change.
  final ComplaintStatus expectedStatus;
  final ComplaintStatus newStatus;
  final ComplaintPriority priority;
  final String? assignedDepartmentId;
  final String remarks;
}
