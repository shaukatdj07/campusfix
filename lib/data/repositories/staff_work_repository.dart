import '../../models/complaint.dart';
import '../../models/work_update.dart';

abstract class StaffWorkRepository {
  /// Real-time queue of one department: highest priority first, then oldest.
  /// Emits a [ComplaintException] on failure.
  Stream<List<Complaint>> watchDepartmentComplaints(String departmentId);

  /// Uploads resolution photos (if any), then applies the update and writes its
  /// history entry in one transaction. Throws [ComplaintException].
  Future<void> applyUpdate(WorkUpdate update, {required String staffId});
}
