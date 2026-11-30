import '../../models/complaint.dart';
import '../../models/complaint_submission.dart';
import '../../models/status_history_entry.dart';

class ComplaintException implements Exception {
  const ComplaintException(this.message);
  final String message;

  @override
  String toString() => message;
}

abstract class ComplaintRepository {
  /// Real-time list of one student's complaints, newest first.
  /// Emits a [ComplaintException] on failure.
  Stream<List<Complaint>> watchStudentComplaints(String studentId);

  /// Real-time view of one complaint. Emits null if it does not exist.
  Stream<Complaint?> watchComplaint(String complaintId);

  /// Real-time audit trail of one complaint, oldest first.
  Stream<List<StatusHistoryEntry>> watchStatusHistory(String complaintId);

  /// Uploads photos, then creates the complaint and its first history entry
  /// together. Throws [ComplaintException] on failure.
  Future<SubmissionResult> submitComplaint(
    ComplaintSubmission submission, {
    required String studentId,
  });
}
