import '../../models/building.dart';
import '../../models/complaint_category.dart';
import '../../models/department.dart';

class ReferenceDataException implements Exception {
  const ReferenceDataException(this.message);
  final String message;

  @override
  String toString() => message;
}

abstract class ReferenceDataRepository {
  /// Active categories ordered by sortOrder.
  Future<List<ComplaintCategory>> getCategories();

  Future<List<Department>> getDepartments();

  Future<List<Building>> getBuildings();

  /// Admin only. Fills each empty reference collection with defaults.
  /// Collections that already contain documents are left untouched.
  Future<void> seedDefaults();
}
