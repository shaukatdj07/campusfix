import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/utils/duration_formatter.dart';
import '../../core/utils/responsive.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/fade_slide_in.dart';
import '../../core/widgets/priority_indicator.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/skeleton.dart';
import '../../core/widgets/status_badge.dart';
import '../../data/repositories/complaint_repository.dart';
import '../../models/complaint.dart';
import '../../models/complaint_workflow.dart';
import '../../models/sla_policy.dart';
import '../../viewmodels/complaint_details_viewmodel.dart';
import '../../viewmodels/reference_data_viewmodel.dart';
import 'image_viewer_view.dart';
import 'widgets/status_timeline.dart';

typedef ComplaintActionsBuilder = Widget Function(
  BuildContext context,
  Complaint complaint,
);


class ComplaintDetailsView extends StatelessWidget {
  const ComplaintDetailsView({
    super.key,
    required this.complaintId,
    this.showPriority = false,
    this.actionsBuilder,
  });

  final String complaintId;
  final bool showPriority;
  final ComplaintActionsBuilder? actionsBuilder;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<ComplaintDetailsViewModel>(
      create: (ctx) => ComplaintDetailsViewModel(
        ctx.read<ComplaintRepository>(),
        complaintId,
      )..start(),
      child: _DetailsScaffold(
        showPriority: showPriority,
        actionsBuilder: actionsBuilder,
      ),
    );
  }
}

class _DetailsScaffold extends StatefulWidget {
  const _DetailsScaffold({
    required this.showPriority,
    required this.actionsBuilder,
  });

  final bool showPriority;
  final ComplaintActionsBuilder? actionsBuilder;

  @override
  State<_DetailsScaffold> createState() => _DetailsScaffoldState();
}

class _DetailsScaffoldState extends State<_DetailsScaffold> {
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
  Widget build(BuildContext context) {
    final vm = context.watch<ComplaintDetailsViewModel>();

    final Widget body = switch (vm.status) {
      DetailsStatus.loading => const _DetailsSkeleton(),
      DetailsStatus.error => EmptyState(
          icon: Icons.cloud_off_outlined,
          title: 'Something went wrong',
          message: vm.errorMessage ?? 'Please try again.',
          actionLabel: 'Try again',
          onAction: vm.start,
        ),
      DetailsStatus.notFound => const EmptyState(
          icon: Icons.search_off_outlined,
          title: 'Complaint not found',
          message: 'It may have been removed.',
        ),
      DetailsStatus.loaded => _DetailsBody(
          vm: vm,
          showPriority: widget.showPriority,
          actionsBuilder: widget.actionsBuilder,
        ),
    };

    return Scaffold(
      appBar: AppBar(title: const Text('Complaint details')),
      body: SafeArea(child: body),
    );
  }
}

class _DetailsSkeleton extends StatelessWidget {
  const _DetailsSkeleton();

  @override
  Widget build(BuildContext context) {
    return const SingleChildScrollView(
      padding: EdgeInsets.symmetric(vertical: 16),
      child: ResponsiveCenter(
        maxWidth: 720,
        child: Column(
          children: [
            SkeletonCard(),
            SizedBox(height: 16),
            SkeletonCard(),
            SizedBox(height: 16),
            SkeletonCard(),
          ],
        ),
      ),
    );
  }
}

class _DetailsBody extends StatelessWidget {
  const _DetailsBody({
    required this.vm,
    required this.showPriority,
    required this.actionsBuilder,
  });

  final ComplaintDetailsViewModel vm;
  final bool showPriority;
  final ComplaintActionsBuilder? actionsBuilder;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ref = context.watch<ReferenceDataViewModel>();
    final c = vm.complaint!;

    final categoryName = ref.categoryById(c.categoryId)?.name ?? c.categoryId;
    final location = [
      if (c.building.isNotEmpty) c.building,
      if (c.roomNumber.isNotEmpty) 'Room ${c.roomNumber}',
    ].join(', ');

    final rows = <_InfoRowData>[
      _InfoRowData(Icons.category_outlined, 'Category', categoryName),
      if (location.isNotEmpty)
        _InfoRowData(Icons.place_outlined, 'Location', location),
      if (c.latitude != null && c.longitude != null)
        _InfoRowData(
          Icons.my_location_outlined,
          'Pinned on map',
          '${c.latitude!.toStringAsFixed(5)}, ${c.longitude!.toStringAsFixed(5)}',
        ),
      _InfoRowData(Icons.calendar_today_outlined, 'Submitted',
          DateFormatter.dateTime(c.createdAt)),
      if (c.assignedDepartmentId != null)
        _InfoRowData(Icons.engineering_outlined, 'Assigned to',
            ref.departmentName(c.assignedDepartmentId!)),
      if (c.parentComplaintId != null)
        _InfoRowData(Icons.link_rounded, 'Combined with',
            'Ticket ${c.parentComplaintId}. Progress follows the main ticket.'),
      if (c.linkedComplaintIds.isNotEmpty)
        _InfoRowData(
          Icons.layers_outlined,
          'Combined reports',
          '${c.linkedComplaintIds.length} duplicate ${c.linkedComplaintIds.length == 1 ? 'report follows' : 'reports follow'} this ticket.',
        ),
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: ResponsiveCenter(
        maxWidth: 720,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FadeSlideIn(
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: SelectableText(
                              c.id,
                              style: theme.textTheme.labelMedium
                                  ?.copyWith(letterSpacing: 0.4),
                            ),
                          ),
                          const SizedBox(width: 12),
                          StatusBadge(status: c.status),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(c.title, style: theme.textTheme.titleLarge),
                      if (showPriority) ...[
                        const SizedBox(height: 12),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: PriorityIndicator(priority: c.priority),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            if (actionsBuilder != null) ...[
              const SizedBox(height: 16),
              actionsBuilder!(context, c),
            ],
            const SizedBox(height: 16),
            FadeSlideIn(
              delay: const Duration(milliseconds: 60),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      for (var i = 0; i < rows.length; i++) ...[
                        _InfoRow(data: rows[i]),
                        if (i != rows.length - 1)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 12),
                            child: Divider(),
                          ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            if (c.description.trim().isNotEmpty) ...[
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Description', style: theme.textTheme.titleMedium),
                      const SizedBox(height: 8),
                      Text(c.description, style: theme.textTheme.bodyLarge),
                    ],
                  ),
                ),
              ),
            ],
            if (c.imageUrls.isNotEmpty) ...[
              const SizedBox(height: 24),
              const SectionHeader(title: 'Photos'),
              const SizedBox(height: 12),
              _PhotoStrip(urls: c.imageUrls),
            ],
            if (c.resolutionImageUrls.isNotEmpty) ...[
              const SizedBox(height: 24),
              const SectionHeader(title: 'Resolution photos'),
              const SizedBox(height: 12),
              _PhotoStrip(urls: c.resolutionImageUrls),
            ],
            const SizedBox(height: 24),
            const SectionHeader(title: 'Track your complaint'),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: _TimelineSection(vm: vm),
              ),
            ),
            if (!ComplaintWorkflow.isFinal(c.status)) ...[
              const SizedBox(height: 16),
              _EstimateBox(complaint: c),
            ],
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

class _InfoRowData {
  const _InfoRowData(this.icon, this.label, this.value);
  final IconData icon;
  final String label;
  final String value;
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.data});

  final _InfoRowData data;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: AppColors.secondary,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(data.icon, size: 18, color: AppColors.accent),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(data.label, style: theme.textTheme.bodySmall),
              const SizedBox(height: 2),
              Text(data.value, style: theme.textTheme.bodyLarge),
            ],
          ),
        ),
      ],
    );
  }
}

class _EstimateBox extends StatelessWidget {
  const _EstimateBox({required this.complaint});

  final Complaint complaint;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final due = complaint.createdAt
        .add(Duration(hours: SlaPolicy.targetFor(complaint.priority)));
    final now = DateTime.now();
    final late = now.isAfter(due);

    final text = late
        ? 'Past the target by ${DurationFormatter.duration(now.difference(due))}'
        : 'Within ${DurationFormatter.duration(due.difference(now))}';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: late ? AppColors.errorSoft : AppColors.secondary,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Icon(Icons.schedule_rounded,
              size: 30, color: late ? AppColors.error : AppColors.accent),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Estimated resolution',
                    style: theme.textTheme.bodySmall),
                const SizedBox(height: 2),
                Text(text, style: theme.textTheme.titleMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PhotoStrip extends StatelessWidget {
  const _PhotoStrip({required this.urls});

  final List<String> urls;

  @override
  Widget build(BuildContext context) {
    const size = 104.0;

    return SizedBox(
      height: size,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: urls.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, i) => InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => ImageViewerView(urls: urls, initialIndex: i),
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.network(
              urls[i],
              width: size,
              height: size,
              fit: BoxFit.cover,
              cacheWidth: 312,
              loadingBuilder: (context, child, progress) => progress == null
                  ? child
                  : const SkeletonBox(width: size, height: size, radius: 16),
              errorBuilder: (context, error, stack) => Container(
                width: size,
                height: size,
                color: AppColors.secondary,
                child: const Icon(Icons.broken_image_outlined,
                    color: AppColors.textSecondary),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TimelineSection extends StatelessWidget {
  const _TimelineSection({required this.vm});

  final ComplaintDetailsViewModel vm;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (vm.historyError != null) {
      return Text(vm.historyError!, style: theme.textTheme.bodyMedium);
    }
    if (!vm.historyLoaded) {
      return const Column(
        children: [
          SkeletonBox(width: double.infinity, height: 18),
          SizedBox(height: 14),
          SkeletonBox(width: double.infinity, height: 18),
          SizedBox(height: 14),
          SkeletonBox(width: 200, height: 18),
        ],
      );
    }
    if (vm.history.isEmpty) {
      return Text('No updates yet.', style: theme.textTheme.bodyMedium);
    }
    return AnimatedSize(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
      alignment: Alignment.topCenter,
      child: StatusTimeline(entries: vm.history),
    );
  }
}
