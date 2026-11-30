import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/utils/responsive.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/error_banner.dart';
import '../../models/user_model.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/reference_data_viewmodel.dart';

/// Temporary landing screen that proves role routing and reference data work.
/// Replaced by the student, admin and staff dashboards in later features.
class RoleLandingView extends StatefulWidget {
  const RoleLandingView({super.key, required this.user});

  final UserModel user;

  @override
  State<RoleLandingView> createState() => _RoleLandingViewState();
}

class _RoleLandingViewState extends State<RoleLandingView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<ReferenceDataViewModel>().load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final user = widget.user;
    final busy = context.watch<AuthViewModel>().isBusy;

    return Scaffold(
      appBar: AppBar(title: Text('${user.role.label} area')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: ResponsiveCenter(
              maxWidth: 440,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Welcome, ${user.fullName}',
                      style: theme.textTheme.titleLarge,
                      textAlign: TextAlign.center),
                  const SizedBox(height: 8),
                  Text('Signed in as ${user.role.label}',
                      style: theme.textTheme.bodyMedium,
                      textAlign: TextAlign.center),
                  const SizedBox(height: 24),
                  _ReferenceDataCard(isAdmin: user.role == UserRole.admin),
                  const SizedBox(height: 24),
                  AppButton(
                    label: 'Sign out',
                    icon: Icons.logout,
                    style: AppButtonStyle.outlined,
                    isLoading: busy,
                    onPressed: () => context.read<AuthViewModel>().signOut(),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ReferenceDataCard extends StatelessWidget {
  const _ReferenceDataCard({required this.isAdmin});

  final bool isAdmin;

  @override
  Widget build(BuildContext context) {
    final ref = context.watch<ReferenceDataViewModel>();
    final theme = Theme.of(context);

    if (ref.status == ReferenceDataStatus.idle ||
        ref.status == ReferenceDataStatus.loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (ref.status == ReferenceDataStatus.error) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ErrorBanner(message: ref.errorMessage ?? 'Something went wrong.'),
          const SizedBox(height: 12),
          AppButton(
            label: 'Try again',
            style: AppButtonStyle.outlined,
            onPressed: ref.load,
          ),
        ],
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Campus reference data', style: theme.textTheme.titleMedium),
            const SizedBox(height: 12),
            _StatRow(label: 'Categories', value: ref.categories.length),
            _StatRow(label: 'Departments', value: ref.departments.length),
            _StatRow(label: 'Buildings', value: ref.buildings.length),
            if (ref.isEmpty) ...[
              const SizedBox(height: 12),
              if (isAdmin)
                AppButton(
                  label: 'Load default reference data',
                  isLoading: ref.isSeeding,
                  onPressed: ref.seedDefaults,
                )
              else
                Text(
                  'Reference data has not been set up yet. Ask an administrator.',
                  style: theme.textTheme.bodyMedium,
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StatRow extends StatelessWidget {
  const _StatRow({required this.label, required this.value});

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: theme.textTheme.bodyMedium),
          Text('$value', style: theme.textTheme.titleMedium),
        ],
      ),
    );
  }
}
