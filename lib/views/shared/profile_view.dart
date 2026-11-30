import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/utils/responsive.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/label_badge.dart';
import '../../models/user_model.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/reference_data_viewmodel.dart';

/// Account details of the signed-in user. What is shown depends on the role:
/// students see their registration number, staff see their department.
class ProfileView extends StatefulWidget {
  const ProfileView({super.key});

  @override
  State<ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<ProfileView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final ref = context.read<ReferenceDataViewModel>();
      if (ref.status == ReferenceDataStatus.idle) ref.load();
    });
  }

  String _initials(String name) {
    final parts =
        name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  List<MapEntry<String, String>> _details(
    UserModel user,
    ReferenceDataViewModel ref,
  ) {
    return [
      MapEntry('Full name', user.fullName.isEmpty ? 'Not set' : user.fullName),
      MapEntry('Email', user.email),
      MapEntry('Role', user.role.label),
      if (user.role == UserRole.student && user.registrationNumber.isNotEmpty)
        MapEntry('Registration number', user.registrationNumber),
      if (user.role == UserRole.staff)
        MapEntry(
          'Department',
          user.departmentId == null
              ? 'Not assigned'
              : ref.departmentName(user.departmentId!),
        ),
      if (user.createdAt != null)
        MapEntry('Member since', DateFormatter.shortDate(user.createdAt!)),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final auth = context.watch<AuthViewModel>();
    final ref = context.watch<ReferenceDataViewModel>();
    final user = auth.user;

    if (user == null) {
      return Scaffold(appBar: AppBar(title: const Text('Account')));
    }

    final details = _details(user, ref);

    return Scaffold(
      appBar: AppBar(title: const Text('Account')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: ResponsiveCenter(
            maxWidth: 560,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Column(
                  children: [
                    Container(
                      width: 72,
                      height: 72,
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(
                        color: AppColors.accent,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        _initials(user.fullName),
                        style: theme.textTheme.titleLarge
                            ?.copyWith(color: AppColors.onAccent),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(user.fullName.isEmpty ? user.email : user.fullName,
                        style: theme.textTheme.titleLarge,
                        textAlign: TextAlign.center),
                    const SizedBox(height: 8),
                    LabelBadge(label: user.role.label),
                  ],
                ),
                const SizedBox(height: 24),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var i = 0; i < details.length; i++) ...[
                          Text(details[i].key, style: theme.textTheme.bodyMedium),
                          const SizedBox(height: 2),
                          SelectableText(details[i].value,
                              style: theme.textTheme.bodyLarge),
                          if (i != details.length - 1) const SizedBox(height: 12),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                AppButton(
                  label: 'Sign out',
                  icon: Icons.logout,
                  style: AppButtonStyle.outlined,
                  isLoading: auth.isBusy,
                  onPressed: () async {
                    final navigator = Navigator.of(context);
                    final signedOut = await auth.signOut();
                    if (signedOut) navigator.popUntil((r) => r.isFirst);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
