import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../core/constants/firestore_paths.dart';
import '../../models/user_model.dart';
import 'auth_repository.dart';

class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({FirebaseAuth? auth, FirebaseFirestore? firestore})
      : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  DocumentReference<Map<String, dynamic>> _userDoc(String uid) =>
      _firestore.collection(FirestorePaths.users).doc(uid);

  @override
  Future<UserModel?> getCurrentUser() async {
    final current = _auth.currentUser;
    if (current == null) return null;
    try {
      final profile = await _fetchProfile(current.uid);
      if (profile == null) {
        await _safeSignOut();
        return null;
      }
      return profile;
    } on FirebaseException catch (e) {
      throw AuthException(_firestoreMessage(e.code));
    } on FormatException {
      await _safeSignOut();
      throw const AuthException(
          'Your account role is not valid. Contact the administrator.');
    }
  }

  @override
  Future<UserModel> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final cred = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      final user = cred.user;
      if (user == null) {
        throw const AuthException('Sign in failed. Please try again.');
      }
      final profile = await _fetchProfile(user.uid);
      if (profile == null) {
        await _safeSignOut();
        throw const AuthException(
            'Your account profile was not found. Contact the administrator.');
      }
      return profile;
    } on FirebaseAuthException catch (e) {
      throw AuthException(_authMessage(e.code));
    } on FirebaseException catch (e) {
      await _safeSignOut();
      throw AuthException(_firestoreMessage(e.code));
    } on FormatException {
      await _safeSignOut();
      throw const AuthException(
          'Your account role is not valid. Contact the administrator.');
    }
  }

  @override
  Future<UserModel> signUp({
    required String fullName,
    required String email,
    required String registrationNumber,
    required String password,
  }) async {
    User? created;
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      created = cred.user;
      if (created == null) {
        throw const AuthException('Account could not be created. Try again.');
      }
      final profile = UserModel(
        userId: created.uid,
        fullName: fullName,
        email: email,
        registrationNumber: registrationNumber,
        role: UserRole.student,
        createdAt: DateTime.now(),
      );
      await _userDoc(created.uid).set({
        ...profile.toMap(),
        'createdAt': FieldValue.serverTimestamp(),
      });
      return profile;
    } on FirebaseAuthException catch (e) {
      throw AuthException(_authMessage(e.code));
    } on FirebaseException catch (e) {
      // Profile write failed: remove the orphan Auth account.
      await _rollback(created);
      throw AuthException(_firestoreMessage(e.code));
    }
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
    } on FirebaseAuthException catch (e) {
      throw AuthException(_authMessage(e.code));
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await _auth.signOut();
    } on FirebaseAuthException catch (e) {
      throw AuthException(_authMessage(e.code));
    }
  }

  Future<UserModel?> _fetchProfile(String uid) async {
    final snap = await _userDoc(uid).get();
    final data = snap.data();
    if (!snap.exists || data == null) return null;
    return UserModel.fromMap(uid, data);
  }

  Future<void> _rollback(User? user) async {
    try {
      await user?.delete();
    } catch (_) {}
    await _safeSignOut();
  }

  Future<void> _safeSignOut() async {
    try {
      await _auth.signOut();
    } catch (_) {}
  }

  String _authMessage(String code) {
    switch (code) {
      case 'invalid-email':
        return 'That email address is not valid.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return AuthMessages.invalidCredentials;
      case 'email-already-in-use':
        return 'An account already exists for this email.';
      case 'weak-password':
        return 'That password is too weak. Choose a stronger one.';
      case 'network-request-failed':
        return 'No internet connection. Check your network and try again.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a moment and try again.';
      case 'operation-not-allowed':
        return 'Email sign in is not enabled for this project.';
      default:
        return 'Something went wrong. Please try again.';
    }
  }

  String _firestoreMessage(String code) {
    switch (code) {
      case 'permission-denied':
        return 'You do not have permission to complete this action.';
      case 'unavailable':
        return 'No internet connection. Check your network and try again.';
      default:
        return 'Could not reach the server. Please try again.';
    }
  }
}
