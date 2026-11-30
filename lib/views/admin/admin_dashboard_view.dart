import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/utils/responsive.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/complaint_card.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/error_state.dart';
import '../../core/widgets/loading_indicator.dart';
import '../../core/widgets/search_field.dart';
import '../../data/repositories/admin_complaint_repository.dart';
import '../../models/complaint.dart';
import '../../models/complaint_status.dart';
import '../../models/duplicate_detector.dart';
import '../../models/sla_policy.dart';
import '../../models/user_model.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/complaint_list_viewmodel.dart';
import '../../viewmodels/reference_data_viewmodel.dart';
import '../student/widgets/status_filter_chips.dart';
import 'admin_complaint_review_view.dart';
import 'analytics_view.dart';
import '../shared/profile_view.dart';
import 'admin_manage_view.dart';

/// Admin control center: every complaint, with search and status filter.
class AdminDashboardView extends StatelessWidget {
  const AdminDashboardView({super.key, required this.user});

  final UserModel user;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<ComplaintListViewModel>(
      create: (ctx) => ComplaintListViewModel.withSource(
        () => ctx.read<AdminComplaintRepository>().watchAllComplaints(),
      )..start(),
      child: _AdminScaffold(user: user),
    );
  }
}

class _AdminScaffold extends StatefulWidget {
  const _AdminScaffold({required this.user});

  final UserModel user;

  @override
  State<_AdminScaffold> createState() => _AdminScaffoldState();
}

class _AdminScaffoldState extends State<_AdminScaffold> {
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final ref = context.read<ReferenceDataViewModel>();
      if (ref.status == ReferenceDataStatus.idle) ref.load();
    });
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _clearFilters() {
    _search.clear();
    context.read<ComplaintListViewModel>().clearFilters();
  }

  void _openAnalytics() {
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const AnalyticsView()));
  }

  void _openManage() {
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const AdminManageView()));
  }

  void _openReview(String complaintId) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AdminComplaintReviewView(complaintId: complaintId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ComplaintListViewModel>();

    final Widget body = switch (vm.status) {
      DashboardStatus.loading =>
        const LoadingIndicator(message: 'Loading complaints'),
      DashboardStatus.error => ErrorState(
          message: vm.errorMessage ?? 'Something went wrong.',
          onRetry: vm.start,
        ),
      DashboardStatus.loaded => _buildLoaded(context, vm),
    };

    return Scaffold(
      appBar: AppBar(
        title: const Text('Control center'),
        actions: [
          IconButton(
            tooltip: 'Analytics',
            icon: const Icon(Icons.insights_outlined),
            onPressed: _openAnalytics,
          ),
          IconButton(
            tooltip: 'Manage',
            icon: const Icon(Icons.tune),
            onPressed: _openManage,
          ),
          IconButton(
            tooltip: 'Account',
            icon: const Icon(Icons.account_circle_outlined),
            onPressed: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const ProfileView())),
          ),
          IconButton(
            tooltip: 'Sign out',
            icon: const Icon(Icons.logout),
            onPressed: () => context.read<AuthViewModel>().signOut(),
          ),
        ],
      ),
      body: SafeArea(child: body),
    );
  }

  Widget _buildLoaded(BuildContext context, ComplaintListViewModel vm) {
    final theme = Theme.of(context);
    final ref = context.watch<ReferenceDataViewModel>();
    final results = vm.filtered;
    final awaiting = vm.statusCounts[ComplaintStatus.pending] ?? 0;
    final duplicates = DuplicateDetector.findAll(vm.all);

    final Widget list;
    if (results.isEmpty) {
      list = vm.total == 0
          ? const EmptyState(
              icon: Icons.inbox_outlined,
              title: 'No complaints yet',
              message: 'New student complaints will appear here.',
            )
          : EmptyState(
              icon: Icons.search_off_outlined,
              title: 'No matching complaints',
              message: 'Try a different search or another status.',
              actionLabel: 'Clear filters',
              onAction: _clearFilters,
            );
    } else {
      list = ListView.separated(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.only(bottom: 24),
        itemCount: results.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final complaint = results[index];
          return ResponsiveCenter(
            maxWidth: 720,
            child: ComplaintCard(
              complaint: complaint,
              showPriority: true,
              labels: _labelsFor(complaint, duplicates),
              categoryName: ref.categoryById(complaint.categoryId)?.name,
              onTap: () => _openReview(complaint.id),
            ),
          );
        },
      );
    }

    return Column(
      children: [
        ResponsiveCenter(
          maxWidth: 720,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 8),
              Text(
                '${vm.total} complaints, $awaiting awaiting review, ${duplicates.length} potential duplicates',
                style: theme.textTheme.bodyMedium,
              ),
              if (ref.status == ReferenceDataStatus.loaded && ref.isEmpty) ...[
                const SizedBox(height: 12),
                _SeedBanner(isSeeding: ref.isSeeding, onSeed: ref.seedDefaults),
              ],
              const SizedBox(height: 12),
              SearchField(
                controller: _search,
                onChanged: vm.setQuery,
                hint: 'Search by title, ticket ID or room',
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        StatusFilterChips(
          total: vm.total,
          counts: vm.statusCounts,
          selected: vm.statusFilter,
          onSelected: vm.setStatusFilter,
        ),
        const SizedBox(height: 12),
        Expanded(child: list),
      ],
    );
  }
}

List<String> _labelsFor(
  Complaint complaint,
  Map<String, List<Complaint>> duplicates,
) {
  return [
    if (complaint.parentComplaintId != null)
      'Duplicate of ${complaint.parentComplaintId}',
    if (complaint.linkedComplaintIds.isNotEmpty)
      '+${complaint.linkedComplaintIds.length} combined',
    if (SlaPolicy.isOverdue(complaint, DateTime.now())) 'Overdue',
    if (duplicates.containsKey(complaint.id)) 'Potential duplicate',
  ];
}

class _SeedBanner extends StatelessWidget {
  const _SeedBanner({required this.isSeeding, required this.onSeed});

  final bool isSeeding;
  final Future<bool> Function() onSeed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Campus data is not set up', style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              'Students cannot submit complaints until categories, departments and buildings exist.',
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 12),
            AppButton(
              label: 'Load default reference data',
              isLoading: isSeeding,
              onPressed: onSeed,
            ),
          ],
        ),
      ),
    );
  }
}
