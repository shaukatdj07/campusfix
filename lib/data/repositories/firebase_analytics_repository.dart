import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/constants/firestore_paths.dart';
import '../../models/analytics.dart';
import '../../models/complaint.dart';
import '../../models/complaint_feedback.dart';
import '../../models/complaint_status.dart';
import 'analytics_repository.dart';
import 'complaint_repository.dart';

class FirebaseAnalyticsRepository implements AnalyticsRepository {
  FirebaseAnalyticsRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  @override
  Future<AnalyticsSnapshot> load() async {
    try {
      final (complaintsSnap, resolvedSnap, feedbackSnap) = await (
        _firestore.collection(FirestorePaths.complaints).get(),
        _firestore
            .collection(FirestorePaths.complaintStatusHistory)
            .where('newStatus', isEqualTo: ComplaintStatus.resolved.label)
            .get(),
        _firestore.collection(FirestorePaths.feedback).get(),
      ).wait;

      // The latest Resolved entry of each complaint (a recheck can resolve it
      // again).
      final resolvedAt = <String, DateTime>{};
      for (final doc in resolvedSnap.docs) {
        final data = doc.data();
        final id = data['complaintId'];
        final time = data['timestamp'];
        if (id is! String || time is! Timestamp) continue;
        final at = time.toDate();
        final existing = resolvedAt[id];
        if (existing == null || at.isAfter(existing)) resolvedAt[id] = at;
      }

      return AnalyticsSnapshot(
        complaints: complaintsSnap.docs
            .map((d) => Complaint.fromMap(d.id, d.data()))
            .toList(),
        resolvedAt: resolvedAt,
        feedback: feedbackSnap.docs
            .map((d) => ComplaintFeedback.fromMap(d.id, d.data()))
            .toList(),
      );
    } on FirebaseException catch (e) {
      throw ComplaintException(e.code == 'unavailable'
          ? 'No internet connection. Check your network and try again.'
          : e.code == 'permission-denied'
              ? 'You do not have permission to view analytics.'
              : 'Could not load analytics. Please try again.');
    }
  }
}
