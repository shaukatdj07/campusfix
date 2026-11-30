import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/constants/firestore_paths.dart';
import '../../models/complaint.dart';
import '../../models/complaint_priority.dart';
import '../../models/complaint_status.dart';
import '../../models/complaint_submission.dart';
import '../../models/status_history_entry.dart';
import '../services/image_upload_service.dart';
import 'complaint_repository.dart';

class FirebaseComplaintRepository implements ComplaintRepository {
  FirebaseComplaintRepository({
    FirebaseFirestore? firestore,
    ImageUploadService? uploader,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _uploader = uploader ?? ImageUploadService();

  static const Duration _commitTimeout = Duration(seconds: 12);
  static const String _noNetwork =
      'No internet connection. Check your network and try again.';

  final FirebaseFirestore _firestore;
  final ImageUploadService _uploader;

  @override
  Stream<List<Complaint>> watchStudentComplaints(String studentId) async* {
    // Sorted in Dart so no composite Firestore index is required.
    final query = _firestore
        .collection(FirestorePaths.complaints)
        .where('studentId', isEqualTo: studentId);
    try {
      // Metadata changes are included so a complaint saved offline switches
      // from "waiting to send" to sent as soon as the server confirms it.
      await for (final snap in query.snapshots(includeMetadataChanges: true)) {
        final list = snap.docs
            .map((d) => Complaint.fromMap(
                  d.id,
                  d.data(),
                  hasPendingWrites: d.metadata.hasPendingWrites,
                ))
            .toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
        yield list;
      }
    } on FirebaseException catch (e) {
      throw ComplaintException(_readMessage(e.code));
    }
  }

  @override
  Stream<Complaint?> watchComplaint(String complaintId) async* {
    final ref =
        _firestore.collection(FirestorePaths.complaints).doc(complaintId);
    try {
      await for (final snap in ref.snapshots()) {
        final data = snap.data();
        yield (snap.exists && data != null)
            ? Complaint.fromMap(snap.id, data)
            : null;
      }
    } on FirebaseException catch (e) {
      throw ComplaintException(_detailsMessage(e.code));
    }
  }

  @override
  Stream<List<StatusHistoryEntry>> watchStatusHistory(
      String complaintId) async* {
    // Sorted in Dart so no composite Firestore index is required.
    final query = _firestore
        .collection(FirestorePaths.complaintStatusHistory)
        .where('complaintId', isEqualTo: complaintId);
    try {
      await for (final snap in query.snapshots()) {
        final list = snap.docs
            .map((d) => StatusHistoryEntry.fromMap(d.id, d.data()))
            .toList()
          ..sort((a, b) => a.timestamp.compareTo(b.timestamp));
        yield list;
      }
    } on FirebaseException catch (e) {
      throw ComplaintException(e.code == 'unavailable'
          ? _noNetwork
          : 'Could not load the progress timeline.');
    }
  }

  @override
  Future<SubmissionResult> submitComplaint(
    ComplaintSubmission submission, {
    required String studentId,
  }) async {
    final UploadedImages uploads;
    try {
      uploads = await _uploader.upload(
        folder: 'complaint_images/$studentId/${submission.ticketId}',
        paths: submission.imagePaths,
      );
    } on ImageUploadException catch (e) {
      throw ComplaintException(e.message);
    }

    final complaintRef = _firestore
        .collection(FirestorePaths.complaints)
        .doc(submission.ticketId);
    final historyRef =
        _firestore.collection(FirestorePaths.complaintStatusHistory).doc();

    // One atomic batch: the complaint and its first timeline entry.
    final batch = _firestore.batch()
      ..set(complaintRef, {
        'complaintId': submission.ticketId,
        'studentId': studentId,
        'title': submission.title,
        'description': submission.description,
        'categoryId': submission.categoryId,
        'building': submission.building,
        'roomNumber': submission.roomNumber,
        'imageUrls': uploads.urls,
        if (submission.latitude != null && submission.longitude != null) ...{
          'latitude': submission.latitude,
          'longitude': submission.longitude,
        },
        'assignedDepartmentId': null,
        'priority': ComplaintPriority.medium.label,
        'status': ComplaintStatus.pending.label,
        'createdAt': FieldValue.serverTimestamp(),
      })
      ..set(historyRef, {
        'complaintId': submission.ticketId,
        'previousStatus': '',
        'newStatus': ComplaintStatus.pending.label,
        'updatedBy': studentId,
        'remarks': 'Complaint submitted',
        'timestamp': FieldValue.serverTimestamp(),
      });

    try {
      await batch.commit().timeout(_commitTimeout);
      return SubmissionResult(
          ticketId: submission.ticketId, queuedOffline: false);
    } on TimeoutException {
      // Firestore keeps the write locally and sends it when online.
      return SubmissionResult(
          ticketId: submission.ticketId, queuedOffline: true);
    } on FirebaseException catch (e) {
      await _uploader.deleteAll(uploads.refs);
      throw ComplaintException(_submitMessage(e.code));
    }
  }

  String _readMessage(String code) {
    switch (code) {
      case 'permission-denied':
        return 'You do not have permission to view these complaints.';
      case 'unavailable':
        return _noNetwork;
      default:
        return 'Could not load your complaints. Please try again.';
    }
  }

  String _detailsMessage(String code) {
    switch (code) {
      case 'permission-denied':
        return 'You do not have permission to view this complaint.';
      case 'unavailable':
        return _noNetwork;
      default:
        return 'Could not load this complaint. Please try again.';
    }
  }

  String _submitMessage(String code) {
    switch (code) {
      case 'permission-denied':
        return 'This complaint could not be saved. Check your details and try again.';
      case 'unavailable':
        return _noNetwork;
      default:
        return 'Could not submit your complaint. Please try again.';
    }
  }
}
