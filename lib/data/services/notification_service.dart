import '../../models/user_model.dart';

enum NotificationPermission {
  granted,
  denied,

  /// Push is not usable here (for example no APNs token on a simulator).
  unavailable,
}

class IncomingNotification {
  const IncomingNotification({
    required this.title,
    required this.body,
    this.complaintId,
  });

  final String title;
  final String body;
  final String? complaintId;
}

/// Push notifications. Delivery is done by a Cloud Function (see /functions).
/// This side asks for permission, registers the device and reports what
/// arrives. Without a deployed function the app works, it just gets no pushes.
abstract class NotificationService {
  /// Asks for permission, saves this device's token on the user's profile and
  /// subscribes to the topic for the user's role. Never throws.
  Future<NotificationPermission> register(UserModel user);

  /// Removes this device's token and topic. Call before signing out.
  Future<void> unregister(UserModel user);

  /// Messages that arrive while the app is open.
  Stream<IncomingNotification> get foregroundMessages;

  /// Complaint ids from notifications tapped while the app was in background.
  Stream<String> get openedComplaintIds;

  /// Complaint id of the notification that launched the app, if any.
  Future<String?> takeInitialComplaintId();
}
