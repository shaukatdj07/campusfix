import 'complaint_status.dart';

/// A change by department staff: accept work, add a progress note, or resolve.
class WorkUpdate {
  const WorkUpdate({
    required this.complaintId,
    required this.expectedStatus,
    required this.newStatus,
    required this.remarks,
    this.resolutionImagePaths = const [],
  });

  final String complaintId;

  /// The status the staff member was looking at. If the stored status differs,
  /// the update is refused instead of overwriting another change.
  final ComplaintStatus expectedStatus;

  /// Same as [expectedStatus] for a progress note.
  final ComplaintStatus newStatus;
  final String remarks;

  /// Local photo files, uploaded when the complaint is resolved.
  final List<String> resolutionImagePaths;
}
