import 'package:campusfix/models/analytics.dart';
import 'package:campusfix/models/analytics_calculator.dart';
import 'package:campusfix/models/complaint_feedback.dart';
import 'package:campusfix/models/complaint_priority.dart';
import 'package:campusfix/models/complaint_status.dart';
import 'package:campusfix/models/sla_policy.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/complaint_factory.dart';

void main() {
  final now = DateTime(2026, 11, 20, 12);

  group('SlaPolicy', () {
    test('targets follow priority', () {
      expect(SlaPolicy.targetFor(ComplaintPriority.critical), 24);
      expect(SlaPolicy.targetFor(ComplaintPriority.medium), 72);
    });

    test('an open complaint is overdue after its target', () {
      final late = makeComplaint(createdAt: now.subtract(const Duration(hours: 73)));
      final onTime = makeComplaint(createdAt: now.subtract(const Duration(hours: 71)));

      expect(SlaPolicy.isOverdue(late, now), isTrue);
      expect(SlaPolicy.overdueBy(late, now), const Duration(hours: 1));
      expect(SlaPolicy.isOverdue(onTime, now), isFalse);
    });

    test('critical complaints are overdue sooner', () {
      final c = makeComplaint(
        priority: ComplaintPriority.critical,
        createdAt: now.subtract(const Duration(hours: 25)),
      );
      expect(SlaPolicy.isOverdue(c, now), isTrue);
    });

    test('closed complaints and combined reports are never overdue', () {
      final old = now.subtract(const Duration(days: 30));
      expect(SlaPolicy.isOverdue(makeComplaint(status: ComplaintStatus.resolved, createdAt: old), now), isFalse);
      expect(SlaPolicy.isOverdue(makeComplaint(status: ComplaintStatus.rejected, createdAt: old), now), isFalse);
      expect(SlaPolicy.isOverdue(makeComplaint(parentComplaintId: 'CF2026ZZZZZZ', createdAt: old), now), isFalse);
    });
  });

  group('AnalyticsCalculator', () {
    final c1 = makeComplaint(
      id: 'CF2026AAAAAA',
      categoryId: 'electricity',
      createdAt: DateTime(2026, 11, 18, 12),
    );
    final c2 = makeComplaint(
      id: 'CF2026BBBBBB',
      categoryId: 'water',
      status: ComplaintStatus.resolved,
      assignedDepartmentId: 'plumbing',
      createdAt: DateTime(2026, 11, 10, 12),
    );
    final c3 = makeComplaint(
      id: 'CF2026CCCCCC',
      categoryId: 'it-wifi',
      status: ComplaintStatus.rejected,
      createdAt: DateTime(2026, 11, 19, 12),
    );
    final c4 = makeComplaint(
      id: 'CF2026DDDDDD',
      categoryId: 'electricity',
      priority: ComplaintPriority.critical,
      status: ComplaintStatus.assigned,
      assignedDepartmentId: 'electrical',
      createdAt: DateTime(2026, 11, 18, 8),
    );

    final snapshot = AnalyticsSnapshot(
      complaints: [c1, c2, c3, c4],
      resolvedAt: {'CF2026BBBBBB': DateTime(2026, 11, 10, 20)},
      feedback: [
        ComplaintFeedback(
            complaintId: 'CF2026BBBBBB', studentId: 's1', rating: 5, message: '',
            createdAt: DateTime(2026, 11, 11)),
        ComplaintFeedback(
            complaintId: 'x', studentId: 's2', rating: 3, message: '',
            createdAt: DateTime(2026, 11, 12)),
      ],
    );

    test('counts statuses and categories for all time', () {
      final report = AnalyticsCalculator.build(snapshot, AnalyticsRange.allTime, now);

      expect(report.total, 4);
      expect(report.open, 2);
      expect(report.resolved, 1);
      expect(report.rejected, 1);
      expect(report.resolutionRate, 0.25);
      expect(report.categoryCounts.first.key, 'electricity');
      expect(report.categoryCounts.first.value, 2);
    });

    test('average resolution time uses submission to the last Resolved entry', () {
      final report = AnalyticsCalculator.build(snapshot, AnalyticsRange.allTime, now);

      expect(report.averageResolutionHours, 8);
      expect(report.resolutionSamples, 1);
    });

    test('lists overdue main tickets with how late they are', () {
      final report = AnalyticsCalculator.build(snapshot, AnalyticsRange.allTime, now);

      expect(report.overdue.map((c) => c.id), ['CF2026DDDDDD']);
      expect(report.overdueBy['CF2026DDDDDD'], const Duration(hours: 28));
    });

    test('the date range limits counts but not the overdue list', () {
      final report = AnalyticsCalculator.build(snapshot, AnalyticsRange.last7Days, now);

      expect(report.total, 3);
      expect(report.resolved, 0);
      expect(report.averageResolutionHours, isNull);
      expect(report.overdue.length, 1);
    });

    test('summarizes department workload', () {
      final report = AnalyticsCalculator.build(snapshot, AnalyticsRange.allTime, now);
      final electrical = report.departments.firstWhere((d) => d.departmentId == 'electrical');
      final plumbing = report.departments.firstWhere((d) => d.departmentId == 'plumbing');

      expect(electrical.active, 1);
      expect(electrical.overdue, 1);
      expect(plumbing.active, 0);
      expect(plumbing.resolved, 1);
      expect(plumbing.averageResolutionHours, 8);
    });

    test('summarizes ratings', () {
      final report = AnalyticsCalculator.build(snapshot, AnalyticsRange.allTime, now);

      expect(report.ratingCount, 2);
      expect(report.ratingAverage, 4);
      expect(report.ratingDistribution, [0, 0, 1, 0, 1]);
    });

    test('combined reports do not add workload', () {
      final child = makeComplaint(
        id: 'CF2026EEEEEE',
        parentComplaintId: 'CF2026DDDDDD',
        status: ComplaintStatus.assigned,
        assignedDepartmentId: 'electrical',
        createdAt: DateTime(2026, 11, 18, 9),
      );
      final withChild = AnalyticsSnapshot(
        complaints: [c4, child],
        resolvedAt: const {},
        feedback: const [],
      );

      final report = AnalyticsCalculator.build(withChild, AnalyticsRange.allTime, now);

      expect(report.total, 2);
      expect(report.departments.single.active, 1);
      expect(report.overdue.length, 1);
    });
  });
}
