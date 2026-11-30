import 'analytics.dart';
import 'complaint.dart';
import 'complaint_status.dart';
import 'complaint_workflow.dart';
import 'sla_policy.dart';

/// Turns raw data into the numbers shown on the analytics screen. Pure
/// functions of its inputs, so it is easy to test.
abstract final class AnalyticsCalculator {
  static AnalyticsReport build(
    AnalyticsSnapshot data,
    AnalyticsRange range,
    DateTime now,
  ) {
    final days = range.days;
    final since = days == null ? null : now.subtract(Duration(days: days));
    bool inRange(DateTime d) => since == null || !d.isBefore(since);

    final scoped =
        data.complaints.where((c) => inRange(c.createdAt)).toList();

    final statusCounts = {for (final s in ComplaintStatus.values) s: 0};
    final categories = <String, int>{};
    for (final c in scoped) {
      statusCounts[c.status] = (statusCounts[c.status] ?? 0) + 1;
      categories[c.categoryId] = (categories[c.categoryId] ?? 0) + 1;
    }
    final categoryCounts = categories.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final resolvedCount = statusCounts[ComplaintStatus.resolved] ?? 0;
    final rejectedCount = statusCounts[ComplaintStatus.rejected] ?? 0;

    // Hours from submission to resolution, for reports resolved in scope.
    double? hoursFor(Complaint c) {
      if (c.status != ComplaintStatus.resolved) return null;
      final at = data.resolvedAt[c.id];
      if (at == null || !at.isAfter(c.createdAt)) return null;
      return at.difference(c.createdAt).inMinutes / 60.0;
    }

    final durations = <double>[
      for (final c in scoped) ?hoursFor(c),
    ];

    // Open main tickets past their target. Always current, never range-limited.
    final overdue = data.complaints
        .where((c) => SlaPolicy.isOverdue(c, now))
        .toList();
    final overdueBy = {
      for (final c in overdue) c.id: SlaPolicy.overdueBy(c, now)!,
    };
    overdue.sort((a, b) => overdueBy[b.id]!.compareTo(overdueBy[a.id]!));

    // Department workload counts main tickets only, so a problem reported by
    // several students is one piece of work.
    final byDepartment = <String, List<Complaint>>{};
    for (final c in data.complaints) {
      final id = c.assignedDepartmentId;
      if (id == null || c.parentComplaintId != null) continue;
      byDepartment.putIfAbsent(id, () => []).add(c);
    }
    final departments = [
      for (final entry in byDepartment.entries)
        _departmentStats(entry.key, entry.value, data, scoped, now, hoursFor),
    ]..sort((a, b) => b.active.compareTo(a.active));

    final ratings = data.feedback.where((f) => inRange(f.createdAt)).toList();
    final distribution = List<int>.filled(5, 0);
    var sum = 0;
    for (final f in ratings) {
      if (f.rating >= 1 && f.rating <= 5) {
        distribution[f.rating - 1]++;
        sum += f.rating;
      }
    }
    final ratingCount = distribution.fold<int>(0, (a, b) => a + b);

    return AnalyticsReport(
      range: range,
      total: scoped.length,
      open: scoped.where((c) => !ComplaintWorkflow.isFinal(c.status)).length,
      resolved: resolvedCount,
      rejected: rejectedCount,
      statusCounts: statusCounts,
      categoryCounts: categoryCounts,
      departments: departments,
      overdue: overdue,
      overdueBy: overdueBy,
      averageResolutionHours: durations.isEmpty
          ? null
          : durations.reduce((a, b) => a + b) / durations.length,
      resolutionSamples: durations.length,
      ratingAverage: ratingCount == 0 ? null : sum / ratingCount,
      ratingCount: ratingCount,
      ratingDistribution: distribution,
    );
  }

  static DepartmentStats _departmentStats(
    String departmentId,
    List<Complaint> mainTickets,
    AnalyticsSnapshot data,
    List<Complaint> scoped,
    DateTime now,
    double? Function(Complaint) hoursFor,
  ) {
    final scopedIds = {for (final c in scoped) c.id};
    final resolvedHours = <double>[
      for (final c in mainTickets)
        if (scopedIds.contains(c.id)) ?hoursFor(c),
    ];

    return DepartmentStats(
      departmentId: departmentId,
      active: mainTickets
          .where((c) => !ComplaintWorkflow.isFinal(c.status))
          .length,
      overdue: mainTickets.where((c) => SlaPolicy.isOverdue(c, now)).length,
      resolved: mainTickets
          .where((c) => c.status == ComplaintStatus.resolved)
          .length,
      averageResolutionHours: resolvedHours.isEmpty
          ? null
          : resolvedHours.reduce((a, b) => a + b) / resolvedHours.length,
    );
  }
}
