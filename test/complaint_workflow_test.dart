import 'package:campusfix/models/complaint_status.dart';
import 'package:campusfix/models/complaint_workflow.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('admin actions', () {
    test('review starts only from Pending', () {
      expect(ComplaintWorkflow.canStartReview(ComplaintStatus.pending), isTrue);
      expect(ComplaintWorkflow.canStartReview(ComplaintStatus.underReview), isFalse);
    });

    test('reject is allowed before assignment only', () {
      expect(ComplaintWorkflow.canReject(ComplaintStatus.pending), isTrue);
      expect(ComplaintWorkflow.canReject(ComplaintStatus.underReview), isTrue);
      expect(ComplaintWorkflow.canReject(ComplaintStatus.assigned), isFalse);
    });

    test('assign needs Under Review and reroute needs Assigned', () {
      expect(ComplaintWorkflow.canAssign(ComplaintStatus.underReview), isTrue);
      expect(ComplaintWorkflow.canAssign(ComplaintStatus.pending), isFalse);
      expect(ComplaintWorkflow.canReroute(ComplaintStatus.assigned), isTrue);
      expect(ComplaintWorkflow.canReroute(ComplaintStatus.inProgress), isFalse);
    });

    test('closed complaints cannot change priority', () {
      expect(ComplaintWorkflow.canChangePriority(ComplaintStatus.inProgress), isTrue);
      expect(ComplaintWorkflow.canChangePriority(ComplaintStatus.resolved), isFalse);
      expect(ComplaintWorkflow.canChangePriority(ComplaintStatus.rejected), isFalse);
    });
  });

  group('staff actions', () {
    test('accept from Assigned, note and resolve from In Progress', () {
      expect(ComplaintWorkflow.canAccept(ComplaintStatus.assigned), isTrue);
      expect(ComplaintWorkflow.canAccept(ComplaintStatus.inProgress), isFalse);
      expect(ComplaintWorkflow.canAddNote(ComplaintStatus.inProgress), isTrue);
      expect(ComplaintWorkflow.canResolve(ComplaintStatus.inProgress), isTrue);
      expect(ComplaintWorkflow.canResolve(ComplaintStatus.assigned), isFalse);
    });
  });

  group('feedback and recheck', () {
    test('feedback only after resolution and only once', () {
      expect(ComplaintWorkflow.canGiveFeedback(ComplaintStatus.resolved, hasFeedback: false), isTrue);
      expect(ComplaintWorkflow.canGiveFeedback(ComplaintStatus.resolved, hasFeedback: true), isFalse);
      expect(ComplaintWorkflow.canGiveFeedback(ComplaintStatus.assigned, hasFeedback: false), isFalse);
    });

    test('one recheck, before rating, and not for combined reports', () {
      bool can({int count = 0, bool rated = false, bool linked = false}) =>
          ComplaintWorkflow.canRequestRecheck(
            ComplaintStatus.resolved,
            recheckCount: count,
            hasFeedback: rated,
            isLinked: linked,
          );

      expect(can(), isTrue);
      expect(can(count: 1), isFalse);
      expect(can(rated: true), isFalse);
      expect(can(linked: true), isFalse);
    });
  });
}
