import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/repositories/admin_complaint_repository.dart';
import '../data/repositories/complaint_repository.dart';
import '../models/complaint.dart';
import '../models/duplicate_detector.dart';

/// Duplicate detection and linking for the admin review screen. Holds every
/// complaint, because only the admin can compare them.
class DuplicateViewModel extends ChangeNotifier {
  DuplicateViewModel(this._repository, this._adminId);

  final AdminComplaintRepository _repository;
  final String _adminId;

  StreamSubscription<List<Complaint>>? _subscription;
  List<Complaint> _all = const [];
  bool _loaded = false;
  String? _errorMessage;
  bool _isBusy = false;

  bool get loaded => _loaded;
  String? get errorMessage => _errorMessage;
  bool get isBusy => _isBusy;

  void start() {
    _subscription?.cancel();
    _loaded = false;
    _errorMessage = null;
    notifyListeners();

    _subscription = _repository.watchAllComplaints().listen(
      (list) {
        _all = list;
        _loaded = true;
        _errorMessage = null;
        notifyListeners();
      },
      onError: (Object error) {
        debugPrint('Duplicate stream error: $error');
        _errorMessage = error is ComplaintException
            ? error.message
            : 'Could not check for duplicates.';
        notifyListeners();
      },
    );
  }

  List<Complaint> candidatesFor(Complaint c) =>
      DuplicateDetector.candidatesFor(c, _all);

  Complaint? parentOf(Complaint c) {
    final id = c.parentComplaintId;
    if (id == null) return null;
    for (final other in _all) {
      if (other.id == id) return other;
    }
    return null;
  }

  List<Complaint> childrenOf(Complaint c) =>
      _all.where((o) => o.parentComplaintId == c.id).toList();

  /// Returns null on success or a message to show.
  Future<String?> link({required Complaint child, required Complaint parent}) {
    return _run(() => _repository.linkComplaint(
          childId: child.id,
          parentId: parent.id,
          adminId: _adminId,
        ));
  }

  Future<String?> unlink(Complaint child) {
    final parentId = child.parentComplaintId;
    if (parentId == null) {
      return Future.value('This report is not combined with another ticket.');
    }
    return _run(() => _repository.unlinkComplaint(
          childId: child.id,
          parentId: parentId,
          adminId: _adminId,
        ));
  }

  Future<String?> _run(Future<void> Function() action) async {
    if (_isBusy) return 'Please wait a moment.';
    _isBusy = true;
    notifyListeners();
    try {
      await action();
      return null;
    } on ComplaintException catch (e) {
      return e.message;
    } catch (e) {
      debugPrint('Linking failed: $e');
      return 'Could not save the change. Please try again.';
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
