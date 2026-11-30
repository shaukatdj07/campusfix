import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/constants/firestore_paths.dart';
import '../../models/complaint_category.dart';
import 'category_admin_repository.dart';
import 'management_exception.dart';

class FirebaseCategoryAdminRepository implements CategoryAdminRepository {
  FirebaseCategoryAdminRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _collection =>
      _firestore.collection(FirestorePaths.complaintCategories);

  @override
  Stream<List<ComplaintCategory>> watchAllCategories() async* {
    try {
      await for (final snap in _collection.orderBy('sortOrder').snapshots()) {
        yield snap.docs
            .map((d) => ComplaintCategory.fromMap(d.id, d.data()))
            .toList();
      }
    } on FirebaseException catch (e) {
      throw ManagementException(_message(e.code));
    }
  }

  @override
  Future<void> saveCategory(
    ComplaintCategory category, {
    required bool isNew,
  }) async {
    final ref = _collection.doc(category.id);
    try {
      if (isNew) {
        final existing = await ref.get();
        if (existing.exists) {
          throw const ManagementException(
              'A category with this name already exists.');
        }
        await ref.set(category.toMap());
      } else {
        // sortOrder stays as it is.
        await ref.update({
          'name': category.name,
          'defaultDepartmentId': category.defaultDepartmentId,
          'isActive': category.isActive,
        });
      }
    } on FirebaseException catch (e) {
      throw ManagementException(_message(e.code));
    }
  }

  @override
  Future<bool> isCategoryUsed(String categoryId) async {
    try {
      final snap = await _firestore
          .collection(FirestorePaths.complaints)
          .where('categoryId', isEqualTo: categoryId)
          .limit(1)
          .get();
      return snap.docs.isNotEmpty;
    } on FirebaseException catch (e) {
      throw ManagementException(_message(e.code));
    }
  }

  @override
  Future<void> deleteCategory(String categoryId) async {
    try {
      await _collection.doc(categoryId).delete();
    } on FirebaseException catch (e) {
      throw ManagementException(_message(e.code));
    }
  }

  String _message(String code) {
    switch (code) {
      case 'permission-denied':
        return 'You do not have permission to manage categories.';
      case 'unavailable':
        return 'No internet connection. Check your network and try again.';
      default:
        return 'Could not save the category. Please try again.';
    }
  }
}
