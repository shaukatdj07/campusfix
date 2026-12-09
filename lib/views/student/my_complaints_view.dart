import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_routes.dart';
import '../../core/utils/responsive.dart';
import '../../core/widgets/complaint_card.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/fade_slide_in.dart';
import '../../core/widgets/search_field.dart';
import '../../core/widgets/skeleton.dart';
import '../../data/repositories/complaint_repository.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/complaint_list_viewmodel.dart';
import '../../viewmodels/reference_data_viewmodel.dart';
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
      child: const _MyComplaintsBody(),
    );
  }
}

class _MyComplaintsBody extends StatefulWidget {
  const _MyComplaintsBody();

  @override
  State<_MyComplaintsBody> createState() => _MyComplaintsBodyState();
}

class _MyComplaintsBodyState extends State<_MyComplaintsBody> {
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
    final theme = Theme.of(context);
    final vm = context.watch<ComplaintListViewModel>();

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ResponsiveCenter(
              maxWidth: 720,
              child: Padding(
                padding: const EdgeInsets.only(top: 16, bottom: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('My complaints', style: theme.textTheme.headlineMedium),
                    const SizedBox(height: 2),
                    Text('Everything you have reported.',
                        style: theme.textTheme.bodyMedium),
                    const SizedBox(height: 16),
                    SearchField(
                      controller: _search,
                      onChanged: vm.setQuery,
                      hint: 'Search by title, ticket ID or room',
                    ),
                  ],
                ),
              ),
            ),
            StatusFilterChips(
              total: vm.total,
              counts: vm.statusCounts,
              selected: vm.statusFilter,
              onSelected: vm.setStatusFilter,
            ),
            const SizedBox(height: 12),
            Expanded(child: _buildContent(context, vm)),
          ],
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context, ComplaintListViewModel vm) {
    if (vm.status == DashboardStatus.loading) {
      return const SingleChildScrollView(child: SkeletonList(count: 4));
    }
    if (vm.status == DashboardStatus.error) {
      return EmptyState(
        icon: Icons.cloud_off_outlined,
        title: 'Something went wrong',
        message: vm.errorMessage ?? 'Please try again.',
        actionLabel: 'Try again',
        onAction: vm.start,
      );
    }

    final ref = context.watch<ReferenceDataViewModel>();
    final results = vm.filtered;

    if (results.isEmpty) {
      return vm.total == 0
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
    }

    return ListView.separated(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.only(bottom: 24),
      itemCount: results.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final complaint = results[index];
        return ResponsiveCenter(
          maxWidth: 720,
          child: FadeSlideIn(
            delay: Duration(milliseconds: 40 * (index > 6 ? 6 : index)),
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
          ),
        );
      },
    );
  }
}
