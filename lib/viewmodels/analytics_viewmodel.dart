import 'package:flutter/foundation.dart';

import '../data/repositories/analytics_repository.dart';
import '../data/repositories/complaint_repository.dart';
import '../models/analytics.dart';
import '../models/analytics_calculator.dart';

enum AnalyticsStatus { loading, loaded, error }

class AnalyticsViewModel extends ChangeNotifier {
  AnalyticsViewModel(this._repository);

  final AnalyticsRepository _repository;

  AnalyticsStatus _status = AnalyticsStatus.loading;
  AnalyticsSnapshot? _snapshot;
  AnalyticsReport? _report;
  AnalyticsRange _range = AnalyticsRange.last30Days;
  String? _errorMessage;

  AnalyticsStatus get status => _status;
  AnalyticsReport? get report => _report;
  AnalyticsRange get range => _range;
  String? get errorMessage => _errorMessage;
  bool get hasData => _snapshot != null && _snapshot!.complaints.isNotEmpty;

  /// Reports submitted on each of the last 7 days, oldest first.
  List<({String label, int count})> get lastSevenDays {
    final snapshot = _snapshot;
    if (snapshot == null) return const [];
    const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final today = DateTime.now();
    final start = DateTime(today.year, today.month, today.day);

    return [
      for (var i = 6; i >= 0; i--)
        () {
          final day = start.subtract(Duration(days: i));
          final count = snapshot.complaints
              .where((c) =>
                  c.createdAt.year == day.year &&
                  c.createdAt.month == day.month &&
                  c.createdAt.day == day.day)
              .length;
          return (label: names[day.weekday - 1], count: count);
        }(),
    ];
  }

  /// Fetches fresh data. The previous report stays visible while refreshing.
  Future<void> load() async {
    if (_snapshot == null) {
      _status = AnalyticsStatus.loading;
      notifyListeners();
    }
    try {
      _snapshot = await _repository.load();
      _errorMessage = null;
      _recompute();
      _status = AnalyticsStatus.loaded;
    } on ComplaintException catch (e) {
      _handleError(e.message);
    } catch (e) {
      debugPrint('Analytics failed: $e');
      _handleError('Could not load analytics. Please try again.');
    }
    notifyListeners();
  }

  void setRange(AnalyticsRange value) {
    if (value == _range) return;
    _range = value;
    if (_snapshot != null) _recompute();
    notifyListeners();
  }

  void _recompute() {
    _report = AnalyticsCalculator.build(_snapshot!, _range, DateTime.now());
  }

  void _handleError(String message) {
    // Keep showing old numbers if we have them; the error is shown otherwise.
    if (_snapshot == null) {
      _status = AnalyticsStatus.error;
      _errorMessage = message;
    } else {
      _errorMessage = message;
      _status = AnalyticsStatus.loaded;
    }
  }
}
