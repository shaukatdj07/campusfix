import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/utils/responsive.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/error_state.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/fade_slide_in.dart';
import '../../core/widgets/label_badge.dart';
import '../../core/widgets/skeleton.dart';
import '../../data/repositories/category_admin_repository.dart';
import '../../models/complaint_category.dart';
import '../../viewmodels/category_management_viewmodel.dart';
import '../../viewmodels/management_status.dart';
import '../../viewmodels/reference_data_viewmodel.dart';
import 'category_form_view.dart';

class CategoriesManagementView extends StatelessWidget {
  const CategoriesManagementView({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<CategoryManagementViewModel>(
      create: (ctx) => CategoryManagementViewModel(
        ctx.read<CategoryAdminRepository>(),
      )..start(),
      child: const _CategoriesScaffold(),
    );
  }
}

class _CategoriesScaffold extends StatefulWidget {
  const _CategoriesScaffold();

  @override
  State<_CategoriesScaffold> createState() => _CategoriesScaffoldState();
}

class _CategoriesScaffoldState extends State<_CategoriesScaffold> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final ref = context.read<ReferenceDataViewModel>();
      if (ref.status == ReferenceDataStatus.idle) ref.load();
    });
  }

  void _openForm(ComplaintCategory? category) {
    final vm = context.read<CategoryManagementViewModel>();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider<CategoryManagementViewModel>.value(
          value: vm,
          child: CategoryFormView(category: category),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<CategoryManagementViewModel>();
    final ref = context.watch<ReferenceDataViewModel>();

    final Widget body;
    if (vm.status == ManagementStatus.loading) {
      body = const SingleChildScrollView(
        padding: EdgeInsets.only(top: 16),
        child: SkeletonList(count: 4),
      );
    } else if (vm.status == ManagementStatus.error) {
      body = ErrorState(
        message: vm.errorMessage ?? 'Something went wrong.',
        onRetry: vm.start,
      );
    } else if (vm.categories.isEmpty) {
      body = EmptyState(
        icon: Icons.category_outlined,
        title: 'No categories yet',
        message:
            'Add a category, or load the default data from the control center.',
        actionLabel: 'Add category',
        onAction: () => _openForm(null),
      );
    } else {
      body = ListView.separated(
        padding: const EdgeInsets.only(top: 16, bottom: 96),
        itemCount: vm.categories.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final category = vm.categories[index];
          return ResponsiveCenter(
            maxWidth: 720,
            child: FadeSlideIn(
              delay: Duration(milliseconds: 40 * (index > 6 ? 6 : index)),
              child: _CategoryCard(
                category: category,
                departmentName:
                    ref.departmentName(category.defaultDepartmentId),
                onTap: () => _openForm(category),
              ),
            ),
          );
        },
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Categories')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(null),
        icon: const Icon(Icons.add),
        label: const Text('Add category'),
      ),
      body: SafeArea(child: body),
    );
  }
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({
    required this.category,
    required this.departmentName,
    required this.onTap,
  });

  final ComplaintCategory category;
  final String departmentName;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.secondary,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.category_outlined,
                    color: AppColors.accent),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(category.name,
                        style: theme.textTheme.titleMedium,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 2),
                    Text('Default: $departmentName',
                        style: theme.textTheme.bodySmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
              if (!category.isActive) ...[
                const SizedBox(width: 12),
                const LabelBadge(label: 'Inactive'),
              ] else
                const Icon(Icons.chevron_right,
                    color: AppColors.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}
