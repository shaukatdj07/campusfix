import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/repositories/management_exception.dart';
import '../data/repositories/staff_repository.dart';
import '../models/user_model.dart';
import 'management_status.dart';

class StaffManagementViewModel extends ChangeNotifier {
  StaffManagementViewModel(this._repository);

  final StaffRepository _repository;

  StreamSubscription<List<UserModel>>? _subscription;
  ManagementStatus _status = ManagementStatus.loading;
  List<UserModel> _staff = const [];
  String? _errorMessage;
  bool _isBusy = false;

  ManagementStatus get status => _status;
  List<UserModel> get staff => _staff;
  String? get errorMessage => _errorMessage;
  bool get isBusy => _isBusy;

  void start() {
    _subscription?.cancel();
    _status = ManagementStatus.loading;
    _errorMessage = null;
    notifyListeners();

    _subscription = _repository.watchStaff().listen(
      (list) {
        _staff = list;
        _status = ManagementStatus.loaded;
        notifyListeners();
      },
      onError: (Object error) {
        debugPrint('Staff stream error: $error');
        _status = ManagementStatus.error;
        _errorMessage = error is ManagementException
            ? error.message
            : 'Could not load staff accounts. Please try again.';
        notifyListeners();
      },
    );
  }

  /// Returns null on success or a message to show.
  Future<String?> createStaff({
    required String fullName,
    required String email,
    required String password,
    required String departmentId,
  }) {
    return _run(() => _repository.createStaff(
          fullName: fullName.trim(),
          email: email.trim().toLowerCase(),
          password: password,
          departmentId: departmentId,
        ));
  }

  Future<String?> updateDepartment(UserModel staff, String departmentId) {
    return _run(() => _repository.updateStaffDepartment(
          userId: staff.userId,
          departmentId: departmentId,
        ));
  }

  Future<String?> deleteStaff(UserModel staff) {
    return _run(() => _repository.deleteStaff(staff.userId));
  }

  Future<String?> _run(Future<void> Function() action) async {
    if (_isBusy) return 'Please wait a moment.';
    _isBusy = true;
    notifyListeners();
    try {
      await action();
      return null;
    } on ManagementException catch (e) {
      return e.message;
    } catch (e) {
      debugPrint('Staff action failed: $e');
      return 'Something went wrong. Please try again.';
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
