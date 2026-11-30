import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/utils/duration_formatter.dart';
import '../../core/utils/responsive.dart';
import '../../core/widgets/bar_list.dart';
import '../../core/widgets/complaint_card.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/error_banner.dart';
import '../../core/widgets/error_state.dart';
import '../../core/widgets/loading_indicator.dart';
import '../../core/widgets/star_rating.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../data/repositories/analytics_repository.dart';
import '../../models/analytics.dart';
import '../../models/complaint_priority.dart';
import '../../models/complaint_status.dart';
import '../../models/sla_policy.dart';
import '../../viewmodels/analytics_viewmodel.dart';
import '../../viewmodels/reference_data_viewmodel.dart';
import 'admin_complaint_review_view.dart';

class AnalyticsView extends StatelessWidget {
  const AnalyticsView({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<AnalyticsViewModel>(
      create: (ctx) =>
          AnalyticsViewModel(ctx.read<AnalyticsRepository>())..load(),
      child: const _AnalyticsScaffold(),
    );
  }
}

class _AnalyticsScaffold extends StatefulWidget {
  const _AnalyticsScaffold();

  @override
  State<_AnalyticsScaffold> createState() => _AnalyticsScaffoldState();
}

class _AnalyticsScaffoldState extends State<_AnalyticsScaffold> {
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
    final vm = context.watch<AnalyticsViewModel>();

    final Widget body;
    if (vm.status == AnalyticsStatus.loading) {
      body = const LoadingIndicator(message: 'Calculating');
    } else if (vm.status == AnalyticsStatus.error || vm.report == null) {
      body = ErrorState(
        message: vm.errorMessage ?? 'Something went wrong.',
        onRetry: vm.load,
      );
    } else if (!vm.hasData) {
      body = const EmptyState(
        icon: Icons.insights_outlined,
        title: 'No data yet',
        message: 'Analytics appear once students submit complaints.',
      );
    } else {
      body = RefreshIndicator(
        onRefresh: vm.load,
        child: _ReportList(vm: vm, report: vm.report!),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Analytics'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh),
            onPressed: vm.load,
          ),
        ],
      ),
      body: SafeArea(child: body),
    );
  }
}

class _ReportList extends StatelessWidget {
  const _ReportList({required this.vm, required this.report});

  final AnalyticsViewModel vm;
  final AnalyticsReport report;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ref = context.watch<ReferenceDataViewModel>();

    String categoryName(String id) => ref.categoryById(id)?.name ?? id;
    final rate = report.resolutionRate;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(vertical: 16),
      children: [
        ResponsiveCenter(
          maxWidth: 720,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (vm.errorMessage != null) ...[
                ErrorBanner(
                    message:
                        '${vm.errorMessage} Showing the last loaded numbers.'),
                const SizedBox(height: 16),
              ],
              _RangeChips(selected: vm.range, onSelected: vm.setRange),
              const SizedBox(height: 16),
              _Section(
                title: 'Overview',
                subtitle: vm.range.label,
                child: Column(
                  children: [
                    _StatRow('Reports submitted', '${report.total}'),
                    _StatRow('Still open', '${report.open}'),
                    _StatRow('Resolved', '${report.resolved}'),
                    _StatRow('Rejected', '${report.rejected}'),
                    _StatRow(
                      'Resolution rate',
                      rate == null ? 'No data' : '${(rate * 100).round()}%',
                    ),
                    _StatRow(
                      'Average time to resolve',
                      report.averageResolutionHours == null
                          ? 'No data'
                          : DurationFormatter.hours(
                              report.averageResolutionHours!),
                      note: report.resolutionSamples == 0
                          ? null
                          : 'From ${report.resolutionSamples} resolved',
                      isLast: true,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _Section(
                title: 'Overdue now',
                subtitle: 'Open tickets past their target time',
                child: _OverdueBody(report: report, categoryName: categoryName),
              ),
              const SizedBox(height: 16),
              _Section(
                title: 'By status',
                subtitle: vm.range.label,
                child: BarList(items: [
                  for (final s in ComplaintStatus.values)
                    BarItem(s.label, report.statusCounts[s] ?? 0),
                ]),
              ),
              const SizedBox(height: 16),
              _Section(
                title: 'By category',
                subtitle: vm.range.label,
                child: report.categoryCounts.isEmpty
                    ? Text('No reports in this period.',
                        style: theme.textTheme.bodyMedium)
                    : BarList(items: [
                        for (final e in report.categoryCounts)
                          BarItem(categoryName(e.key), e.value),
                      ]),
              ),
              const SizedBox(height: 16),
              _Section(
                title: 'By department',
                subtitle: 'Current workload and speed',
                child: report.departments.isEmpty
                    ? Text('No complaints have been assigned yet.',
                        style: theme.textTheme.bodyMedium)
                    : Column(
                        children: [
                          for (var i = 0; i < report.departments.length; i++)
                            _DepartmentRow(
                              name: ref.departmentName(
                                  report.departments[i].departmentId),
                              stats: report.departments[i],
                              isLast: i == report.departments.length - 1,
                            ),
                        ],
                      ),
              ),
              const SizedBox(height: 16),
              _Section(
                title: 'Student satisfaction',
                subtitle: vm.range.label,
                child: _SatisfactionBody(report: report),
              ),
              const SizedBox(height: 16),
              Text(
                'Targets by priority: ${ComplaintPriority.values.reversed.map((p) => '${p.label} ${SlaPolicy.targetFor(p)} h').join(', ')}. Combined duplicate reports are counted as submitted reports, but not as extra workload.',
                style: theme.textTheme.bodyMedium,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _RangeChips extends StatelessWidget {
  const _RangeChips({required this.selected, required this.onSelected});

  final AnalyticsRange selected;
  final ValueChanged<AnalyticsRange> onSelected;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final range in AnalyticsRange.values) ...[
            ChoiceChip(
              label: Text(range.label),
              selected: range == selected,
              onSelected: (_) => onSelected(range),
              showCheckmark: false,
              elevation: 0,
              pressElevation: 0,
              shadowColor: Colors.transparent,
              surfaceTintColor: Colors.transparent,
              backgroundColor: AppColors.surface,
              selectedColor: AppColors.secondary,
              side: BorderSide(
                color: range == selected ? AppColors.accent : AppColors.border,
              ),
              shape: const RoundedRectangleBorder(
                  borderRadius: AppTheme.borderRadius),
              labelStyle: TextStyle(
                color: AppColors.textPrimary,
                fontWeight:
                    range == selected ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
            const SizedBox(width: 8),
          ],
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child, this.subtitle});

  final String title;
  final String? subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: theme.textTheme.titleMedium),
            if (subtitle != null) ...[
              const SizedBox(height: 2),
              Text(subtitle!, style: theme.textTheme.bodyMedium),
            ],
            const SizedBox(height: 16),
            child,
          ],
        ),
      ),
    );
  }
}

class _StatRow extends StatelessWidget {
  const _StatRow(this.label, this.value, {this.note, this.isLast = false});

  final String label;
  final String value;
  final String? note;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: theme.textTheme.bodyLarge),
                if (note != null)
                  Text(note!, style: theme.textTheme.bodyMedium),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Text(value, style: theme.textTheme.titleMedium),
        ],
      ),
    );
  }
}

class _OverdueBody extends StatelessWidget {
  const _OverdueBody({required this.report, required this.categoryName});

  final AnalyticsReport report;
  final String Function(String) categoryName;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (report.overdue.isEmpty) {
      return Text('Nothing is overdue.', style: theme.textTheme.bodyLarge);
    }

    final shown = report.overdue.take(5).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('${report.overdue.length} overdue',
            style: theme.textTheme.titleLarge),
        const SizedBox(height: 12),
        for (var i = 0; i < shown.length; i++) ...[
          if (i > 0) const SizedBox(height: 12),
          ComplaintCard(
            complaint: shown[i],
            showPriority: true,
            categoryName: categoryName(shown[i].categoryId),
            labels: [
              'Overdue by ${DurationFormatter.duration(report.overdueBy[shown[i].id]!)}',
            ],
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) =>
                    AdminComplaintReviewView(complaintId: shown[i].id),
              ),
            ),
          ),
        ],
        if (report.overdue.length > shown.length) ...[
          const SizedBox(height: 12),
          Text(
              '${report.overdue.length - shown.length} more. The oldest are shown first.',
              style: theme.textTheme.bodyMedium),
        ],
      ],
    );
  }
}

class _DepartmentRow extends StatelessWidget {
  const _DepartmentRow({
    required this.name,
    required this.stats,
    required this.isLast,
  });

  final String name;
  final DepartmentStats stats;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final speed = stats.averageResolutionHours == null
        ? 'No resolved yet'
        : 'Average ${DurationFormatter.hours(stats.averageResolutionHours!)}';

    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(name, style: theme.textTheme.titleMedium),
          const SizedBox(height: 2),
          Text(
            'Active ${stats.active} | Overdue ${stats.overdue} | Resolved ${stats.resolved} | $speed',
            style: theme.textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }
}

class _SatisfactionBody extends StatelessWidget {
  const _SatisfactionBody({required this.report});

  final AnalyticsReport report;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final average = report.ratingAverage;

    if (average == null) {
      return Text('No ratings in this period.',
          style: theme.textTheme.bodyMedium);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            StarRating(rating: average.round(), size: 24),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                '${average.toStringAsFixed(1)} out of 5 from ${report.ratingCount} ${report.ratingCount == 1 ? 'rating' : 'ratings'}',
                style: theme.textTheme.bodyLarge,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        BarList(items: [
          for (var stars = 5; stars >= 1; stars--)
            BarItem(
              stars == 1 ? '1 star' : '$stars stars',
              report.ratingDistribution[stars - 1],
            ),
        ]),
      ],
    );
  }
}
