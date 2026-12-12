import 'package:flutter/foundation.dart';

import '../data/repositories/auth_repository.dart';
import '../data/services/notification_service.dart';
import '../models/user_model.dart';

enum AuthStatus { unknown, unauthenticated, authenticated, error }

class AuthViewModel extends ChangeNotifier {
  AuthViewModel(this._repository, [this._notifications]);

  static const String _signInFailed =
      '${AuthMessages.invalidCredentials} Check that the sign in type above matches your account.';

  final AuthRepository _repository;
  final NotificationService? _notifications;

  AuthStatus _status = AuthStatus.unknown;
  UserModel? _user;
  bool _isBusy = false;
  String? _errorMessage;

  AuthStatus get status => _status;
  UserModel? get user => _user;
  bool get isBusy => _isBusy;
  String? get errorMessage => _errorMessage;

  Future<void> restoreSession() async {
    _status = AuthStatus.unknown;
    _errorMessage = null;
    notifyListeners();
    try {
      _user = await _repository.getCurrentUser();
      _status = _user == null
          ? AuthStatus.unauthenticated
          : AuthStatus.authenticated;
    } on AuthException catch (e) {
      _status = AuthStatus.error;
      _errorMessage = e.message;
    } catch (e) {
      debugPrint('restoreSession failed: $e');
      _status = AuthStatus.error;
      _errorMessage = 'Could not restore your session. Try again.';
    }
    notifyListeners();
  }

  /// Signs in. When [expectedRole] is given (the tab chosen on the sign in
  /// screen), an account of another role is signed out again and refused with
  /// the same message as a wrong password, so a student cannot enter through
  /// the Admin tab and the message never reveals what an account is.
  Future<bool> signIn({
    required String email,
    required String password,
    UserRole? expectedRole,
  }) {
    return _run(() async {
      final UserModel user;
      try {
        user = await _repository.signIn(
          email: email.trim().toLowerCase(),
          password: password,
        );
      } on AuthException catch (e) {
        // A wrong password and a wrong sign in type give the same message, so
        // nobody can learn from it whether an account exists or what it is.
        if (expectedRole != null &&
            e.message == AuthMessages.invalidCredentials) {
          throw const AuthException(_signInFailed);
        }
        rethrow;
      }

      if (expectedRole != null && user.role != expectedRole) {
        await _repository.signOut();
        throw const AuthException(_signInFailed);
      }
      _user = user;
      _status = AuthStatus.authenticated;
    });
  }

  Future<bool> signUp({
    required String fullName,
    required String email,
    required String registrationNumber,
    required String password,
  }) {
    return _run(() async {
      _user = await _repository.signUp(
        fullName: fullName.trim(),
        email: email.trim().toLowerCase(),
        registrationNumber: registrationNumber.trim(),
        password: password,
      );
      _status = AuthStatus.authenticated;
    });
  }

  Future<bool> sendPasswordReset(String email) {
    return _run(() => _repository.sendPasswordReset(email.trim().toLowerCase()));
  }

  Future<bool> signOut() {
    return _run(() async {
      // The device token is removed while still signed in, so this device stops
      // receiving the previous user's notifications.
      final signedInUser = _user;
      if (signedInUser != null) {
        try {
          await _notifications
              ?.unregister(signedInUser)
              .timeout(const Duration(seconds: 5));
        } catch (e) {
          debugPrint('Notification cleanup skipped: $e');
        }
      }
      await _repository.signOut();
      _user = null;
      _status = AuthStatus.unauthenticated;
    });
  }

  void clearError() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    notifyListeners();
  }

  Future<bool> _run(Future<void> Function() action) async {
    if (_isBusy) return false;
    _isBusy = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await action();
      return true;
    } on AuthException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (e) {
      debugPrint('Auth action failed: $e');
      _errorMessage = 'Something went wrong. Please try again.';
      return false;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }
}
