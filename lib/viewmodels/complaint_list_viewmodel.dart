import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/repositories/complaint_repository.dart';
import '../models/complaint.dart';
import '../models/complaint_status.dart';

enum DashboardStatus { loading, loaded, error }

class ComplaintListViewModel extends ChangeNotifier {
  /// A student's own complaints.
  ComplaintListViewModel(ComplaintRepository repository, String studentId)
      : _source = (() => repository.watchStudentComplaints(studentId));

  /// Any complaint stream, for example every complaint for the admin.
  ComplaintListViewModel.withSource(this._source);

  static const int recentCount = 5;

  final Stream<List<Complaint>> Function() _source;

  StreamSubscription<List<Complaint>>? _subscription;
  DashboardStatus _status = DashboardStatus.loading;
  List<Complaint> _complaints = const [];
  String? _errorMessage;
  String _query = '';
  ComplaintStatus? _statusFilter;

  DashboardStatus get status => _status;
  String? get errorMessage => _errorMessage;
  ComplaintStatus? get statusFilter => _statusFilter;
  int get total => _complaints.length;

  /// Every complaint in the list, ignoring search and filters.
  List<Complaint> get all => List.unmodifiable(_complaints);

  bool get hasActiveFilter => _statusFilter != null || _query.trim().isNotEmpty;

  Map<ComplaintStatus, int> get statusCounts {
    final counts = {for (final s in ComplaintStatus.values) s: 0};
    for (final c in _complaints) {
      counts[c.status] = (counts[c.status] ?? 0) + 1;
    }
    return counts;
  }

  /// Complaints matching the status filter and search text.
  List<Complaint> get filtered {
    final q = _query.trim().toLowerCase();
    return _complaints.where((c) {
      if (_statusFilter != null && c.status != _statusFilter) return false;
      if (q.isEmpty) return true;
      return c.title.toLowerCase().contains(q) ||
          c.id.toLowerCase().contains(q) ||
          c.building.toLowerCase().contains(q) ||
          c.roomNumber.toLowerCase().contains(q);
    }).toList();
  }

  /// A preview of recent complaints, or all matches while filtering.
  List<Complaint> get visible {
    final list = filtered;
    return hasActiveFilter ? list : list.take(recentCount).toList();
  }

  void start() {
    _subscription?.cancel();
    _status = DashboardStatus.loading;
    _errorMessage = null;
    notifyListeners();

    _subscription = _source().listen(
      (list) {
        _complaints = list;
        _status = DashboardStatus.loaded;
        _errorMessage = null;
        notifyListeners();
      },
      onError: (Object error) {
        debugPrint('Dashboard stream error: $error');
        _status = DashboardStatus.error;
        _errorMessage = error is ComplaintException
            ? error.message
            : 'Could not load your complaints. Please try again.';
        notifyListeners();
      },
    );
  }

  void setQuery(String value) {
    _query = value;
    notifyListeners();
  }

  /// Selecting the active status again clears it. Null selects all.
  void setStatusFilter(ComplaintStatus? value) {
    _statusFilter = value == _statusFilter ? null : value;
    notifyListeners();
  }

  void clearFilters() {
    _query = '';
    _statusFilter = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
