import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import '../../core/constants/firestore_paths.dart';
import '../../models/user_model.dart';
import 'management_exception.dart';
import 'staff_repository.dart';

class FirebaseStaffRepository implements StaffRepository {
  FirebaseStaffRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  static const String _secondaryAppName = 'campusfix-staff-creation';

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _users =>
      _firestore.collection(FirestorePaths.users);

  @override
  Stream<List<UserModel>> watchStaff() async* {
    try {
      await for (final snap
          in _users.where('role', isEqualTo: UserRole.staff.name).snapshots()) {
        final list = snap.docs
            .map((d) => UserModel.fromMap(d.id, d.data()))
            .toList()
          ..sort((a, b) =>
              a.fullName.toLowerCase().compareTo(b.fullName.toLowerCase()));
        yield list;
      }
    } on FirebaseException catch (e) {
      throw ManagementException(_firestoreMessage(e.code));
    }
  }

  @override
  Future<UserModel> createStaff({
    required String fullName,
    required String email,
    required String password,
    required String departmentId,
  }) async {
    // A second Firebase app has its own auth session, so creating the staff
    // account does not sign the admin out of the main app.
    final auth = await _secondaryAuth();
    User? created;
    try {
      final cred = await auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      created = cred.user;
      if (created == null) {
        throw const ManagementException('The account could not be created.');
      }

      // The profile is written with the admin's own session.
      await _users.doc(created.uid).set({
        'userId': created.uid,
        'fullName': fullName,
        'email': email,
        'registrationNumber': '',
        'role': UserRole.staff.name,
        'departmentId': departmentId,
        'createdAt': FieldValue.serverTimestamp(),
      });

      return UserModel(
        userId: created.uid,
        fullName: fullName,
        email: email,
        registrationNumber: '',
        role: UserRole.staff,
        departmentId: departmentId,
        createdAt: DateTime.now(),
      );
    } on FirebaseAuthException catch (e) {
      throw ManagementException(_authMessage(e.code));
    } on FirebaseException catch (e) {
      // Profile write failed: remove the orphan sign-in account.
      try {
        await created?.delete();
      } catch (_) {}
      throw ManagementException(_firestoreMessage(e.code));
    } finally {
      try {
        await auth.signOut();
      } catch (_) {}
    }
  }

  @override
  Future<void> updateStaffDepartment({
    required String userId,
    required String departmentId,
  }) async {
    try {
      await _users.doc(userId).update({'departmentId': departmentId});
    } on FirebaseException catch (e) {
      throw ManagementException(_firestoreMessage(e.code));
    }
  }

  @override
  Future<void> deleteStaff(String userId) async {
    try {
      await _users.doc(userId).delete();
    } on FirebaseException catch (e) {
      throw ManagementException(_firestoreMessage(e.code));
    }
  }

  Future<FirebaseAuth> _secondaryAuth() async {
    FirebaseApp app;
    try {
      app = Firebase.app(_secondaryAppName);
    } catch (_) {
      app = await Firebase.initializeApp(
        name: _secondaryAppName,
        options: Firebase.app().options,
      );
    }
    return FirebaseAuth.instanceFor(app: app);
  }

  String _authMessage(String code) {
    switch (code) {
      case 'email-already-in-use':
        return 'An account already exists for this email.';
      case 'invalid-email':
        return 'That email address is not valid.';
      case 'weak-password':
        return 'That password is too weak. Choose a stronger one.';
      case 'network-request-failed':
        return 'No internet connection. Check your network and try again.';
      case 'operation-not-allowed':
        return 'Email sign in is not enabled for this project.';
      default:
        return 'Could not create the account. Please try again.';
    }
  }

  String _firestoreMessage(String code) {
    switch (code) {
      case 'permission-denied':
        return 'You do not have permission to manage staff accounts.';
      case 'unavailable':
        return 'No internet connection. Check your network and try again.';
      default:
        return 'Could not save the staff account. Please try again.';
    }
  }
}
