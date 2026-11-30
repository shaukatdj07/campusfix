import '../../models/analytics.dart';

abstract class AnalyticsRepository {
  /// Reads everything the report needs. Admin only.
  /// Throws a [ComplaintException] on failure.
  Future<AnalyticsSnapshot> load();
}
