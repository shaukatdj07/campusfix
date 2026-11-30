import '../../models/user_model.dart';

class AuthException implements Exception {
  const AuthException(this.message);
  final String message;

  @override
  String toString() => message;
}

abstract class AuthRepository {
  /// Returns the signed-in user's profile, or null when signed out.
  Future<UserModel?> getCurrentUser();

  Future<UserModel> signIn({required String email, required String password});

  Future<UserModel> signUp({
    required String fullName,
    required String email,
    required String registrationNumber,
    required String password,
  });

  Future<void> sendPasswordReset(String email);

  Future<void> signOut();
}
