import '../core/constants/app_config.dart';
import 'complaint_status.dart';

/// Which actions an admin may take at each status. Staff moves (In Progress,
/// Resolved) belong to the staff feature. These rules are mirrored in
/// firestore.rules, which is the real enforcement.
abstract final class ComplaintWorkflow {
  static bool isFinal(ComplaintStatus s) =>
      s == ComplaintStatus.resolved || s == ComplaintStatus.rejected;

  static bool canStartReview(ComplaintStatus s) => s == ComplaintStatus.pending;

  static bool canReject(ComplaintStatus s) =>
      s == ComplaintStatus.pending || s == ComplaintStatus.underReview;

  static bool canAssign(ComplaintStatus s) => s == ComplaintStatus.underReview;

  static bool canReroute(ComplaintStatus s) => s == ComplaintStatus.assigned;

  static bool canChangePriority(ComplaintStatus s) => !isFinal(s);

  // Department staff moves.
  static bool canAccept(ComplaintStatus s) => s == ComplaintStatus.assigned;

  static bool canAddNote(ComplaintStatus s) => s == ComplaintStatus.inProgress;

  static bool canResolve(ComplaintStatus s) => s == ComplaintStatus.inProgress;

  // Student moves after resolution.
  static bool canGiveFeedback(ComplaintStatus s, {required bool hasFeedback}) =>
      s == ComplaintStatus.resolved && !hasFeedback;

  static bool canRequestRecheck(
    ComplaintStatus s, {
    required int recheckCount,
    required bool hasFeedback,
    bool isLinked = false,
  }) =>
      s == ComplaintStatus.resolved &&
      !hasFeedback &&
      !isLinked &&
      recheckCount < AppConfig.maxRechecks;

  // Deleting. A student may delete their own report only while it is Pending
  // and not combined with another. An admin may delete any ticket that has no
  // combined reports left.
  static bool canStudentDelete(ComplaintStatus s, {required bool isLinked}) =>
      s == ComplaintStatus.pending && !isLinked;

  static bool canAdminDelete({required bool hasCombinedReports}) =>
      true;
}
