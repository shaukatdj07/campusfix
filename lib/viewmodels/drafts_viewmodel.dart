import 'package:flutter/foundation.dart';

import '../data/repositories/draft_repository.dart';
import '../models/complaint_draft.dart';

enum DraftsStatus { idle, loading, loaded, error }

class DraftsViewModel extends ChangeNotifier {
  DraftsViewModel(this._repository);

  final DraftRepository _repository;

  DraftsStatus _status = DraftsStatus.idle;
  List<ComplaintDraft> _drafts = const [];
  String? _errorMessage;
  String? _studentId;

  DraftsStatus get status => _status;
  List<ComplaintDraft> get drafts => _drafts;
  String? get errorMessage => _errorMessage;
  int get count => _drafts.length;

  Future<void> load(String studentId) async {
    // Switching students must never show the previous student's drafts.
    if (_studentId != studentId) {
      _studentId = studentId;
      _drafts = const [];
    }
    _status = DraftsStatus.loading;
    _errorMessage = null;
    notifyListeners();
    try {
      final list = await _repository.getDrafts(studentId);
      if (_studentId != studentId) return;
      _drafts = list;
      _status = DraftsStatus.loaded;
    } on DraftException catch (e) {
      _status = DraftsStatus.error;
      _errorMessage = e.message;
    } catch (e) {
      debugPrint('Loading drafts failed: $e');
      _status = DraftsStatus.error;
      _errorMessage = 'Could not load your drafts.';
    }
    notifyListeners();
  }

  Future<bool> delete(ComplaintDraft draft) async {
    final id = draft.id;
    final studentId = _studentId;
    if (id == null || studentId == null) return false;
    try {
      await _repository.deleteDraft(id, studentId: studentId);
      _drafts = _drafts.where((d) => d.id != id).toList();
      _errorMessage = null;
      notifyListeners();
      return true;
    } on DraftException catch (e) {
      _errorMessage = e.message;
      notifyListeners();
      return false;
    } catch (e) {
      debugPrint('Deleting draft failed: $e');
      _errorMessage = 'Could not delete the draft.';
      notifyListeners();
      return false;
    }
  }
}
