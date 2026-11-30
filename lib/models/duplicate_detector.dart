import 'complaint.dart';
import 'complaint_workflow.dart';

/// Finds complaints that probably describe the same problem: same category,
/// building and room, submitted within 48 hours of each other, both still
/// active. Reports already combined into a main ticket are left out.
///
/// This runs in the admin app because students cannot read each other's
/// complaints, so only the admin side can compare them.
abstract final class DuplicateDetector {
  static const Duration window = Duration(hours: 48);

  static bool isActive(Complaint c) => !ComplaintWorkflow.isFinal(c.status);

  static String _normalize(String value) =>
      value.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

  static String _key(Complaint c) =>
      '${c.categoryId}|${_normalize(c.building)}|${_normalize(c.roomNumber)}';

  static bool _eligible(Complaint c) =>
      isActive(c) && c.parentComplaintId == null;

  /// Other complaints that may duplicate [target], oldest first.
  static List<Complaint> candidatesFor(Complaint target, List<Complaint> all) {
    if (!_eligible(target)) return const [];
    final key = _key(target);
    return all
        .where((o) =>
            o.id != target.id &&
            _eligible(o) &&
            _key(o) == key &&
            o.createdAt.difference(target.createdAt).abs() <= window)
        .toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  }

  /// Complaint id to its candidates, only for complaints that have some.
  static Map<String, List<Complaint>> findAll(List<Complaint> all) {
    final buckets = <String, List<Complaint>>{};
    for (final c in all.where(_eligible)) {
      buckets.putIfAbsent(_key(c), () => []).add(c);
    }

    final result = <String, List<Complaint>>{};
    for (final bucket in buckets.values) {
      if (bucket.length < 2) continue;
      for (final c in bucket) {
        final matches = candidatesFor(c, bucket);
        if (matches.isNotEmpty) result[c.id] = matches;
      }
    }
    return result;
  }
}
