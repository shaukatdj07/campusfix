import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/constants/firestore_paths.dart';
import '../../models/building.dart';
import '../../models/complaint_category.dart';
import '../../models/department.dart';
import '../seed/reference_seed_data.dart';
import 'reference_data_repository.dart';

class FirebaseReferenceDataRepository implements ReferenceDataRepository {
  FirebaseReferenceDataRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  @override
  Future<List<ComplaintCategory>> getCategories() async {
    final docs = await _readOrdered(FirestorePaths.complaintCategories);
    // Filtered here so no composite Firestore index is needed.
    return docs
        .map((d) => ComplaintCategory.fromMap(d.id, d.data()))
        .where((c) => c.isActive)
        .toList();
  }

  @override
  Future<List<Department>> getDepartments() async {
    try {
      final snap = await _firestore.collection(FirestorePaths.departments).get();
      final list =
          snap.docs.map((d) => Department.fromMap(d.id, d.data())).toList()
            ..sort((a, b) => a.name.compareTo(b.name));
      return list;
    } on FirebaseException catch (e) {
      throw ReferenceDataException(_message(e.code));
    }
  }

  @override
  Future<List<Building>> getBuildings() async {
    final docs = await _readOrdered(FirestorePaths.buildings);
    return docs.map((d) => Building.fromMap(d.id, d.data())).toList();
  }

  @override
  Future<void> seedDefaults() async {
    try {
      await _seedCollection(
          FirestorePaths.departments, ReferenceSeedData.departments);
      await _seedCollection(
          FirestorePaths.complaintCategories, ReferenceSeedData.categories);
      await _seedCollection(
          FirestorePaths.buildings, ReferenceSeedData.buildings);
    } on FirebaseException catch (e) {
      throw ReferenceDataException(_message(e.code));
    }
  }

  Future<List<QueryDocumentSnapshot<Map<String, dynamic>>>> _readOrdered(
      String path) async {
    try {
      final snap =
          await _firestore.collection(path).orderBy('sortOrder').get();
      return snap.docs;
    } on FirebaseException catch (e) {
      throw ReferenceDataException(_message(e.code));
    }
  }

  Future<void> _seedCollection(
    String path,
    List<Map<String, Object>> items,
  ) async {
    final col = _firestore.collection(path);
    final existing = await col.limit(1).get();
    if (existing.docs.isNotEmpty) return;

    final batch = _firestore.batch();
    for (final item in items) {
      final data = Map<String, Object>.of(item);
      final id = data.remove('id') as String;
      batch.set(col.doc(id), data);
    }
    await batch.commit();
  }

  String _message(String code) {
    switch (code) {
      case 'permission-denied':
        return 'You do not have permission to do this.';
      case 'unavailable':
        return 'No internet connection. Check your network and try again.';
      default:
        return 'Could not load campus data. Please try again.';
    }
  }
}
