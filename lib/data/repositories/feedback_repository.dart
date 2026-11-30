import '../../models/complaint_feedback.dart';

abstract class FeedbackRepository {
  /// Real-time feedback for one complaint. Emits null while there is none.
  /// Emits a [ComplaintException] on failure.
  Stream<ComplaintFeedback?> watchFeedback(String complaintId);

  /// Saves the rating. Returns true when the server did not confirm in time and
  /// Firestore will send it later. Throws [ComplaintException].
  Future<bool> submitFeedback({
    required String complaintId,
    required String studentId,
    required int rating,
    required String message,
  });

  /// Sends a resolved complaint back for review, with a history entry.
  /// Needs a connection. Throws [ComplaintException].
  Future<void> requestRecheck({
    required String complaintId,
    required String studentId,
    required String reason,
  });
}
