import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/widgets/error_state.dart';
import '../../core/widgets/loading_indicator.dart';
import '../../models/user_model.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../admin/admin_dashboard_view.dart';
import '../shared/notification_host.dart';
import '../staff/staff_dashboard_view.dart';
import '../student/student_dashboard_view.dart';
import 'login_view.dart';

/// Decides what the user sees: login, or the area for their role.
/// Role comes from the Firestore profile, not from anything the user can edit.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<AuthViewModel>().restoreSession();
    });
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AuthViewModel>();

    return switch (vm.status) {
      AuthStatus.unknown =>
        const Scaffold(body: SafeArea(child: LoadingIndicator())),
      AuthStatus.error => Scaffold(
          body: SafeArea(
            child: ErrorState(
              message: vm.errorMessage ?? 'Something went wrong.',
              onRetry: vm.restoreSession,
            ),
          ),
        ),
      AuthStatus.unauthenticated => const LoginView(),
      AuthStatus.authenticated => NotificationHost(
          key: ValueKey(vm.user!.userId),
          user: vm.user!,
          child: _homeFor(vm.user!),
        ),
    };
  }

  Widget _homeFor(UserModel user) {
    return switch (user.role) {
      UserRole.student => StudentDashboardView(user: user),
      UserRole.admin => AdminDashboardView(user: user),
      UserRole.staff => StaffDashboardView(user: user),
    };
  }
}
