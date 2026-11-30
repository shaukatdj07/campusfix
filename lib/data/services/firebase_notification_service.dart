import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';

import '../../core/constants/firestore_paths.dart';
import '../../models/user_model.dart';
import '../local/local_database.dart';
import 'notification_service.dart';

class FirebaseNotificationService implements NotificationService {
  FirebaseNotificationService({
    required LocalDatabase localDatabase,
    FirebaseMessaging? messaging,
    FirebaseFirestore? firestore,
  })  : _localDatabase = localDatabase,
        _messaging = messaging ?? FirebaseMessaging.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  static const String _topicKey = 'fcm_topic';

  final LocalDatabase _localDatabase;
  final FirebaseMessaging _messaging;
  final FirebaseFirestore _firestore;

  StreamSubscription<String>? _tokenSubscription;
  String? _token;

  @override
  Future<NotificationPermission> register(UserModel user) async {
    try {
      final settings = await _messaging.requestPermission();
      final allowed =
          settings.authorizationStatus == AuthorizationStatus.authorized ||
              settings.authorizationStatus == AuthorizationStatus.provisional;
      if (!allowed) return NotificationPermission.denied;

      final token = await _messaging.getToken();
      if (token != null) {
        _token = token;
        if (kDebugMode) debugPrint('FCM token: $token');
        await _saveToken(user.userId, token);
      }

      await _tokenSubscription?.cancel();
      _tokenSubscription = _messaging.onTokenRefresh.listen((fresh) {
        _token = fresh;
        _saveToken(user.userId, fresh);
      });

      await _syncTopic(user);
      return NotificationPermission.granted;
    } catch (e) {
      debugPrint('Notification registration failed: $e');
      return NotificationPermission.unavailable;
    }
  }

  @override
  Future<void> unregister(UserModel user) async {
    await _tokenSubscription?.cancel();
    _tokenSubscription = null;

    try {
      final stored = await _readTopic();
      if (stored != null) {
        await _messaging.unsubscribeFromTopic(stored);
        await _writeTopic(null);
      }
    } catch (e) {
      debugPrint('Topic cleanup failed: $e');
    }

    try {
      final token = _token ?? await _messaging.getToken();
      if (token != null) {
        await _firestore
            .collection(FirestorePaths.users)
            .doc(user.userId)
            .update({'fcmTokens': FieldValue.arrayRemove([token])});
      }
      await _messaging.deleteToken();
    } catch (e) {
      debugPrint('Token cleanup failed: $e');
    }
    _token = null;
  }

  @override
  Stream<IncomingNotification> get foregroundMessages =>
      FirebaseMessaging.onMessage.map((m) => IncomingNotification(
            title: m.notification?.title ?? 'CampusFix',
            body: m.notification?.body ?? '',
            complaintId: _complaintIdOf(m),
          ));

  @override
  Stream<String> get openedComplaintIds => FirebaseMessaging.onMessageOpenedApp
      .map(_complaintIdOf)
      .where((id) => id != null && id.isNotEmpty)
      .cast<String>();

  @override
  Future<String?> takeInitialComplaintId() async {
    try {
      final message = await _messaging.getInitialMessage();
      return message == null ? null : _complaintIdOf(message);
    } catch (e) {
      debugPrint('Reading initial message failed: $e');
      return null;
    }
  }

  String? _complaintIdOf(RemoteMessage message) {
    final id = message.data['complaintId'];
    return id is String ? id : null;
  }

  Future<void> _saveToken(String userId, String token) async {
    try {
      await _firestore
          .collection(FirestorePaths.users)
          .doc(userId)
          .update({'fcmTokens': FieldValue.arrayUnion([token])});
    } catch (e) {
      debugPrint('Saving FCM token failed: $e');
    }
  }

  /// Admins listen on "admins", staff on their department. The previous topic
  /// is remembered locally so a changed department does not leave a stale one.
  Future<void> _syncTopic(UserModel user) async {
    try {
      final desired = switch (user.role) {
        UserRole.admin => 'admins',
        UserRole.staff when user.departmentId != null &&
                user.departmentId!.isNotEmpty =>
          'dept_${user.departmentId}',
        _ => null,
      };
      final stored = await _readTopic();
      if (stored == desired) return;

      if (stored != null) await _messaging.unsubscribeFromTopic(stored);
      if (desired != null) await _messaging.subscribeToTopic(desired);
      await _writeTopic(desired);
    } catch (e) {
      debugPrint('Topic subscription failed: $e');
    }
  }

  Future<String?> _readTopic() async {
    final db = await _localDatabase.database;
    final rows = await db.query(
      LocalDatabase.sessionTable,
      where: 'key = ?',
      whereArgs: [_topicKey],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first['value'] as String;
  }

  Future<void> _writeTopic(String? topic) async {
    final db = await _localDatabase.database;
    if (topic == null) {
      await db.delete(
        LocalDatabase.sessionTable,
        where: 'key = ?',
        whereArgs: [_topicKey],
      );
    } else {
      await db.insert(
        LocalDatabase.sessionTable,
        {'key': _topicKey, 'value': topic},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
  }
}
