import 'package:flutter/foundation.dart';

import '../data/repositories/reference_data_repository.dart';
import '../models/building.dart';
import '../models/complaint_category.dart';
import '../models/department.dart';

enum ReferenceDataStatus { idle, loading, loaded, error }

class ReferenceDataViewModel extends ChangeNotifier {
  ReferenceDataViewModel(this._repository);

  final ReferenceDataRepository _repository;

  ReferenceDataStatus _status = ReferenceDataStatus.idle;
  List<ComplaintCategory> _categories = const [];
  List<Department> _departments = const [];
  List<Building> _buildings = const [];
  String? _errorMessage;
  bool _isSeeding = false;

  ReferenceDataStatus get status => _status;
  List<ComplaintCategory> get categories => _categories;
  List<Department> get departments => _departments;
  List<Building> get buildings => _buildings;
  String? get errorMessage => _errorMessage;
  bool get isSeeding => _isSeeding;

  bool get isEmpty =>
      _categories.isEmpty && _departments.isEmpty && _buildings.isEmpty;

  String departmentName(String id) {
    for (final d in _departments) {
      if (d.id == id) return d.name;
    }
    return id;
  }

  ComplaintCategory? categoryById(String id) {
    for (final c in _categories) {
      if (c.id == id) return c;
    }
    return null;
  }

  Future<void> load() async {
    if (_status == ReferenceDataStatus.loading) return;
    _status = ReferenceDataStatus.loading;
    _errorMessage = null;
    notifyListeners();
    try {
      final (categories, departments, buildings) = await (
        _repository.getCategories(),
        _repository.getDepartments(),
        _repository.getBuildings(),
      ).wait;
      _categories = categories;
      _departments = departments;
      _buildings = buildings;
      _status = ReferenceDataStatus.loaded;
    } on ReferenceDataException catch (e) {
      _status = ReferenceDataStatus.error;
      _errorMessage = e.message;
    } catch (e) {
      debugPrint('Reference data load failed: $e');
      _status = ReferenceDataStatus.error;
      _errorMessage = 'Could not load campus data. Please try again.';
    }
    notifyListeners();
  }

  /// Returns true when seeding and the follow-up reload both succeeded.
  Future<bool> seedDefaults() async {
    if (_isSeeding) return false;
    _isSeeding = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await _repository.seedDefaults();
    } on ReferenceDataException catch (e) {
      _errorMessage = e.message;
      _isSeeding = false;
      _status = ReferenceDataStatus.error;
      notifyListeners();
      return false;
    } catch (e) {
      debugPrint('Seeding failed: $e');
      _errorMessage = 'Could not load default data. Please try again.';
      _isSeeding = false;
      _status = ReferenceDataStatus.error;
      notifyListeners();
      return false;
    }
    _isSeeding = false;
    await load();
    return _status == ReferenceDataStatus.loaded;
  }
}
