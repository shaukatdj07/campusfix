import 'package:cloud_firestore/cloud_firestore.dart';

enum UserRole {
  student,
  admin,
  staff;

  String get label => switch (this) {
        UserRole.student => 'Student',
        UserRole.admin => 'Admin',
        UserRole.staff => 'Department Staff',
      };

  String get shortLabel => switch (this) {
        UserRole.student => 'Student',
        UserRole.admin => 'Admin',
        UserRole.staff => 'Staff',
      };

  static UserRole fromValue(String? value) {
    for (final role in UserRole.values) {
      if (role.name == value) return role;
    }
    throw FormatException('Unknown role: $value');
  }
}

class UserModel {
  const UserModel({
    required this.userId,
    required this.fullName,
    required this.email,
    required this.registrationNumber,
    required this.role,
    this.departmentId,
    this.createdAt,
  });

  final String userId;
  final String fullName;
  final String email;
  final String registrationNumber;
  final UserRole role;
  final String? departmentId;
  final DateTime? createdAt;

  factory UserModel.fromMap(String id, Map<String, dynamic> map) {
    final created = map['createdAt'];
    return UserModel(
      userId: id,
      fullName: (map['fullName'] as String?) ?? '',
      email: (map['email'] as String?) ?? '',
      registrationNumber: (map['registrationNumber'] as String?) ?? '',
      role: UserRole.fromValue(map['role'] as String?),
      departmentId: map['departmentId'] as String?,
      createdAt: created is Timestamp ? created.toDate() : null,
    );
  }

  /// createdAt is added by the repository as a server timestamp.
  Map<String, dynamic> toMap() => {
        'userId': userId,
        'fullName': fullName,
        'email': email,
        'registrationNumber': registrationNumber,
        'role': role.name,
        'departmentId': departmentId,
      };
}
