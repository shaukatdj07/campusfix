import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/utils/responsive.dart';
import '../../core/widgets/complaint_card.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/error_state.dart';
import '../../core/widgets/loading_indicator.dart';
import '../../core/widgets/search_field.dart';
import '../../data/repositories/staff_work_repository.dart';
import '../../models/complaint_status.dart';
import '../../models/user_model.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/complaint_list_viewmodel.dart';
import '../../viewmodels/reference_data_viewmodel.dart';
import '../student/widgets/status_filter_chips.dart';
import '../shared/profile_view.dart';
import 'staff_complaint_view.dart';

/// Work queue of the staff member's own department.
class StaffDashboardView extends StatelessWidget {
  const StaffDashboardView({super.key, required this.user});

  final UserModel user;

  @override
  Widget build(BuildContext context) {
    final departmentId = user.departmentId;

    if (departmentId == null || departmentId.isEmpty) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Work queue'),
          actions: [_accountButton(context), _signOutButton(context)],
        ),
        body: const SafeArea(
          child: EmptyState(
            icon: Icons.engineering_outlined,
            title: 'No department assigned',
            message: 'Ask an administrator to assign you to a department.',
          ),
        ),
      );
    }

    return ChangeNotifierProvider<ComplaintListViewModel>(
      create: (ctx) => ComplaintListViewModel.withSource(
        () => ctx
            .read<StaffWorkRepository>()
            .watchDepartmentComplaints(departmentId),
      )..start(),
      child: _StaffScaffold(user: user, departmentId: departmentId),
    );
  }
}

Widget _accountButton(BuildContext context) => IconButton(
      tooltip: 'Account',
      icon: const Icon(Icons.account_circle_outlined),
      onPressed: () => Navigator.of(context)
          .push(MaterialPageRoute(builder: (_) => const ProfileView())),
    );

Widget _signOutButton(BuildContext context) => IconButton(
      tooltip: 'Sign out',
      icon: const Icon(Icons.logout),
      onPressed: () => context.read<AuthViewModel>().signOut(),
    );

class _StaffScaffold extends StatefulWidget {
  const _StaffScaffold({required this.user, required this.departmentId});

  final UserModel user;
  final String departmentId;

  @override
  State<_StaffScaffold> createState() => _StaffScaffoldState();
}

class _StaffScaffoldState extends State<_StaffScaffold> {
  static const _statuses = [
    ComplaintStatus.assigned,
    ComplaintStatus.inProgress,
    ComplaintStatus.resolved,
  ];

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

  void _openComplaint(String complaintId) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => StaffComplaintView(complaintId: complaintId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ComplaintListViewModel>();

    final Widget body = switch (vm.status) {
      DashboardStatus.loading =>
        const LoadingIndicator(message: 'Loading your queue'),
      DashboardStatus.error => ErrorState(
          message: vm.errorMessage ?? 'Something went wrong.',
          onRetry: vm.start,
        ),
      DashboardStatus.loaded => _buildLoaded(context, vm),
    };

    return Scaffold(
      appBar: AppBar(
        title: const Text('Work queue'),
        actions: [_accountButton(context), _signOutButton(context)],
      ),
      body: SafeArea(child: body),
    );
  }

  Widget _buildLoaded(BuildContext context, ComplaintListViewModel vm) {
    final theme = Theme.of(context);
    final ref = context.watch<ReferenceDataViewModel>();
    final counts = vm.statusCounts;
    final active = (counts[ComplaintStatus.assigned] ?? 0) +
        (counts[ComplaintStatus.inProgress] ?? 0);
    final results = vm.filtered;

    final Widget list;
    if (results.isEmpty) {
      list = vm.total == 0
          ? const EmptyState(
              icon: Icons.assignment_outlined,
              title: 'Nothing assigned yet',
              message: 'Complaints routed to your department appear here.',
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
              categoryName: ref.categoryById(complaint.categoryId)?.name,
              onTap: () => _openComplaint(complaint.id),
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
                '${ref.departmentName(widget.departmentId)} | $active active',
                style: theme.textTheme.bodyMedium,
              ),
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
          statuses: _statuses,
          total: vm.total,
          counts: counts,
          selected: vm.statusFilter,
          onSelected: vm.setStatusFilter,
        ),
        const SizedBox(height: 12),
        Expanded(child: list),
      ],
    );
  }
}
