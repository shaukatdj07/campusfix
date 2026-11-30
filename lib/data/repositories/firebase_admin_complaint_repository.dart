import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/constants/firestore_paths.dart';
import '../../models/complaint.dart';
import '../../models/complaint_status.dart';
import '../../models/complaint_update.dart';
import '../../models/complaint_workflow.dart';
import 'admin_complaint_repository.dart';
import 'complaint_repository.dart';

class FirebaseAdminComplaintRepository implements AdminComplaintRepository {
  FirebaseAdminComplaintRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  static const String _noNetwork =
      'No internet connection. Check your network and try again.';

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _complaints =>
      _firestore.collection(FirestorePaths.complaints);

  CollectionReference<Map<String, dynamic>> get _history =>
      _firestore.collection(FirestorePaths.complaintStatusHistory);

  @override
  Stream<List<Complaint>> watchAllComplaints() async* {
    try {
      await for (final snap in _complaints.snapshots()) {
        final list = snap.docs
            .map((d) => Complaint.fromMap(d.id, d.data()))
            .toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
        yield list;
      }
    } on FirebaseException catch (e) {
      throw ComplaintException(_readMessage(e.code));
    }
  }

  @override
  Future<void> applyUpdate(
    ComplaintUpdate update, {
    required String adminId,
  }) async {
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
              'Someone else changed this complaint. The latest version is now shown.');
        }

        // All reads come before any write.
        final children = await _readChildren(tx, data);

        final fields = {
          'status': update.newStatus.label,
          'priority': update.priority.label,
          'assignedDepartmentId': update.assignedDepartmentId,
        };

        tx.update(complaintRef, fields);
        tx.set(
          _history.doc(),
          _entry(update.complaintId, current, update.newStatus, adminId,
              update.remarks),
        );

        // Combined duplicate reports follow the main ticket.
        for (final child in children) {
          final childData = child.data();
          if (childData == null) continue;
          final childStatus =
              ComplaintStatus.fromValue(childData['status'] as String?);
          if (childStatus != current) continue;
          tx.update(child.reference, fields);
          tx.set(
            _history.doc(),
            _entry(child.id, current, update.newStatus, adminId,
                update.remarks),
          );
        }
      });
    } on FirebaseException catch (e) {
      throw ComplaintException(_writeMessage(e.code));
    }
  }

  @override
  Future<void> linkComplaint({
    required String childId,
    required String parentId,
    required String adminId,
  }) async {
    if (childId == parentId) {
      throw const ComplaintException(
          'A complaint cannot be combined with itself.');
    }
    final childRef = _complaints.doc(childId);
    final parentRef = _complaints.doc(parentId);

    try {
      await _firestore.runTransaction((tx) async {
        final childSnap = await tx.get(childRef);
        final parentSnap = await tx.get(parentRef);
        final child = childSnap.data();
        final parent = parentSnap.data();
        if (!childSnap.exists ||
            child == null ||
            !parentSnap.exists ||
            parent == null) {
          throw const ComplaintException(
              'One of the complaints no longer exists.');
        }
        _checkLinkable(child, parent);

        final childStatus =
            ComplaintStatus.fromValue(child['status'] as String?);
        final parentStatus =
            ComplaintStatus.fromValue(parent['status'] as String?);

        tx.update(childRef, {
          'parentComplaintId': parentId,
          'status': parentStatus.label,
          'priority': parent['priority'],
          'assignedDepartmentId': parent['assignedDepartmentId'],
        });
        tx.update(parentRef, {
          'linkedComplaintIds': FieldValue.arrayUnion([childId]),
        });
        tx.set(
          _history.doc(),
          _entry(childId, childStatus, parentStatus, adminId,
              'Combined with ticket $parentId as a duplicate report.'),
        );
        tx.set(
          _history.doc(),
          _entry(parentId, parentStatus, parentStatus, adminId,
              'Ticket $childId was combined into this ticket as a duplicate.'),
        );
      });
    } on FirebaseException catch (e) {
      throw ComplaintException(_writeMessage(e.code));
    }
  }

  @override
  Future<void> unlinkComplaint({
    required String childId,
    required String parentId,
    required String adminId,
  }) async {
    final childRef = _complaints.doc(childId);
    final parentRef = _complaints.doc(parentId);

    try {
      await _firestore.runTransaction((tx) async {
        final childSnap = await tx.get(childRef);
        final parentSnap = await tx.get(parentRef);
        final child = childSnap.data();
        if (!childSnap.exists || child == null) {
          throw const ComplaintException('This complaint no longer exists.');
        }
        if (child['parentComplaintId'] != parentId) {
          throw const ComplaintException(
              'These tickets are no longer combined.');
        }

        final childStatus =
            ComplaintStatus.fromValue(child['status'] as String?);

        tx.update(childRef, {'parentComplaintId': FieldValue.delete()});
        tx.set(
          _history.doc(),
          _entry(childId, childStatus, childStatus, adminId,
              'Separated from ticket $parentId. It is now handled on its own.'),
        );

        final parent = parentSnap.data();
        if (parentSnap.exists && parent != null) {
          final parentStatus =
              ComplaintStatus.fromValue(parent['status'] as String?);
          tx.update(parentRef, {
            'linkedComplaintIds': FieldValue.arrayRemove([childId]),
          });
          tx.set(
            _history.doc(),
            _entry(parentId, parentStatus, parentStatus, adminId,
                'Ticket $childId was separated from this ticket.'),
          );
        }
      });
    } on FirebaseException catch (e) {
      throw ComplaintException(_writeMessage(e.code));
    }
  }

  void _checkLinkable(Map<String, dynamic> child, Map<String, dynamic> parent) {
    final childStatus = ComplaintStatus.fromValue(child['status'] as String?);
    final parentStatus = ComplaintStatus.fromValue(parent['status'] as String?);

    if (ComplaintWorkflow.isFinal(childStatus) ||
        ComplaintWorkflow.isFinal(parentStatus)) {
      throw const ComplaintException(
          'Only complaints that are still open can be combined.');
    }
    if (child['parentComplaintId'] != null ||
        ((child['linkedComplaintIds'] as List?) ?? const []).isNotEmpty) {
      throw const ComplaintException(
          'This report is already part of a combined ticket.');
    }
    if (parent['parentComplaintId'] != null) {
      throw const ComplaintException(
          'The main ticket is itself combined into another ticket.');
    }
    if (child['categoryId'] != parent['categoryId']) {
      throw const ComplaintException(
          'Only complaints in the same category can be combined.');
    }
  }

  Future<List<DocumentSnapshot<Map<String, dynamic>>>> _readChildren(
    Transaction tx,
    Map<String, dynamic> parent,
  ) async {
    final ids = List<String>.from((parent['linkedComplaintIds'] as List?) ?? const []);
    final snaps = <DocumentSnapshot<Map<String, dynamic>>>[];
    for (final id in ids) {
      final snap = await tx.get(_complaints.doc(id));
      if (snap.exists) snaps.add(snap);
    }
    return snaps;
  }

  Map<String, dynamic> _entry(
    String complaintId,
    ComplaintStatus previous,
    ComplaintStatus next,
    String adminId,
    String remarks,
  ) =>
      {
        'complaintId': complaintId,
        'previousStatus': previous.label,
        'newStatus': next.label,
        'updatedBy': adminId,
        'remarks': remarks,
        'timestamp': FieldValue.serverTimestamp(),
      };

  String _readMessage(String code) {
    switch (code) {
      case 'permission-denied':
        return 'You do not have permission to view complaints.';
      case 'unavailable':
        return _noNetwork;
      default:
        return 'Could not load complaints. Please try again.';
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
