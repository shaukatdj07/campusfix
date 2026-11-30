import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/responsive.dart';
import '../../core/widgets/complaint_card.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/error_state.dart';
import '../../core/widgets/loading_indicator.dart';
import '../../core/widgets/search_field.dart';
import '../../data/repositories/complaint_repository.dart';
import '../../models/user_model.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/drafts_viewmodel.dart';
import '../../viewmodels/reference_data_viewmodel.dart';
import '../../viewmodels/complaint_list_viewmodel.dart';
import 'student_complaint_view.dart';
import '../shared/profile_view.dart';
import 'drafts_view.dart';
import 'my_complaints_view.dart';
import 'widgets/status_summary_card.dart';

class StudentDashboardView extends StatelessWidget {
  const StudentDashboardView({super.key, required this.user});

  final UserModel user;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<ComplaintListViewModel>(
      create: (ctx) => ComplaintListViewModel(
        ctx.read<ComplaintRepository>(),
        user.userId,
      )..start(),
      child: _DashboardScaffold(user: user),
    );
  }
}

class _DashboardScaffold extends StatefulWidget {
  const _DashboardScaffold({required this.user});

  final UserModel user;

  @override
  State<_DashboardScaffold> createState() => _DashboardScaffoldState();
}

class _DashboardScaffoldState extends State<_DashboardScaffold> {
  static const double _maxWidth = 720;
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final ref = context.read<ReferenceDataViewModel>();
      if (ref.status == ReferenceDataStatus.idle) ref.load();
      context.read<DraftsViewModel>().load(widget.user.userId);
    });
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _startNewComplaint() async {
    final drafts = context.read<DraftsViewModel>();
    await Navigator.of(context).pushNamed(AppRoutes.submitComplaint);
    await drafts.load(widget.user.userId);
  }

  void _openDetails(String complaintId) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => StudentComplaintView(complaintId: complaintId),
      ),
    );
  }

  void _openMyComplaints() {
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const MyComplaintsView()));
  }

  Future<void> _openDrafts() async {
    final drafts = context.read<DraftsViewModel>();
    await Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const DraftsView()));
    await drafts.load(widget.user.userId);
  }

  void _clearFilters() {
    _search.clear();
    context.read<ComplaintListViewModel>().clearFilters();
  }

  String get _firstName {
    final parts = widget.user.fullName.trim().split(RegExp(r'\s+'));
    return parts.first.isEmpty ? 'there' : parts.first;
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ComplaintListViewModel>();
    final draftCount = context.watch<DraftsViewModel>().count;

    return Scaffold(
      appBar: AppBar(
        title: const Text('CampusFix'),
        actions: [
          IconButton(
            tooltip: 'Drafts',
            onPressed: _openDrafts,
            icon: Badge(
              isLabelVisible: draftCount > 0,
              label: Text('$draftCount'),
              backgroundColor: AppColors.accent,
              textColor: AppColors.onAccent,
              child: const Icon(Icons.edit_note_outlined),
            ),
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
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _startNewComplaint,
        icon: const Icon(Icons.add),
        label: const Text('New complaint'),
      ),
      body: SafeArea(
        child: switch (vm.status) {
          DashboardStatus.loading =>
            const LoadingIndicator(message: 'Loading your complaints'),
          DashboardStatus.error => ErrorState(
              message: vm.errorMessage ?? 'Something went wrong.',
              onRetry: vm.start,
            ),
          DashboardStatus.loaded => _buildContent(context, vm),
        },
      ),
    );
  }

  Widget _buildContent(BuildContext context, ComplaintListViewModel vm) {
    final theme = Theme.of(context);
    final ref = context.watch<ReferenceDataViewModel>();
    final visible = vm.visible;

    return CustomScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverToBoxAdapter(
          child: ResponsiveCenter(
            maxWidth: _maxWidth,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 8),
                Text('Hello, $_firstName', style: theme.textTheme.titleLarge),
                const SizedBox(height: 4),
                Text('Here is where your complaints stand.',
                    style: theme.textTheme.bodyMedium),
                const SizedBox(height: 16),
                StatusSummaryCard(
                  total: vm.total,
                  counts: vm.statusCounts,
                  selected: vm.statusFilter,
                  onSelected: vm.setStatusFilter,
                ),
                const SizedBox(height: 16),
                SearchField(
                  controller: _search,
                  onChanged: vm.setQuery,
                  hint: 'Search by title, ticket ID or room',
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        vm.hasActiveFilter
                            ? 'Results (${visible.length})'
                            : 'Recent complaints',
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                    if (vm.hasActiveFilter)
                      TextButton(
                        onPressed: _clearFilters,
                        child: const Text('Clear filters'),
                      )
                    else
                      TextButton(
                        onPressed: _openMyComplaints,
                        child: const Text('View all'),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        ),
        if (visible.isEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 32),
              child: vm.total == 0
                  ? EmptyState(
                      scrollable: false,
                      icon: Icons.inbox_outlined,
                      title: 'No complaints yet',
                      message:
                          'Report a campus issue and track it here from start to finish.',
                      actionLabel: 'Submit a complaint',
                      onAction: _startNewComplaint,
                    )
                  : EmptyState(
                      scrollable: false,
                      icon: Icons.search_off_outlined,
                      title: 'No matching complaints',
                      message: 'Try a different search or clear the filters.',
                      actionLabel: 'Clear filters',
                      onAction: _clearFilters,
                    ),
            ),
          )
        else
          SliverList(
            delegate: SliverChildBuilderDelegate(
              (context, index) {
                final complaint = visible[index];
                return ResponsiveCenter(
                  maxWidth: _maxWidth,
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                  child: ComplaintCard(
                    complaint: complaint,
                    categoryName: ref.categoryById(complaint.categoryId)?.name,
                    labels: [
                      if (complaint.hasPendingWrites) 'Waiting to send',
                      if (complaint.parentComplaintId != null)
                        'Combined with another report',
                    ],
                    onTap: () => _openDetails(complaint.id),
                  ),
                );
              },
              childCount: visible.length,
            ),
          ),
        // Keeps the last card clear of the floating button.
        const SliverToBoxAdapter(child: SizedBox(height: 96)),
      ],
    );
  }
}
