import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/repositories/complaint_repository.dart';
import '../data/repositories/feedback_repository.dart';
import '../models/complaint.dart';
import '../models/complaint_feedback.dart';
import '../models/complaint_workflow.dart';

/// Feedback and recheck for one complaint, for the student who owns it.
class FeedbackViewModel extends ChangeNotifier {
  FeedbackViewModel(this._repository, this._studentId, this.complaintId);

  final FeedbackRepository _repository;
  final String _studentId;
  final String complaintId;

  StreamSubscription<ComplaintFeedback?>? _subscription;
  ComplaintFeedback? _feedback;
  bool _loaded = false;
  String? _loadError;
  bool _isBusy = false;

  ComplaintFeedback? get feedback => _feedback;
  bool get loaded => _loaded;
  String? get loadError => _loadError;
  bool get isBusy => _isBusy;
  bool get hasFeedback => _feedback != null;

  void start() {
    _subscription?.cancel();
    _loaded = false;
    _loadError = null;
    notifyListeners();

    _subscription = _repository.watchFeedback(complaintId).listen(
      (feedback) {
        _feedback = feedback;
        _loaded = true;
        _loadError = null;
        notifyListeners();
      },
      onError: (Object error) {
        debugPrint('Feedback stream error: $error');
        _loadError = error is ComplaintException
            ? error.message
            : 'Could not load your feedback.';
        notifyListeners();
      },
    );
  }

  /// Returns the error to show (null on success) and whether the rating was
  /// queued on the device because the connection is down.
  Future<({String? error, bool queued})> submitFeedback(
    Complaint c, {
    required int rating,
    required String message,
  }) async {
    if (rating < 1 || rating > 5) {
      return (error: 'Choose a star rating from 1 to 5.', queued: false);
    }
    if (!ComplaintWorkflow.canGiveFeedback(c.status, hasFeedback: hasFeedback)) {
      return (
        error: 'Feedback is not available for this complaint.',
        queued: false
      );
    }
    if (_isBusy) return (error: 'Please wait a moment.', queued: false);

    _isBusy = true;
    notifyListeners();
    try {
      final queued = await _repository.submitFeedback(
        complaintId: c.id,
        studentId: _studentId,
        rating: rating,
        message: message.trim(),
      );
      return (error: null, queued: queued);
    } on ComplaintException catch (e) {
      return (error: e.message, queued: false);
    } catch (e) {
      debugPrint('Submitting feedback failed: $e');
      return (
        error: 'Could not save your feedback. Please try again.',
        queued: false
      );
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  /// Returns null on success or a message to show.
  Future<String?> requestRecheck(Complaint c, String reason) async {
    if (!ComplaintWorkflow.canRequestRecheck(
      c.status,
      recheckCount: c.recheckCount,
      hasFeedback: hasFeedback,
      isLinked: c.isLinked,
    )) {
      return 'A recheck is not available for this complaint.';
    }
    if (_isBusy) return 'Please wait a moment.';

    _isBusy = true;
    notifyListeners();
    try {
      await _repository.requestRecheck(
        complaintId: c.id,
        studentId: _studentId,
        reason: reason.trim(),
      );
      return null;
    } on ComplaintException catch (e) {
      return e.message;
    } catch (e) {
      debugPrint('Recheck request failed: $e');
      return 'Could not send the recheck request. Please try again.';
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
