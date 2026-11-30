import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/constants/app_config.dart';
import '../../core/constants/firestore_paths.dart';
import '../../models/complaint_feedback.dart';
import '../../models/complaint_status.dart';
import 'complaint_repository.dart';
import 'feedback_repository.dart';

class FirebaseFeedbackRepository implements FeedbackRepository {
  FirebaseFeedbackRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  static const Duration _commitTimeout = Duration(seconds: 12);
  static const String _noNetwork =
      'No internet connection. Check your network and try again.';

  final FirebaseFirestore _firestore;

  DocumentReference<Map<String, dynamic>> _feedbackRef(String complaintId) =>
      _firestore.collection(FirestorePaths.feedback).doc(complaintId);

  DocumentReference<Map<String, dynamic>> _complaintRef(String complaintId) =>
      _firestore.collection(FirestorePaths.complaints).doc(complaintId);

  @override
  Stream<ComplaintFeedback?> watchFeedback(String complaintId) async* {
    try {
      await for (final snap in _feedbackRef(complaintId).snapshots()) {
        final data = snap.data();
        yield (snap.exists && data != null)
            ? ComplaintFeedback.fromMap(snap.id, data)
            : null;
      }
    } on FirebaseException catch (e) {
      throw ComplaintException(e.code == 'unavailable'
          ? _noNetwork
          : 'Could not load your feedback.');
    }
  }

  @override
  Future<bool> submitFeedback({
    required String complaintId,
    required String studentId,
    required int rating,
    required String message,
  }) async {
    try {
      await _feedbackRef(complaintId).set({
        'feedbackId': complaintId,
        'complaintId': complaintId,
        'studentId': studentId,
        'rating': rating,
        'message': message,
        'createdAt': FieldValue.serverTimestamp(),
      }).timeout(_commitTimeout);
      return false;
    } on TimeoutException {
      return true;
    } on FirebaseException catch (e) {
      throw ComplaintException(e.code == 'permission-denied'
          ? 'Feedback could not be saved. You may have already rated this complaint.'
          : e.code == 'unavailable'
              ? _noNetwork
              : 'Could not save your feedback. Please try again.');
    }
  }

  @override
  Future<void> requestRecheck({
    required String complaintId,
    required String studentId,
    required String reason,
  }) async {
    final complaintRef = _complaintRef(complaintId);
    final feedbackRef = _feedbackRef(complaintId);
    final historyRef =
        _firestore.collection(FirestorePaths.complaintStatusHistory).doc();

    try {
      await _firestore.runTransaction((tx) async {
        final snap = await tx.get(complaintRef);
        final data = snap.data();
        if (!snap.exists || data == null) {
          throw const ComplaintException('This complaint no longer exists.');
        }
        if (data['studentId'] != studentId) {
          throw const ComplaintException(
              'You can only request a recheck on your own complaints.');
        }
        if (ComplaintStatus.fromValue(data['status'] as String?) !=
            ComplaintStatus.resolved) {
          throw const ComplaintException(
              'A recheck can only be requested on a resolved complaint.');
        }
        final count = (data['recheckCount'] as num?)?.toInt() ?? 0;
        if (count >= AppConfig.maxRechecks) {
          throw const ComplaintException(
              'A recheck was already requested for this complaint.');
        }
        final feedback = await tx.get(feedbackRef);
        if (feedback.exists) {
          throw const ComplaintException(
              'You already rated this complaint, so a recheck is no longer available.');
        }

        tx.update(complaintRef, {
          'status': ComplaintStatus.underReview.label,
          'recheckCount': count + 1,
        });
        tx.set(historyRef, {
          'complaintId': complaintId,
          'previousStatus': ComplaintStatus.resolved.label,
          'newStatus': ComplaintStatus.underReview.label,
          'updatedBy': studentId,
          'remarks': 'Recheck requested: $reason',
          'timestamp': FieldValue.serverTimestamp(),
        });
      });
    } on FirebaseException catch (e) {
      throw ComplaintException(e.code == 'unavailable'
          ? _noNetwork
          : e.code == 'permission-denied'
              ? 'This recheck request could not be saved.'
              : 'Could not send the recheck request. Please try again.');
    }
  }
}
