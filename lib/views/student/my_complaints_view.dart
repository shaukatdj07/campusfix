import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_routes.dart';
import '../../core/utils/responsive.dart';
import '../../core/widgets/complaint_card.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/error_state.dart';
import '../../core/widgets/loading_indicator.dart';
import '../../core/widgets/search_field.dart';
import '../../data/repositories/complaint_repository.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/reference_data_viewmodel.dart';
import '../../viewmodels/complaint_list_viewmodel.dart';
import 'student_complaint_view.dart';
import 'widgets/status_filter_chips.dart';

/// Every complaint of the signed-in student, filtered by status.
/// Uses the shared complaint list ViewModel (list, search text, status filter).
class MyComplaintsView extends StatelessWidget {
  const MyComplaintsView({super.key});

  @override
  Widget build(BuildContext context) {
    final studentId = context.read<AuthViewModel>().user!.userId;
    return ChangeNotifierProvider<ComplaintListViewModel>(
      create: (ctx) => ComplaintListViewModel(
        ctx.read<ComplaintRepository>(),
        studentId,
      )..start(),
      child: const _MyComplaintsScaffold(),
    );
  }
}

class _MyComplaintsScaffold extends StatefulWidget {
  const _MyComplaintsScaffold();

  @override
  State<_MyComplaintsScaffold> createState() => _MyComplaintsScaffoldState();
}

class _MyComplaintsScaffoldState extends State<_MyComplaintsScaffold> {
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

  void _openDetails(String complaintId) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => StudentComplaintView(complaintId: complaintId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ComplaintListViewModel>();

    final Widget body = switch (vm.status) {
      DashboardStatus.loading =>
        const LoadingIndicator(message: 'Loading your complaints'),
      DashboardStatus.error => ErrorState(
          message: vm.errorMessage ?? 'Something went wrong.',
          onRetry: vm.start,
        ),
      DashboardStatus.loaded => _buildLoaded(context, vm),
    };

    return Scaffold(
      appBar: AppBar(title: const Text('My complaints')),
      body: SafeArea(child: body),
    );
  }

  Widget _buildLoaded(BuildContext context, ComplaintListViewModel vm) {
    final ref = context.watch<ReferenceDataViewModel>();
    final results = vm.filtered;

    final Widget list;
    if (results.isEmpty) {
      list = vm.total == 0
          ? EmptyState(
              icon: Icons.inbox_outlined,
              title: 'No complaints yet',
              message:
                  'Report a campus issue and track it here from start to finish.',
              actionLabel: 'Submit a complaint',
              onAction: () =>
                  Navigator.of(context).pushNamed(AppRoutes.submitComplaint),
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
      );
    }

    return Column(
      children: [
        const SizedBox(height: 8),
        ResponsiveCenter(
          maxWidth: 720,
          child: SearchField(
            controller: _search,
            onChanged: vm.setQuery,
            hint: 'Search by title, ticket ID or room',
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
