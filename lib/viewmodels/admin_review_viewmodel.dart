import 'package:flutter/foundation.dart';

import '../data/repositories/admin_complaint_repository.dart';
import '../data/repositories/complaint_repository.dart';
import '../models/complaint.dart';
import '../models/complaint_priority.dart';
import '../models/complaint_status.dart';
import '../models/complaint_update.dart';
import '../models/complaint_workflow.dart';

/// Admin actions on one complaint. Every method returns null on success or a
/// message to show the admin.
class AdminReviewViewModel extends ChangeNotifier {
  AdminReviewViewModel(this._repository, this._adminId);

  static const String _notAllowed =
      'This action is not available for the current status.';

  final AdminComplaintRepository _repository;
  final String _adminId;

  bool _isBusy = false;
  bool get isBusy => _isBusy;

  Future<String?> startReview(Complaint c) {
    if (!ComplaintWorkflow.canStartReview(c.status)) {
      return Future.value(_notAllowed);
    }
    return _apply(
      c,
      newStatus: ComplaintStatus.underReview,
      priority: c.priority,
      departmentId: c.assignedDepartmentId,
      remarks: 'Report verified. Review started.',
    );
  }

  Future<String?> reject(Complaint c, String reason) {
    if (!ComplaintWorkflow.canReject(c.status)) {
      return Future.value(_notAllowed);
    }
    return _apply(
      c,
      newStatus: ComplaintStatus.rejected,
      priority: c.priority,
      departmentId: c.assignedDepartmentId,
      remarks: 'Rejected: ${reason.trim()}',
    );
  }

  Future<String?> assign(
    Complaint c, {
    required String departmentId,
    required String departmentName,
    required ComplaintPriority priority,
  }) {
    if (!ComplaintWorkflow.canAssign(c.status)) {
      return Future.value(_notAllowed);
    }
    return _apply(
      c,
      newStatus: ComplaintStatus.assigned,
      priority: priority,
      departmentId: departmentId,
      remarks: 'Assigned to $departmentName.',
    );
  }

  Future<String?> reroute(
    Complaint c, {
    required String departmentId,
    required String departmentName,
  }) {
    if (!ComplaintWorkflow.canReroute(c.status)) {
      return Future.value(_notAllowed);
    }
    return _apply(
      c,
      newStatus: c.status,
      priority: c.priority,
      departmentId: departmentId,
      remarks: 'Rerouted to $departmentName.',
    );
  }

  Future<String?> changePriority(Complaint c, ComplaintPriority priority) {
    if (!ComplaintWorkflow.canChangePriority(c.status)) {
      return Future.value(_notAllowed);
    }
    return _apply(
      c,
      newStatus: c.status,
      priority: priority,
      departmentId: c.assignedDepartmentId,
      remarks:
          'Priority changed from ${c.priority.label} to ${priority.label}.',
    );
  }

  Future<String?> _apply(
    Complaint c, {
    required ComplaintStatus newStatus,
    required ComplaintPriority priority,
    required String? departmentId,
    required String remarks,
  }) async {
    if (_isBusy) return 'Please wait a moment.';
    _isBusy = true;
    notifyListeners();
    try {
      await _repository.applyUpdate(
        ComplaintUpdate(
          complaintId: c.id,
          expectedStatus: c.status,
          newStatus: newStatus,
          priority: priority,
          assignedDepartmentId: departmentId,
          remarks: remarks,
        ),
        adminId: _adminId,
      );
      return null;
    } on ComplaintException catch (e) {
      return e.message;
    } catch (e) {
      debugPrint('Admin update failed: $e');
      return 'Could not save the change. Please try again.';
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }
}
