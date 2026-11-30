import '../../models/complaint_category.dart';

abstract class CategoryAdminRepository {
  /// Every category, active or not, ordered by sortOrder.
  /// Emits a [ManagementException] on failure.
  Stream<List<ComplaintCategory>> watchAllCategories();

  /// Creates a category (fails if the id is taken) or updates an existing one.
  /// Throws [ManagementException] on failure.
  Future<void> saveCategory(ComplaintCategory category, {required bool isNew});

  /// True if any complaint refers to this category.
  Future<bool> isCategoryUsed(String categoryId);

  /// Deletes a category. Callers check [isCategoryUsed] first.
  Future<void> deleteCategory(String categoryId);
}
