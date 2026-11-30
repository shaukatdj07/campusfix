import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/utils/responsive.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/error_state.dart';
import '../../core/widgets/loading_indicator.dart';
import '../../core/widgets/status_badge.dart';
import '../../data/repositories/complaint_repository.dart';
import '../../models/complaint.dart';
import '../../viewmodels/complaint_details_viewmodel.dart';
import '../../viewmodels/reference_data_viewmodel.dart';
import 'image_viewer_view.dart';
import 'widgets/status_timeline.dart';

typedef ComplaintActionsBuilder = Widget Function(
  BuildContext context,
  Complaint complaint,
);

/// Complaint details and timeline. Students use the defaults. The admin
/// review screen turns on [showPriority] and adds its actions through
/// [actionsBuilder].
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
      DetailsStatus.loading =>
        const LoadingIndicator(message: 'Loading complaint'),
      DetailsStatus.error => ErrorState(
          message: vm.errorMessage ?? 'Something went wrong.',
          onRetry: vm.start,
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

    final rows = <_DetailRowData>[
      _DetailRowData('Category', categoryName),
      if (showPriority) _DetailRowData('Priority', c.priority.label),
      if (location.isNotEmpty) _DetailRowData('Location', location),
      if (c.latitude != null && c.longitude != null)
        _DetailRowData(
          'Pinned on map',
          '${c.latitude!.toStringAsFixed(5)}, ${c.longitude!.toStringAsFixed(5)}',
        ),
      _DetailRowData('Submitted', DateFormatter.dateTime(c.createdAt)),
      if (c.parentComplaintId != null)
        _DetailRowData('Combined with',
            'Ticket ${c.parentComplaintId}. Progress follows the main ticket.'),
      if (c.linkedComplaintIds.isNotEmpty)
        _DetailRowData('Combined reports',
            '${c.linkedComplaintIds.length} duplicate ${c.linkedComplaintIds.length == 1 ? 'report follows' : 'reports follow'} this ticket.'),
      if (c.assignedDepartmentId != null)
        _DetailRowData(
            'Assigned to', ref.departmentName(c.assignedDepartmentId!)),
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: ResponsiveCenter(
        maxWidth: 720,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: SelectableText(c.id, style: theme.textTheme.bodyMedium),
                ),
                const SizedBox(width: 12),
                StatusBadge(status: c.status),
              ],
            ),
            const SizedBox(height: 8),
            Text(c.title, style: theme.textTheme.titleLarge),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < rows.length; i++) ...[
                      _DetailRow(data: rows[i]),
                      if (i != rows.length - 1) const SizedBox(height: 12),
                    ],
                  ],
                ),
              ),
            ),
            if (actionsBuilder != null) ...[
              const SizedBox(height: 24),
              actionsBuilder!(context, c),
            ],
            if (c.description.trim().isNotEmpty) ...[
              const SizedBox(height: 24),
              Text('Description', style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
              Text(c.description, style: theme.textTheme.bodyLarge),
            ],
            if (c.imageUrls.isNotEmpty) ...[
              const SizedBox(height: 24),
              Text('Photos', style: theme.textTheme.titleMedium),
              const SizedBox(height: 12),
              _PhotoStrip(urls: c.imageUrls),
            ],
            if (c.resolutionImageUrls.isNotEmpty) ...[
              const SizedBox(height: 24),
              Text('Resolution photos', style: theme.textTheme.titleMedium),
              const SizedBox(height: 12),
              _PhotoStrip(urls: c.resolutionImageUrls),
            ],
            const SizedBox(height: 24),
            Text('Progress', style: theme.textTheme.titleMedium),
            const SizedBox(height: 12),
            _TimelineSection(vm: vm),
          ],
        ),
      ),
    );
  }
}

class _DetailRowData {
  const _DetailRowData(this.label, this.value);
  final String label;
  final String value;
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.data});

  final _DetailRowData data;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(data.label, style: theme.textTheme.bodyMedium),
        const SizedBox(height: 2),
        Text(data.value, style: theme.textTheme.bodyLarge),
      ],
    );
  }
}

class _PhotoStrip extends StatelessWidget {
  const _PhotoStrip({required this.urls});

  final List<String> urls;

  @override
  Widget build(BuildContext context) {
    const size = 96.0;

    return SizedBox(
      height: size,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: urls.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, i) => InkWell(
          borderRadius: AppTheme.borderRadius,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => ImageViewerView(urls: urls, initialIndex: i),
            ),
          ),
          child: ClipRRect(
            borderRadius: AppTheme.borderRadius,
            child: Image.network(
              urls[i],
              width: size,
              height: size,
              fit: BoxFit.cover,
              cacheWidth: 288,
              loadingBuilder: (context, child, progress) => progress == null
                  ? child
                  : const SizedBox(
                      width: size,
                      height: size,
                      child: Center(
                        child: SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ),
                    ),
              errorBuilder: (context, error, stack) => const SizedBox(
                width: size,
                height: size,
                child: Icon(Icons.broken_image_outlined),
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
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (vm.history.isEmpty) {
      return Text('No updates yet.', style: theme.textTheme.bodyMedium);
    }
    return StatusTimeline(entries: vm.history);
  }
}
