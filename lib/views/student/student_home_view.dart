import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/responsive.dart';
import '../../core/widgets/animated_count.dart';
import '../../core/widgets/complaint_card.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/fade_slide_in.dart';
import '../../core/widgets/header_panel.dart';
import '../../core/widgets/search_field.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/skeleton.dart';
import '../../data/repositories/complaint_repository.dart';
import '../../models/user_model.dart';
import '../../viewmodels/complaint_list_viewmodel.dart';
import '../../viewmodels/drafts_viewmodel.dart';
import '../../viewmodels/reference_data_viewmodel.dart';
import 'student_complaint_view.dart';
import 'widgets/status_tile_grid.dart';

/// Home tab of the student area.
class StudentHomeView extends StatelessWidget {
  const StudentHomeView({
    super.key,
    required this.user,
    required this.onOpenTab,
  });

  final UserModel user;

  /// Switches the student shell to another tab (1 complaints, 2 drafts).
  final ValueChanged<int> onOpenTab;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<ComplaintListViewModel>(
      create: (ctx) => ComplaintListViewModel(
        ctx.read<ComplaintRepository>(),
        user.userId,
      )..start(),
      child: _HomeBody(user: user, onOpenTab: onOpenTab),
    );
  }
}

class _HomeBody extends StatefulWidget {
  const _HomeBody({required this.user, required this.onOpenTab});

  final UserModel user;
  final ValueChanged<int> onOpenTab;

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
      // Light status bar icons while the navy header is under them.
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

  void _clearFilters() {
    _search.clear();
    context.read<ComplaintListViewModel>().clearFilters();
  }

  String get _firstName {
    final parts = widget.user.fullName.trim().split(RegExp(r'\s+'));
    return parts.first.isEmpty ? 'there' : parts.first;
  }

  String get _initial => _firstName == 'there' ? '?' : _firstName[0].toUpperCase();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final vm = context.watch<ComplaintListViewModel>();
    final ref = context.watch<ReferenceDataViewModel>();
    final visible = vm.visible;

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _startNewComplaint,
        icon: const Icon(Icons.add_rounded),
        label: const Text('New complaint'),
      ),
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
                              Text('Hello, $_firstName',
                                  style: theme.textTheme.headlineMedium
                                      ?.copyWith(color: AppColors.onNavy),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis),
                              const SizedBox(height: 2),
                              Text('Welcome back to CampusFix',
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
                                const SizedBox(height: 4),
                                GestureDetector(
                                  onTap: () => widget.onOpenTab(1),
                                  child: Text('View all  >',
                                      style: theme.textTheme.titleSmall
                                          ?.copyWith(
                                              color: AppColors.accentLight)),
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
                      title: 'Status overview',
                      actionLabel:
                          vm.statusFilter == null ? null : 'Clear filter',
                      onAction: vm.statusFilter == null
                          ? null
                          : () => vm.setStatusFilter(null),
                    ),
                    const SizedBox(height: 12),
                    FadeSlideIn(
                      child: StatusTileGrid(
                        counts: vm.statusCounts,
                        selected: vm.statusFilter,
                        onSelected: vm.setStatusFilter,
                      ),
                    ),
                    const SizedBox(height: 24),
                    const SectionHeader(title: 'Quick actions'),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _QuickAction(
                            icon: Icons.add_comment_outlined,
                            label: 'Report issue',
                            onTap: _startNewComplaint,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _QuickAction(
                            icon: Icons.track_changes_outlined,
                            label: 'Track status',
                            onTap: () => widget.onOpenTab(1),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _QuickAction(
                            icon: Icons.edit_note_outlined,
                            label: 'Drafts',
                            onTap: () => widget.onOpenTab(2),
                          ),
                        ),
                      ],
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
                          ? 'Results (${visible.length})'
                          : 'Recent complaints',
                      actionLabel:
                          vm.hasActiveFilter ? 'Clear filters' : 'View all',
                      onAction: vm.hasActiveFilter
                          ? _clearFilters
                          : () => widget.onOpenTab(1),
                    ),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ),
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
            else if (visible.isEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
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
                          message:
                              'Try a different search or clear the filters.',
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
                      maxWidth: 720,
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                      child: FadeSlideIn(
                        delay: Duration(milliseconds: 40 * index),
                        child: ComplaintCard(
                          complaint: complaint,
                          categoryName:
                              ref.categoryById(complaint.categoryId)?.name,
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
                  childCount: visible.length,
                ),
              ),
            // Keeps the last card clear of the floating button.
            const SliverToBoxAdapter(child: SizedBox(height: 96)),
          ],
        ),
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
          child: Column(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(
                  color: AppColors.secondary,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: AppColors.accent),
              ),
              const SizedBox(height: 10),
              Text(
                label,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: AppColors.textPrimary,
                    ),
                textAlign: TextAlign.center,
                maxLines: 2,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
