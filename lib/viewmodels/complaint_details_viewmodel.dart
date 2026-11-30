import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/repositories/complaint_repository.dart';
import '../models/complaint.dart';
import '../models/status_history_entry.dart';

enum DetailsStatus { loading, loaded, notFound, error }

class ComplaintDetailsViewModel extends ChangeNotifier {
  ComplaintDetailsViewModel(this._repository, this.complaintId);

  final ComplaintRepository _repository;
  final String complaintId;

  StreamSubscription<Complaint?>? _complaintSub;
  StreamSubscription<List<StatusHistoryEntry>>? _historySub;

  DetailsStatus _status = DetailsStatus.loading;
  Complaint? _complaint;
  List<StatusHistoryEntry> _history = const [];
  bool _historyLoaded = false;
  String? _errorMessage;
  String? _historyError;

  DetailsStatus get status => _status;
  Complaint? get complaint => _complaint;
  List<StatusHistoryEntry> get history => _history;
  bool get historyLoaded => _historyLoaded;
  String? get errorMessage => _errorMessage;
  String? get historyError => _historyError;

  void start() {
    _complaintSub?.cancel();
    _historySub?.cancel();
    _status = DetailsStatus.loading;
    _errorMessage = null;
    _historyError = null;
    _historyLoaded = false;
    notifyListeners();

    _complaintSub = _repository.watchComplaint(complaintId).listen(
      (complaint) {
        _complaint = complaint;
        _status =
            complaint == null ? DetailsStatus.notFound : DetailsStatus.loaded;
        notifyListeners();
      },
      onError: (Object error) {
        debugPrint('Complaint stream error: $error');
        _status = DetailsStatus.error;
        _errorMessage = error is ComplaintException
            ? error.message
            : 'Could not load this complaint. Please try again.';
        notifyListeners();
      },
    );

    _historySub = _repository.watchStatusHistory(complaintId).listen(
      (entries) {
        _history = entries;
        _historyLoaded = true;
        _historyError = null;
        notifyListeners();
      },
      onError: (Object error) {
        debugPrint('History stream error: $error');
        _historyError = error is ComplaintException
            ? error.message
            : 'Could not load the progress timeline.';
        notifyListeners();
      },
    );
  }

  @override
  void dispose() {
    _complaintSub?.cancel();
    _historySub?.cancel();
    super.dispose();
  }
}
