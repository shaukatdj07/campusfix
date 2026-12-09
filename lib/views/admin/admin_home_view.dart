import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/status_colors.dart';
import '../../core/utils/responsive.dart';
import '../../core/widgets/animated_count.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/complaint_card.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/fade_slide_in.dart';
import '../../core/widgets/header_panel.dart';
import '../../core/widgets/search_field.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/skeleton.dart';
import '../../data/repositories/admin_complaint_repository.dart';
import '../../models/complaint.dart';
import '../../models/complaint_status.dart';
import '../../models/duplicate_detector.dart';
import '../../models/sla_policy.dart';
import '../../models/user_model.dart';
import '../../viewmodels/complaint_list_viewmodel.dart';
import '../../viewmodels/reference_data_viewmodel.dart';
import '../student/widgets/status_filter_chips.dart';
import 'admin_complaint_review_view.dart';

class AdminHomeView extends StatelessWidget {
  const AdminHomeView({super.key, required this.user});

  final UserModel user;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<ComplaintListViewModel>(
      create: (ctx) => ComplaintListViewModel.withSource(
        () => ctx.read<AdminComplaintRepository>().watchAllComplaints(),
      )..start(),
      child: _HomeBody(user: user),
    );
  }
}

class _HomeBody extends StatefulWidget {
  const _HomeBody({required this.user});

  final UserModel user;

  @override
  State<_HomeBody> createState() => _HomeBodyState();
}

class _HomeBodyState extends State<_HomeBody> {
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

  void _openReview(String complaintId) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AdminComplaintReviewView(complaintId: complaintId),
      ),
    );
  }

  String get _initial {
    final name = widget.user.fullName.trim();
    return name.isEmpty ? 'A' : name[0].toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final vm = context.watch<ComplaintListViewModel>();
    final ref = context.watch<ReferenceDataViewModel>();

    final counts = vm.statusCounts;
    final now = DateTime.now();
    final overdue = vm.all.where((c) => SlaPolicy.isOverdue(c, now)).length;
    final duplicates = DuplicateDetector.findAll(vm.all);
    final results = vm.filtered;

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
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Admin Dashboard',
                                  style: theme.textTheme.headlineMedium
                                      ?.copyWith(color: AppColors.onNavy)),
                              const SizedBox(height: 2),
                              Text('Manage campus issues efficiently',
                                  style: theme.textTheme.bodyMedium
                                      ?.copyWith(color: AppColors.onNavyMuted)),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Container(
                          width: 44,
                          height: 44,
                          alignment: Alignment.center,
                          decoration: const BoxDecoration(
                            color: AppColors.onNavySubtle,
                            shape: BoxShape.circle,
                          ),
                          child: Text(_initial,
                              style: theme.textTheme.titleMedium
                                  ?.copyWith(color: AppColors.onNavy)),
                        ),
                      ],
                    ),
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
                                Text('Total complaints',
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                        color: AppColors.onNavyMuted)),
                                const SizedBox(height: 4),
                                AnimatedCount(
                                  value: vm.total,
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
                            child: const Icon(Icons.assignment_outlined,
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
                    SectionHeader(
                      title: 'Overview',
                      actionLabel:
                          vm.statusFilter == null ? null : 'Clear filter',
                      onAction: vm.statusFilter == null
                          ? null
                          : () => vm.setStatusFilter(null),
                    ),
                    const SizedBox(height: 12),
                    FadeSlideIn(
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final width = (constraints.maxWidth - 12) / 2;
                          return Wrap(
                            spacing: 12,
                            runSpacing: 12,
                            children: [
                              SizedBox(
                                width: width,
                                child: _StatTile(
                                  icon: StatusColors.iconOfStatus(
                                      ComplaintStatus.pending),
                                  label: 'Awaiting review',
                                  value:
                                      counts[ComplaintStatus.pending] ?? 0,
                                  palette: StatusColors.ofStatus(
                                      ComplaintStatus.pending),
                                  selected: vm.statusFilter ==
                                      ComplaintStatus.pending,
                                  onTap: () => vm.setStatusFilter(
                                      ComplaintStatus.pending),
                                ),
                              ),
                              SizedBox(
                                width: width,
                                child: _StatTile(
                                  icon: StatusColors.iconOfStatus(
                                      ComplaintStatus.inProgress),
                                  label: 'In progress',
                                  value:
                                      counts[ComplaintStatus.inProgress] ?? 0,
                                  palette: StatusColors.ofStatus(
                                      ComplaintStatus.inProgress),
                                  selected: vm.statusFilter ==
                                      ComplaintStatus.inProgress,
                                  onTap: () => vm.setStatusFilter(
                                      ComplaintStatus.inProgress),
                                ),
                              ),
                              SizedBox(
                                width: width,
                                child: _StatTile(
                                  icon: StatusColors.iconOfStatus(
                                      ComplaintStatus.resolved),
                                  label: 'Resolved',
                                  value:
                                      counts[ComplaintStatus.resolved] ?? 0,
                                  palette: StatusColors.ofStatus(
                                      ComplaintStatus.resolved),
                                  selected: vm.statusFilter ==
                                      ComplaintStatus.resolved,
                                  onTap: () => vm.setStatusFilter(
                                      ComplaintStatus.resolved),
                                ),
                              ),
                              SizedBox(
                                width: width,
                                child: _StatTile(
                                  icon: Icons.alarm_rounded,
                                  label: 'Overdue now',
                                  value: overdue,
                                  palette: const TonePalette(
                                      AppColors.error, AppColors.errorSoft),
                                  selected: false,
                                  onTap: null,
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                    if (duplicates.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      _InfoBanner(
                        icon: Icons.content_copy_outlined,
                        text:
                            '${duplicates.length} potential duplicate${duplicates.length == 1 ? '' : 's'} to review. Look for the label on a complaint.',
                      ),
                    ],
                    if (ref.status == ReferenceDataStatus.loaded &&
                        ref.isEmpty) ...[
                      const SizedBox(height: 12),
                      _SeedBanner(
                          isSeeding: ref.isSeeding, onSeed: ref.seedDefaults),
                    ],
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
                          : 'All complaints',
                      actionLabel:
                          vm.hasActiveFilter ? 'Clear filters' : null,
                      onAction: vm.hasActiveFilter ? _clearFilters : null,
                    ),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: StatusFilterChips(
                total: vm.total,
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
                  child: vm.total == 0
                      ? const EmptyState(
                          scrollable: false,
                          icon: Icons.inbox_outlined,
                          title: 'No complaints yet',
                          message: 'New student complaints will appear here.',
                        )
                      : EmptyState(
                          scrollable: false,
                          icon: Icons.search_off_outlined,
                          title: 'No matching complaints',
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
                          labels: _labelsFor(complaint, duplicates, now),
                          categoryName:
                              ref.categoryById(complaint.categoryId)?.name,
                          onTap: () => _openReview(complaint.id),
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

List<String> _labelsFor(
  Complaint complaint,
  Map<String, List<Complaint>> duplicates,
  DateTime now,
) {
  return [
    if (complaint.parentComplaintId != null)
      'Duplicate of ${complaint.parentComplaintId}',
    if (complaint.linkedComplaintIds.isNotEmpty)
      '+${complaint.linkedComplaintIds.length} combined',
    if (SlaPolicy.isOverdue(complaint, now)) 'Overdue',
    if (duplicates.containsKey(complaint.id)) 'Potential duplicate',
  ];
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.palette,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final int value;
  final TonePalette palette;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: palette.background,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected ? palette.foreground : Colors.transparent,
              width: 1.6,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 20, color: palette.foreground),
              ),
              const SizedBox(height: 12),
              AnimatedCount(value: value, style: theme.textTheme.headlineMedium),
              const SizedBox(height: 2),
              Text(label,
                  style: theme.textTheme.labelMedium
                      ?.copyWith(color: palette.foreground),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoBanner extends StatelessWidget {
  const _InfoBanner({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.secondary,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppColors.accent, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Text(text, style: Theme.of(context).textTheme.bodyLarge),
          ),
        ],
      ),
    );
  }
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
