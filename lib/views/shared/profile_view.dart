import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/utils/responsive.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/fade_slide_in.dart';
import '../../core/widgets/header_panel.dart';
import '../../models/user_model.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/reference_data_viewmodel.dart';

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

  String _subtitle(UserModel user, ReferenceDataViewModel ref) {
    switch (user.role) {
      case UserRole.student:
        return user.registrationNumber.isEmpty
            ? user.role.label
            : '${user.role.label}  |  ${user.registrationNumber}';
      case UserRole.staff:
        return user.departmentId == null
            ? user.role.label
            : '${user.role.label}  |  ${ref.departmentName(user.departmentId!)}';
      case UserRole.admin:
        return user.role.label;
    }
  }

  List<_Detail> _details(UserModel user, ReferenceDataViewModel ref) {
    return [
      _Detail(Icons.person_outline, 'Full name',
          user.fullName.isEmpty ? 'Not set' : user.fullName),
      _Detail(Icons.mail_outline, 'Email', user.email),
      _Detail(Icons.verified_user_outlined, 'Role', user.role.label),
      if (user.role == UserRole.student && user.registrationNumber.isNotEmpty)
        _Detail(Icons.badge_outlined, 'Registration number',
            user.registrationNumber),
      if (user.role == UserRole.staff)
        _Detail(
          Icons.apartment_outlined,
          'Department',
          user.departmentId == null
              ? 'Not assigned'
              : ref.departmentName(user.departmentId!),
        ),
      if (user.createdAt != null)
        _Detail(Icons.event_outlined, 'Member since',
            DateFormatter.shortDate(user.createdAt!)),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final auth = context.watch<AuthViewModel>();
    final ref = context.watch<ReferenceDataViewModel>();
    final user = auth.user;

    if (user == null) return const Scaffold();

    final details = _details(user, ref);
    final canGoBack = Navigator.of(context).canPop();

    return Scaffold(
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: SingleChildScrollView(
          child: Column(
            children: [
              HeaderPanel(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                child: Column(
                  children: [
                    SizedBox(
                      height: 48,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: canGoBack
                            ? IconButton(
                                tooltip: 'Back',
                                icon: const Icon(Icons.arrow_back,
                                    color: AppColors.onNavy),
                                onPressed: () => Navigator.of(context).pop(),
                              )
                            : null,
                      ),
                    ),
                    Container(
                      width: 88,
                      height: 88,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.accent,
                        shape: BoxShape.circle,
                        border: Border.all(
                            color: const Color(0x66FFFFFF), width: 3),
                      ),
                      child: Text(
                        _initials(user.fullName),
                        style: theme.textTheme.headlineMedium
                            ?.copyWith(color: AppColors.onNavy),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      user.fullName.isEmpty ? user.email : user.fullName,
                      style: theme.textTheme.titleLarge
                          ?.copyWith(color: AppColors.onNavy),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _subtitle(user, ref),
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(color: AppColors.onNavyMuted),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
              ResponsiveCenter(
                maxWidth: 560,
                child: FadeSlideIn(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: 24),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            children: [
                              for (var i = 0; i < details.length; i++) ...[
                                _DetailTile(detail: details[i]),
                                if (i != details.length - 1)
                                  const Padding(
                                    padding: EdgeInsets.symmetric(vertical: 12),
                                    child: Divider(),
                                  ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      AppButton(
                        label: 'Sign out',
                        icon: Icons.logout,
                        style: AppButtonStyle.danger,
                        isLoading: auth.isBusy,
                        onPressed: () async {
                          final navigator = Navigator.of(context);
                          final signedOut = await auth.signOut();
                          if (signedOut) navigator.popUntil((r) => r.isFirst);
                        },
                      ),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Detail {
  const _Detail(this.icon, this.label, this.value);
  final IconData icon;
  final String label;
  final String value;
}

class _DetailTile extends StatelessWidget {
  const _DetailTile({required this.detail});

  final _Detail detail;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AppColors.secondary,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(detail.icon, size: 20, color: AppColors.accent),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(detail.label, style: theme.textTheme.bodySmall),
              const SizedBox(height: 2),
              SelectableText(detail.value, style: theme.textTheme.bodyLarge),
            ],
          ),
        ),
      ],
    );
  }
}
