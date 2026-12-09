import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/status_colors.dart';
import '../../core/utils/duration_formatter.dart';
import '../../core/utils/responsive.dart';
import '../../core/widgets/animated_count.dart';
import '../../core/widgets/bar_list.dart';
import '../../core/widgets/complaint_card.dart';
import '../../core/widgets/donut_chart.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/error_banner.dart';
import '../../core/widgets/fade_slide_in.dart';
import '../../core/widgets/form_section.dart';
import '../../core/widgets/line_chart.dart';
import '../../core/widgets/skeleton.dart';
import '../../core/widgets/star_rating.dart';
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
      child: const _AnalyticsBody(),
    );
  }
}

class _AnalyticsBody extends StatefulWidget {
  const _AnalyticsBody();

  @override
  State<_AnalyticsBody> createState() => _AnalyticsBodyState();
}

class _AnalyticsBodyState extends State<_AnalyticsBody> {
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
    final theme = Theme.of(context);
    final vm = context.watch<AnalyticsViewModel>();

    final Widget content;
    if (vm.status == AnalyticsStatus.loading) {
      content = const SingleChildScrollView(child: SkeletonList(count: 4));
    } else if (vm.status == AnalyticsStatus.error || vm.report == null) {
      content = EmptyState(
        icon: Icons.cloud_off_outlined,
        title: 'Could not load analytics',
        message: vm.errorMessage ?? 'Please try again.',
        actionLabel: 'Try again',
        onAction: vm.load,
      );
    } else if (!vm.hasData) {
      content = const EmptyState(
        icon: Icons.insights_outlined,
        title: 'No data yet',
        message: 'Analytics appear once students submit complaints.',
      );
    } else {
      content = RefreshIndicator(
        onRefresh: vm.load,
        child: _ReportList(vm: vm, report: vm.report!),
      );
    }

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ResponsiveCenter(
              maxWidth: 720,
              child: Padding(
                padding: const EdgeInsets.only(top: 16, bottom: 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Analytics',
                              style: theme.textTheme.headlineMedium),
                          const SizedBox(height: 2),
                          Text('How campus issues are being handled.',
                              style: theme.textTheme.bodyMedium),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Refresh',
                      icon: const Icon(Icons.refresh_rounded),
                      onPressed: vm.load,
                    ),
                  ],
                ),
              ),
            ),
            Expanded(child: content),
          ],
        ),
      ),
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
    final week = vm.lastSevenDays;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 24),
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
              _RangeSelector(selected: vm.range, onSelected: vm.setRange),
              const SizedBox(height: 16),
              FadeSlideIn(
                child: FormSection(
                  icon: Icons.dashboard_outlined,
                  title: 'Overview',
                  children: [
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final width = (constraints.maxWidth - 12) / 2;
                        return Wrap(
                          spacing: 12,
                          runSpacing: 12,
                          children: [
                            SizedBox(
                              width: width,
                              child: _Metric(
                                label: 'Reports',
                                value: report.total,
                                palette: const TonePalette(
                                    AppColors.navyLight, AppColors.secondary),
                              ),
                            ),
                            SizedBox(
                              width: width,
                              child: _Metric(
                                label: 'Still open',
                                value: report.open,
                                palette: StatusColors.ofStatus(
                                    ComplaintStatus.pending),
                              ),
                            ),
                            SizedBox(
                              width: width,
                              child: _Metric(
                                label: 'Resolved',
                                value: report.resolved,
                                palette: StatusColors.ofStatus(
                                    ComplaintStatus.resolved),
                              ),
                            ),
                            SizedBox(
                              width: width,
                              child: _Metric(
                                label: 'Rejected',
                                value: report.rejected,
                                palette: StatusColors.ofStatus(
                                    ComplaintStatus.rejected),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 16),
                    _KeyValue(
                      'Resolution rate',
                      rate == null ? 'No data' : '${(rate * 100).round()}%',
                    ),
                    const Divider(height: 24),
                    _KeyValue(
                      'Average time to resolve',
                      report.averageResolutionHours == null
                          ? 'No data'
                          : DurationFormatter.hours(
                              report.averageResolutionHours!),
                      note: report.resolutionSamples == 0
                          ? null
                          : 'From ${report.resolutionSamples} resolved',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              FormSection(
                icon: Icons.donut_large_outlined,
                title: 'By status',
                children: [
                  Center(
                    child: DonutChart(
                      centerLabel: 'Total',
                      segments: [
                        for (final s in ComplaintStatus.values)
                          DonutSegment(
                            value: (report.statusCounts[s] ?? 0).toDouble(),
                            color: StatusColors.ofStatus(s).foreground,
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  for (final s in ComplaintStatus.values)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: StatusColors.ofStatus(s).foreground,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(s.label,
                                style: theme.textTheme.bodyLarge),
                          ),
                          AnimatedCount(
                            value: report.statusCounts[s] ?? 0,
                            style: theme.textTheme.titleMedium,
                          ),
                        ],
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              FormSection(
                icon: Icons.show_chart_rounded,
                title: 'Reports in the last 7 days',
                children: [
                  LineChart(
                    points: [for (final d in week) LinePoint(d.label, d.count)],
                  ),
                ],
              ),
              const SizedBox(height: 16),
              FormSection(
                icon: Icons.alarm_rounded,
                title: 'Overdue now',
                children: [
                  _OverdueBody(report: report, categoryName: categoryName),
                ],
              ),
              const SizedBox(height: 16),
              FormSection(
                icon: Icons.category_outlined,
                title: 'By category',
                children: [
                  report.categoryCounts.isEmpty
                      ? Text('No reports in this period.',
                          style: theme.textTheme.bodyMedium)
                      : BarList(items: [
                          for (final e in report.categoryCounts)
                            BarItem(categoryName(e.key), e.value),
                        ]),
                ],
              ),
              const SizedBox(height: 16),
              FormSection(
                icon: Icons.apartment_outlined,
                title: 'By department',
                children: [
                  if (report.departments.isEmpty)
                    Text('No complaints have been assigned yet.',
                        style: theme.textTheme.bodyMedium)
                  else
                    for (var i = 0; i < report.departments.length; i++) ...[
                      _DepartmentRow(
                        name: ref
                            .departmentName(report.departments[i].departmentId),
                        stats: report.departments[i],
                      ),
                      if (i != report.departments.length - 1)
                        const Divider(height: 24),
                    ],
                ],
              ),
              const SizedBox(height: 16),
              FormSection(
                icon: Icons.star_outline_rounded,
                title: 'Student satisfaction',
                children: [_SatisfactionBody(report: report)],
              ),
              const SizedBox(height: 16),
              Text(
                'Targets by priority: ${ComplaintPriority.values.reversed.map((p) => '${p.label} ${SlaPolicy.targetFor(p)} h').join(', ')}. Combined duplicate reports are counted as submitted reports, but not as extra workload.',
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _RangeSelector extends StatelessWidget {
  const _RangeSelector({required this.selected, required this.onSelected});

  final AnalyticsRange selected;
  final ValueChanged<AnalyticsRange> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.secondary,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          for (final range in AnalyticsRange.values)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onSelected(range),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOut,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color:
                        range == selected ? AppColors.surface : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: range == selected
                        ? const [
                            BoxShadow(
                              color: AppColors.shadow,
                              blurRadius: 8,
                              offset: Offset(0, 2),
                            ),
                          ]
                        : null,
                  ),
                  child: Text(
                    range.label,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: range == selected
                          ? AppColors.accent
                          : AppColors.textSecondary,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({
    required this.label,
    required this.value,
    required this.palette,
  });

  final String label;
  final int value;
  final TonePalette palette;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: palette.background,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AnimatedCount(value: value, style: theme.textTheme.headlineMedium),
          const SizedBox(height: 2),
          Text(label,
              style: theme.textTheme.labelMedium
                  ?.copyWith(color: palette.foreground)),
        ],
      ),
    );
  }
}

class _KeyValue extends StatelessWidget {
  const _KeyValue(this.label, this.value, {this.note});

  final String label;
  final String value;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: theme.textTheme.bodyLarge),
              if (note != null) Text(note!, style: theme.textTheme.bodySmall),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Text(value, style: theme.textTheme.titleMedium),
      ],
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
      return Row(
        children: [
          const Icon(Icons.check_circle_outline,
              color: AppColors.success, size: 22),
          const SizedBox(width: 10),
          Text('Nothing is overdue.', style: theme.textTheme.bodyLarge),
        ],
      );
    }

    final shown = report.overdue.take(5).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('${report.overdue.length} overdue',
            style: theme.textTheme.titleLarge
                ?.copyWith(color: AppColors.error)),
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
              style: theme.textTheme.bodySmall),
        ],
      ],
    );
  }
}

class _DepartmentRow extends StatelessWidget {
  const _DepartmentRow({required this.name, required this.stats});

  final String name;
  final DepartmentStats stats;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final speed = stats.averageResolutionHours == null
        ? 'No resolved yet'
        : 'Average ${DurationFormatter.hours(stats.averageResolutionHours!)}';

    Widget chip(String text, TonePalette palette) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: palette.background,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(text,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: palette.foreground,
              )),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(name, style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            chip('Active ${stats.active}',
                StatusColors.ofStatus(ComplaintStatus.inProgress)),
            chip(
              'Overdue ${stats.overdue}',
              stats.overdue > 0
                  ? const TonePalette(AppColors.error, AppColors.errorSoft)
                  : const TonePalette(
                      AppColors.textSecondary, Color(0xFFEDF1F8)),
            ),
            chip('Resolved ${stats.resolved}',
                StatusColors.ofStatus(ComplaintStatus.resolved)),
          ],
        ),
        const SizedBox(height: 6),
        Text(speed, style: theme.textTheme.bodySmall),
      ],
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
            Text(average.toStringAsFixed(1),
                style: theme.textTheme.headlineLarge),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  StarRating(rating: average.round(), size: 22),
                  Text(
                    'from ${report.ratingCount} ${report.ratingCount == 1 ? 'rating' : 'ratings'}',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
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
