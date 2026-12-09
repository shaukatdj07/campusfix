import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/utils/responsive.dart';
import '../../core/widgets/complaint_card.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/fade_slide_in.dart';
import '../../core/widgets/search_field.dart';
import '../../core/widgets/skeleton.dart';
import '../../data/repositories/staff_work_repository.dart';
import '../../models/complaint_status.dart';
import '../../viewmodels/complaint_list_viewmodel.dart';
import '../../viewmodels/reference_data_viewmodel.dart';
import 'staff_complaint_view.dart';

class StaffHistoryView extends StatelessWidget {
  const StaffHistoryView({super.key, required this.departmentId});

  final String departmentId;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<ComplaintListViewModel>(
      create: (ctx) => ComplaintListViewModel.withSource(
        () => ctx
            .read<StaffWorkRepository>()
            .watchDepartmentComplaints(departmentId),
      )
        ..setStatusFilter(ComplaintStatus.resolved)
        ..start(),
      child: const _HistoryBody(),
    );
  }
}

class _HistoryBody extends StatefulWidget {
  const _HistoryBody();

  @override
  State<_HistoryBody> createState() => _HistoryBodyState();
}

class _HistoryBodyState extends State<_HistoryBody> {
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

  void _openComplaint(String complaintId) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => StaffComplaintView(complaintId: complaintId),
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
                    Text('Task history', style: theme.textTheme.headlineMedium),
                    const SizedBox(height: 2),
                    Text('Complaints your department has resolved.',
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
            Expanded(child: _buildContent(context, vm)),
          ],
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context, ComplaintListViewModel vm) {
    if (vm.status == DashboardStatus.loading) {
      return const SingleChildScrollView(child: SkeletonList(count: 3));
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
      return EmptyState(
        icon: Icons.history_outlined,
        title: _search.text.trim().isEmpty ? 'No completed tasks yet' : 'No matches',
        message: _search.text.trim().isEmpty
            ? 'Tasks you resolve will be listed here.'
            : 'Try a different search.',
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
              showPriority: true,
              categoryName: ref.categoryById(complaint.categoryId)?.name,
              onTap: () => _openComplaint(complaint.id),
            ),
          ),
        );
      },
    );
  }
}
