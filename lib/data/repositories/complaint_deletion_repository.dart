import '../../models/complaint.dart';

abstract class ComplaintDeletionRepository {
  /// Deletes the complaint with its timeline and photos. A student may delete
  /// their own Pending report, an admin may delete any ticket without combined
  /// reports. Needs a connection. Throws a [ComplaintException].
  Future<void> deleteComplaint(
    Complaint complaint, {
    required String actorId,
    required bool asAdmin,
  });
}
