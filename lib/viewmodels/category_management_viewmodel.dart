import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/utils/slug.dart';
import '../data/repositories/category_admin_repository.dart';
import '../data/repositories/management_exception.dart';
import '../models/complaint_category.dart';
import 'management_status.dart';

class CategoryManagementViewModel extends ChangeNotifier {
  CategoryManagementViewModel(this._repository);

  final CategoryAdminRepository _repository;

  StreamSubscription<List<ComplaintCategory>>? _subscription;
  ManagementStatus _status = ManagementStatus.loading;
  List<ComplaintCategory> _categories = const [];
  String? _errorMessage;
  bool _isSaving = false;

  ManagementStatus get status => _status;
  List<ComplaintCategory> get categories => _categories;
  String? get errorMessage => _errorMessage;
  bool get isSaving => _isSaving;

  int get _nextSortOrder => _categories.fold<int>(
          0, (max, c) => c.sortOrder > max ? c.sortOrder : max) +
      1;

  void start() {
    _subscription?.cancel();
    _status = ManagementStatus.loading;
    _errorMessage = null;
    notifyListeners();

    _subscription = _repository.watchAllCategories().listen(
      (list) {
        _categories = list;
        _status = ManagementStatus.loaded;
        notifyListeners();
      },
      onError: (Object error) {
        debugPrint('Category stream error: $error');
        _status = ManagementStatus.error;
        _errorMessage = error is ManagementException
            ? error.message
            : 'Could not load categories. Please try again.';
        notifyListeners();
      },
    );
  }

  /// Creates a category, or updates [existing]. Returns null on success or a
  /// message to show.
  Future<String?> save({
    ComplaintCategory? existing,
    required String name,
    required String departmentId,
    required bool isActive,
  }) async {
    if (_isSaving) return 'Please wait a moment.';

    final trimmed = name.trim();
    final duplicate = _categories.any((c) =>
        c.id != existing?.id && c.name.toLowerCase() == trimmed.toLowerCase());
    if (duplicate) return 'A category with this name already exists.';

    final id = existing?.id ?? Slug.from(trimmed);
    if (id.isEmpty) return 'Use a name that contains letters or numbers.';

    final category = ComplaintCategory(
      id: id,
      name: trimmed,
      defaultDepartmentId: departmentId,
      sortOrder: existing?.sortOrder ?? _nextSortOrder,
      isActive: isActive,
    );

    _isSaving = true;
    notifyListeners();
    try {
      await _repository.saveCategory(category, isNew: existing == null);
      return null;
    } on ManagementException catch (e) {
      return e.message;
    } catch (e) {
      debugPrint('Saving category failed: $e');
      return 'Could not save the category. Please try again.';
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  /// Deletes a category that no complaint uses. Returns null on success or a
  /// message to show.
  Future<String?> delete(ComplaintCategory category) async {
    if (_isSaving) return 'Please wait a moment.';

    _isSaving = true;
    notifyListeners();
    try {
      if (await _repository.isCategoryUsed(category.id)) {
        return 'Existing complaints use this category. Set it to inactive instead.';
      }
      await _repository.deleteCategory(category.id);
      return null;
    } on ManagementException catch (e) {
      return e.message;
    } catch (e) {
      debugPrint('Deleting category failed: $e');
      return 'Could not delete the category. Please try again.';
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
