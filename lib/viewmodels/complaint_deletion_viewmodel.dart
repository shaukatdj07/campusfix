import 'package:flutter/foundation.dart';

import '../data/repositories/complaint_deletion_repository.dart';
import '../data/repositories/complaint_repository.dart';
import '../models/complaint.dart';
import '../models/complaint_workflow.dart';

/// Deleting one complaint, as a student or as an admin.
class ComplaintDeletionViewModel extends ChangeNotifier {
  ComplaintDeletionViewModel(
    this._repository,
    this._actorId, {
    required this.asAdmin,
  });

  final ComplaintDeletionRepository _repository;
  final String _actorId;
  final bool asAdmin;

  bool _isBusy = false;
  bool get isBusy => _isBusy;

  bool canDelete(Complaint c) => asAdmin
      ? ComplaintWorkflow.canAdminDelete(
          hasCombinedReports: c.linkedComplaintIds.isNotEmpty)
      : ComplaintWorkflow.canStudentDelete(c.status, isLinked: c.isLinked);

  /// Returns null on success or a message to show.
  Future<String?> delete(Complaint c) async {
    if (!canDelete(c)) return 'This complaint cannot be deleted.';
    if (_isBusy) return 'Please wait a moment.';

    _isBusy = true;
    notifyListeners();
    try {
      await _repository.deleteComplaint(
        c,
        actorId: _actorId,
        asAdmin: asAdmin,
      );
      return null;
    } on ComplaintException catch (e) {
      return e.message;
    } catch (e) {
      debugPrint('Deleting complaint failed: $e');
      return 'Could not delete the complaint. Please try again.';
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }
}
