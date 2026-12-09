import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/constants/firestore_paths.dart';
import '../../models/complaint.dart';
import '../../models/complaint_status.dart';
import '../services/image_upload_service.dart';
import 'complaint_deletion_repository.dart';
import 'complaint_repository.dart';

class FirebaseComplaintDeletionRepository
    implements ComplaintDeletionRepository {
  FirebaseComplaintDeletionRepository({
    FirebaseFirestore? firestore,
    ImageUploadService? uploader,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _uploader = uploader ?? ImageUploadService();

  final FirebaseFirestore _firestore;
  final ImageUploadService _uploader;

  CollectionReference<Map<String, dynamic>> get _complaints =>
      _firestore.collection(FirestorePaths.complaints);

  CollectionReference<Map<String, dynamic>> get _history =>
      _firestore.collection(FirestorePaths.complaintStatusHistory);

  @override
  Future<void> deleteComplaint(
    Complaint complaint, {
    required String actorId,
    required bool asAdmin,
  }) async {
    final complaintRef = _complaints.doc(complaint.id);

    try {
      // Timeline entries are found first, then removed in the transaction.
      final historySnap =
          await _history.where('complaintId', isEqualTo: complaint.id).get();

      await _firestore.runTransaction((tx) async {
        final snap = await tx.get(complaintRef);
        final data = snap.data();
        if (!snap.exists || data == null) {
          throw const ComplaintException('This complaint no longer exists.');
        }

        // Check the stored state, which may have changed since the screen loaded.
        final status = ComplaintStatus.fromValue(data['status'] as String?);
        final parentId = data['parentComplaintId'] as String?;
        final linkedIds = List<String>.from(
            (data['linkedComplaintIds'] as List?) ?? const []);

        if (!asAdmin) {
          if (linkedIds.isNotEmpty) {
            throw const ComplaintException(
                'A report that is combined with others cannot be deleted.');
          }
          if (status != ComplaintStatus.pending) {
            throw const ComplaintException(
                'This complaint can no longer be deleted because it is already being handled.');
          }
          if (parentId != null) {
            throw const ComplaintException(
                'A report that is combined with another cannot be deleted.');
          }
        }

        // A deleted duplicate is removed from its main ticket.
        DocumentSnapshot<Map<String, dynamic>>? parentSnap;
        if (parentId != null) parentSnap = await tx.get(_complaints.doc(parentId));

        // A deleted main ticket frees its duplicate reports, which then carry
        // on as separate complaints (an admin only).
        final children = <DocumentSnapshot<Map<String, dynamic>>>[];
        if (asAdmin) {
          for (final id in linkedIds) {
            final childSnap = await tx.get(_complaints.doc(id));
            if (childSnap.exists &&
                childSnap.data()?['parentComplaintId'] == complaint.id) {
              children.add(childSnap);
            }
          }
        }

        for (final doc in historySnap.docs) {
          tx.delete(doc.reference);
        }
        if (asAdmin) {
          tx.delete(
              _firestore.collection(FirestorePaths.feedback).doc(complaint.id));
        }
        tx.delete(complaintRef);

        for (final child in children) {
          final childStatus =
              ComplaintStatus.fromValue(child.data()?['status'] as String?);
          tx.update(child.reference, {'parentComplaintId': FieldValue.delete()});
          tx.set(_history.doc(), {
            'complaintId': child.id,
            'previousStatus': childStatus.label,
            'newStatus': childStatus.label,
            'updatedBy': actorId,
            'remarks':
                'Main ticket ${complaint.id} was deleted. This report is now handled on its own.',
            'timestamp': FieldValue.serverTimestamp(),
          });
        }

        final parent = parentSnap?.data();
        if (parentSnap != null && parentSnap.exists && parent != null) {
          final parentStatus =
              ComplaintStatus.fromValue(parent['status'] as String?);
          tx.update(parentSnap.reference, {
            'linkedComplaintIds': FieldValue.arrayRemove([complaint.id]),
          });
          tx.set(_history.doc(), {
            'complaintId': parentId,
            'previousStatus': parentStatus.label,
            'newStatus': parentStatus.label,
            'updatedBy': actorId,
            'remarks': 'Ticket ${complaint.id} was deleted.',
            'timestamp': FieldValue.serverTimestamp(),
          });
        }
      });
    } on FirebaseException catch (e) {
      throw ComplaintException(_message(e.code));
    }

    // The complaint is gone; photo cleanup is best effort.
    await _uploader.deleteByUrls([
      ...complaint.imageUrls,
      ...complaint.resolutionImageUrls,
    ]);
  }

  String _message(String code) {
    switch (code) {
      case 'permission-denied':
        return 'You do not have permission to delete this complaint.';
      case 'unavailable':
        return 'No internet connection. Check your network and try again.';
      case 'aborted':
      case 'failed-precondition':
        return 'The complaint changed while deleting. Please try again.';
      default:
        return 'Could not delete the complaint. Please try again.';
    }
  }
}
