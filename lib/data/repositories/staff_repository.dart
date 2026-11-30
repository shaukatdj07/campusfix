import '../../models/user_model.dart';

abstract class StaffRepository {
  /// Every staff account. Emits a [ManagementException] on failure.
  Stream<List<UserModel>> watchStaff();

  /// Creates the sign-in account and the staff profile.
  /// The signed-in admin stays signed in. Throws [ManagementException].
  Future<UserModel> createStaff({
    required String fullName,
    required String email,
    required String password,
    required String departmentId,
  });

  Future<void> updateStaffDepartment({
    required String userId,
    required String departmentId,
  });

  /// Removes the staff profile, which ends their access to CampusFix. Their
  /// sign-in account stays in Firebase Authentication (it can only be removed
  /// from the Firebase console or a server).
  Future<void> deleteStaff(String userId);
}
