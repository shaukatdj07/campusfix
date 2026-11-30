import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/constants/firestore_paths.dart';
import '../../models/complaint.dart';
import '../../models/complaint_priority.dart';
import '../../models/complaint_status.dart';
import '../../models/work_update.dart';
import '../services/image_upload_service.dart';
import 'complaint_repository.dart';
import 'staff_work_repository.dart';

class FirebaseStaffWorkRepository implements StaffWorkRepository {
  FirebaseStaffWorkRepository({
    FirebaseFirestore? firestore,
    ImageUploadService? uploader,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _uploader = uploader ?? ImageUploadService();

  static const String _noNetwork =
      'No internet connection. Check your network and try again.';

  final FirebaseFirestore _firestore;
  final ImageUploadService _uploader;

  CollectionReference<Map<String, dynamic>> get _complaints =>
      _firestore.collection(FirestorePaths.complaints);

  CollectionReference<Map<String, dynamic>> get _history =>
      _firestore.collection(FirestorePaths.complaintStatusHistory);

  @override
  Stream<List<Complaint>> watchDepartmentComplaints(
      String departmentId) async* {
    final query = _complaints.where('assignedDepartmentId', isEqualTo: departmentId);
    try {
      await for (final snap in query.snapshots()) {
        final list = snap.docs
            .map((d) => Complaint.fromMap(d.id, d.data()))
            // Duplicate reports follow their main ticket and stay out of the
            // queue, so the department sees each problem once.
            .where((c) => c.parentComplaintId == null)
            .toList()
          ..sort(_queueOrder);
        yield list;
      }
    } on FirebaseException catch (e) {
      throw ComplaintException(_readMessage(e.code));
    }
  }

  /// Critical first, then the oldest complaint first.
  static int _queueOrder(Complaint a, Complaint b) {
    final byPriority = ComplaintPriority.values.indexOf(b.priority) -
        ComplaintPriority.values.indexOf(a.priority);
    if (byPriority != 0) return byPriority;
    return a.createdAt.compareTo(b.createdAt);
  }

  @override
  Future<void> applyUpdate(WorkUpdate update, {required String staffId}) async {
    final UploadedImages uploads;
    try {
      uploads = update.resolutionImagePaths.isEmpty
          ? const UploadedImages.none()
          : await _uploader.upload(
              folder: 'resolution_images/${update.complaintId}',
              paths: update.resolutionImagePaths,
            );
    } on ImageUploadException catch (e) {
      throw ComplaintException(e.message);
    }

    final complaintRef = _complaints.doc(update.complaintId);

    try {
      await _firestore.runTransaction((tx) async {
        final snap = await tx.get(complaintRef);
        final data = snap.data();
        if (!snap.exists || data == null) {
          throw const ComplaintException('This complaint no longer exists.');
        }

        final current = ComplaintStatus.fromValue(data['status'] as String?);
        if (current != update.expectedStatus) {
          throw const ComplaintException(
              'This complaint was changed by someone else. The latest version is now shown.');
        }

        // All reads come before any write.
        final children = <DocumentSnapshot<Map<String, dynamic>>>[];
        for (final id in List<String>.from(
            (data['linkedComplaintIds'] as List?) ?? const [])) {
          final childSnap = await tx.get(_complaints.doc(id));
          if (childSnap.exists) children.add(childSnap);
        }

        final fields = <String, dynamic>{
          'status': update.newStatus.label,
          if (uploads.urls.isNotEmpty) 'resolutionImageUrls': uploads.urls,
        };
        final changesStatus = update.newStatus != current;

        // A progress note keeps the status, so only the timeline changes.
        if (changesStatus) tx.update(complaintRef, fields);
        tx.set(
          _history.doc(),
          _entry(update.complaintId, current, update.newStatus, staffId,
              update.remarks),
        );

        // Combined duplicate reports follow the main ticket.
        for (final child in children) {
          final childData = child.data();
          if (childData == null) continue;
          final childStatus =
              ComplaintStatus.fromValue(childData['status'] as String?);
          if (childStatus != current) continue;
          if (changesStatus) tx.update(child.reference, fields);
          tx.set(
            _history.doc(),
            _entry(child.id, current, update.newStatus, staffId,
                update.remarks),
          );
        }
      });
    } on FirebaseException catch (e) {
      await _uploader.deleteAll(uploads.refs);
      throw ComplaintException(_writeMessage(e.code));
    } on ComplaintException {
      await _uploader.deleteAll(uploads.refs);
      rethrow;
    }
  }

  Map<String, dynamic> _entry(
    String complaintId,
    ComplaintStatus previous,
    ComplaintStatus next,
    String staffId,
    String remarks,
  ) =>
      {
        'complaintId': complaintId,
        'previousStatus': previous.label,
        'newStatus': next.label,
        'updatedBy': staffId,
        'remarks': remarks,
        'timestamp': FieldValue.serverTimestamp(),
      };

  String _readMessage(String code) {
    switch (code) {
      case 'permission-denied':
        return 'You do not have permission to view this queue.';
      case 'unavailable':
        return _noNetwork;
      default:
        return 'Could not load your queue. Please try again.';
    }
  }

  String _writeMessage(String code) {
    switch (code) {
      case 'permission-denied':
        return 'You do not have permission to make this change.';
      case 'unavailable':
        return _noNetwork;
      case 'aborted':
      case 'failed-precondition':
        return 'The complaint changed while saving. Please try again.';
      default:
        return 'Could not save the change. Please try again.';
    }
  }
}
