import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../data/services/notification_service.dart';
import '../../models/user_model.dart';
import '../admin/admin_complaint_review_view.dart';
import '../staff/staff_complaint_view.dart';
import '../student/student_complaint_view.dart';


class NotificationHost extends StatefulWidget {
  const NotificationHost({super.key, required this.user, required this.child});

  final UserModel user;
  final Widget child;

  @override
  State<NotificationHost> createState() => _NotificationHostState();
}

class _NotificationHostState extends State<NotificationHost> {
  // The launching notification is handled once per app start.
  static bool _initialHandled = false;

  StreamSubscription<IncomingNotification>? _foreground;
  StreamSubscription<String>? _opened;

  @override
  void initState() {
    super.initState();
    final service = context.read<NotificationService>();

    service.register(widget.user);
    _foreground = service.foregroundMessages.listen(_showBanner);
    _opened = service.openedComplaintIds.listen(_openComplaint);

    if (!_initialHandled) {
      _initialHandled = true;
      service.takeInitialComplaintId().then((id) {
        if (id != null && mounted) _openComplaint(id);
      });
    }
  }

  @override
  void dispose() {
    _foreground?.cancel();
    _opened?.cancel();
    super.dispose();
  }

  void _showBanner(IncomingNotification message) {
    if (!mounted) return;
    final id = message.complaintId;
    final theme = Theme.of(context);

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        duration: const Duration(seconds: 6),
        content: Row(
          children: [
            const Icon(Icons.notifications_active_outlined,
                color: AppColors.accentLight),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(message.title,
                      style: theme.textTheme.titleMedium
                          ?.copyWith(color: AppColors.onNavy)),
                  if (message.body.isNotEmpty)
                    Text(message.body,
                        style: theme.textTheme.bodySmall
                            ?.copyWith(color: AppColors.onNavyMuted),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
          ],
        ),
        action: id == null
            ? null
            : SnackBarAction(label: 'View', onPressed: () => _openComplaint(id)),
      ));
  }

  void _openComplaint(String complaintId) {
    if (!mounted) return;
    final Widget page = switch (widget.user.role) {
      UserRole.student => StudentComplaintView(complaintId: complaintId),
      UserRole.admin => AdminComplaintReviewView(complaintId: complaintId),
      UserRole.staff => StaffComplaintView(complaintId: complaintId),
    };
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
