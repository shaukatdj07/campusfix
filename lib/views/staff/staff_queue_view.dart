import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/status_colors.dart';
import '../../core/utils/responsive.dart';
import '../../core/widgets/animated_count.dart';
import '../../core/widgets/complaint_card.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/fade_slide_in.dart';
import '../../core/widgets/header_panel.dart';
import '../../core/widgets/search_field.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/skeleton.dart';
import '../../data/repositories/staff_work_repository.dart';
import '../../models/complaint_status.dart';
import '../../models/complaint_workflow.dart';
import '../../models/sla_policy.dart';
import '../../models/user_model.dart';
import '../../viewmodels/complaint_list_viewmodel.dart';
import '../../viewmodels/reference_data_viewmodel.dart';
import '../student/widgets/status_filter_chips.dart';
import 'staff_complaint_view.dart';


class StaffQueueView extends StatelessWidget {
  const StaffQueueView({
    super.key,
    required this.user,
    required this.departmentId,
  });

  final UserModel user;
  final String departmentId;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<ComplaintListViewModel>(
      create: (ctx) => ComplaintListViewModel.withSource(
        () => ctx
            .read<StaffWorkRepository>()
            .watchDepartmentComplaints(departmentId),
      )..start(),
      child: _QueueBody(user: user, departmentId: departmentId),
    );
  }
}

class _QueueBody extends StatefulWidget {
  const _QueueBody({required this.user, required this.departmentId});

  final UserModel user;
  final String departmentId;

  @override
  State<_QueueBody> createState() => _QueueBodyState();
}

class _QueueBodyState extends State<_QueueBody> {
  static const _statuses = [ComplaintStatus.assigned, ComplaintStatus.inProgress];

  final _search = TextEditingController();
  final _scroll = ScrollController();
  bool _lightStatusBar = true;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      final light = !_scroll.hasClients || _scroll.offset < 60;
      if (light != _lightStatusBar) setState(() => _lightStatusBar = light);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final ref = context.read<ReferenceDataViewModel>();
      if (ref.status == ReferenceDataStatus.idle) ref.load();
    });
  }

  @override
  void dispose() {
    _search.dispose();
    _scroll.dispose();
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
    final theme = Theme.of(context);
    final vm = context.watch<ComplaintListViewModel>();
    final ref = context.watch<ReferenceDataViewModel>();

    final now = DateTime.now();
    final counts = vm.statusCounts;
    final open = vm.all.where((c) => !ComplaintWorkflow.isFinal(c.status)).toList();
    final overdue = open.where((c) => SlaPolicy.isOverdue(c, now)).length;
    final results =
        vm.filtered.where((c) => !ComplaintWorkflow.isFinal(c.status)).toList();

    return Scaffold(
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: _lightStatusBar
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
        child: CustomScrollView(
          controller: _scroll,
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            SliverToBoxAdapter(
              child: HeaderPanel(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Work queue',
                        style: theme.textTheme.headlineMedium
                            ?.copyWith(color: AppColors.onNavy)),
                    const SizedBox(height: 2),
                    Text(ref.departmentName(widget.departmentId),
                        style: theme.textTheme.bodyMedium
                            ?.copyWith(color: AppColors.onNavyMuted)),
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.onNavySubtle,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: const Color(0x33FFFFFF)),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Open tasks',
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                        color: AppColors.onNavyMuted)),
                                const SizedBox(height: 4),
                                AnimatedCount(
                                  value: open.length,
                                  style: theme.textTheme.headlineLarge
                                      ?.copyWith(color: AppColors.onNavy),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              color: AppColors.accent,
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: const Icon(Icons.engineering_outlined,
                                color: Colors.white, size: 28),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: ResponsiveCenter(
                maxWidth: 720,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 24),
                    FadeSlideIn(
                      child: Row(
                        children: [
                          Expanded(
                            child: _MiniStat(
                              icon: StatusColors.iconOfStatus(
                                  ComplaintStatus.assigned),
                              label: 'New',
                              value: counts[ComplaintStatus.assigned] ?? 0,
                              palette: StatusColors.ofStatus(
                                  ComplaintStatus.assigned),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _MiniStat(
                              icon: StatusColors.iconOfStatus(
                                  ComplaintStatus.inProgress),
                              label: 'In progress',
                              value: counts[ComplaintStatus.inProgress] ?? 0,
                              palette: StatusColors.ofStatus(
                                  ComplaintStatus.inProgress),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _MiniStat(
                              icon: Icons.alarm_rounded,
                              label: 'Overdue',
                              value: overdue,
                              palette: const TonePalette(
                                  AppColors.error, AppColors.errorSoft),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    SearchField(
                      controller: _search,
                      onChanged: vm.setQuery,
                      hint: 'Search by title, ticket ID or room',
                    ),
                    const SizedBox(height: 20),
                    SectionHeader(
                      title: vm.hasActiveFilter
                          ? 'Results (${results.length})'
                          : 'Your tasks',
                      actionLabel: vm.hasActiveFilter ? 'Clear filters' : null,
                      onAction: vm.hasActiveFilter ? _clearFilters : null,
                    ),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: StatusFilterChips(
                statuses: _statuses,
                total: open.length,
                counts: counts,
                selected: vm.statusFilter,
                onSelected: vm.setStatusFilter,
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 16)),
            if (vm.status == DashboardStatus.loading)
              const SliverToBoxAdapter(child: SkeletonList(count: 3))
            else if (vm.status == DashboardStatus.error)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: EmptyState(
                    scrollable: false,
                    icon: Icons.cloud_off_outlined,
                    title: 'Something went wrong',
                    message: vm.errorMessage ?? 'Please try again.',
                    actionLabel: 'Try again',
                    onAction: vm.start,
                  ),
                ),
              )
            else if (results.isEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: open.isEmpty
                      ? const EmptyState(
                          scrollable: false,
                          icon: Icons.task_alt_outlined,
                          title: 'All caught up',
                          message:
                              'Complaints routed to your department appear here.',
                        )
                      : EmptyState(
                          scrollable: false,
                          icon: Icons.search_off_outlined,
                          title: 'No matching tasks',
                          message: 'Try a different search or another status.',
                          actionLabel: 'Clear filters',
                          onAction: _clearFilters,
                        ),
                ),
              )
            else
              SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final complaint = results[index];
                    return ResponsiveCenter(
                      maxWidth: 720,
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                      child: FadeSlideIn(
                        delay: Duration(
                            milliseconds: 40 * (index > 6 ? 6 : index)),
                        child: ComplaintCard(
                          complaint: complaint,
                          showPriority: true,
                          labels: [
                            if (SlaPolicy.isOverdue(complaint, now)) 'Overdue',
                          ],
                          categoryName:
                              ref.categoryById(complaint.categoryId)?.name,
                          onTap: () => _openComplaint(complaint.id),
                        ),
                      ),
                    );
                  },
                  childCount: results.length,
                ),
              ),
            const SliverToBoxAdapter(child: SizedBox(height: 24)),
          ],
        ),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({
    required this.icon,
    required this.label,
    required this.value,
    required this.palette,
  });

  final IconData icon;
  final String label;
  final int value;
  final TonePalette palette;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
      decoration: BoxDecoration(
        color: palette.background,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 22, color: palette.foreground),
          const SizedBox(height: 10),
          AnimatedCount(value: value, style: theme.textTheme.headlineMedium),
          Text(label,
              style: theme.textTheme.labelMedium
                  ?.copyWith(color: palette.foreground),
              maxLines: 1,
              overflow: TextOverflow.ellipsis),
        ],
      ),
    );
  }
}
