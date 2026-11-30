import 'complaint.dart';
import 'complaint_feedback.dart';
import 'complaint_status.dart';

enum AnalyticsRange {
  last7Days('Last 7 days', 7),
  last30Days('Last 30 days', 30),
  allTime('All time', null);

  const AnalyticsRange(this.label, this.days);

  final String label;
  final int? days;
}

/// Raw data the report is calculated from.
class AnalyticsSnapshot {
  const AnalyticsSnapshot({
    required this.complaints,
    required this.resolvedAt,
    required this.feedback,
  });

  final List<Complaint> complaints;

  /// Complaint id to the time it was last marked Resolved.
  final Map<String, DateTime> resolvedAt;
  final List<ComplaintFeedback> feedback;
}

class DepartmentStats {
  const DepartmentStats({
    required this.departmentId,
    required this.active,
    required this.overdue,
    required this.resolved,
    this.averageResolutionHours,
  });

  final String departmentId;
  final int active;
  final int overdue;
  final int resolved;
  final double? averageResolutionHours;
}

class AnalyticsReport {
  const AnalyticsReport({
    required this.range,
    required this.total,
    required this.open,
    required this.resolved,
    required this.rejected,
    required this.statusCounts,
    required this.categoryCounts,
    required this.departments,
    required this.overdue,
    required this.overdueBy,
    required this.averageResolutionHours,
    required this.resolutionSamples,
    required this.ratingAverage,
    required this.ratingCount,
    required this.ratingDistribution,
  });

  final AnalyticsRange range;

  /// Reports submitted in the range.
  final int total;
  final int open;
  final int resolved;
  final int rejected;
  final Map<ComplaintStatus, int> statusCounts;

  /// Category id and count, highest first.
  final List<MapEntry<String, int>> categoryCounts;
  final List<DepartmentStats> departments;

  /// Current open main tickets past their target, most overdue first. Not
  /// limited by the range, because overdue is a live measure.
  final List<Complaint> overdue;
  final Map<String, Duration> overdueBy;

  /// Average hours from submission to resolution, among resolved reports.
  final double? averageResolutionHours;
  final int resolutionSamples;

  final double? ratingAverage;
  final int ratingCount;

  /// Index 0 is 1 star, index 4 is 5 stars.
  final List<int> ratingDistribution;

  double? get resolutionRate => total == 0 ? null : resolved / total;
}
