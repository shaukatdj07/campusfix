import '../../models/complaint.dart';
import '../../models/complaint_update.dart';

abstract class AdminComplaintRepository {
  /// Real-time list of every complaint, newest first.
  /// Emits a [ComplaintException] on failure.
  Stream<List<Complaint>> watchAllComplaints();

  /// Applies the update and writes its history entry in one transaction. Any
  /// duplicate reports combined into this ticket follow the same change.
  /// Throws [ComplaintException] when it cannot be applied.
  Future<void> applyUpdate(ComplaintUpdate update, {required String adminId});

  /// Combines [childId] into the main ticket [parentId]. The duplicate takes
  /// the main ticket's status, priority and department. Throws
  /// [ComplaintException] when the two cannot be combined.
  Future<void> linkComplaint({
    required String childId,
    required String parentId,
    required String adminId,
  });

  /// Separates a duplicate report from its main ticket.
  Future<void> unlinkComplaint({
    required String childId,
    required String parentId,
    required String adminId,
  });
}
