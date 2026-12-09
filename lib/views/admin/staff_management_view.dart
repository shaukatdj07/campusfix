import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/utils/responsive.dart';
import '../../core/widgets/app_dialog.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/error_state.dart';
import '../../core/widgets/fade_slide_in.dart';
import '../../core/widgets/label_badge.dart';
import '../../core/widgets/skeleton.dart';
import '../../data/repositories/staff_repository.dart';
import '../../models/user_model.dart';
import '../../viewmodels/management_status.dart';
import '../../viewmodels/reference_data_viewmodel.dart';
import '../../viewmodels/staff_management_viewmodel.dart';
import 'staff_form_view.dart';
import 'widgets/staff_department_sheet.dart';

class StaffManagementView extends StatelessWidget {
  const StaffManagementView({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<StaffManagementViewModel>(
      create: (ctx) =>
          StaffManagementViewModel(ctx.read<StaffRepository>())..start(),
      child: const _StaffScaffold(),
    );
  }
}

class _StaffScaffold extends StatefulWidget {
  const _StaffScaffold();

  @override
  State<_StaffScaffold> createState() => _StaffScaffoldState();
}

class _StaffScaffoldState extends State<_StaffScaffold> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final ref = context.read<ReferenceDataViewModel>();
      if (ref.status == ReferenceDataStatus.idle) ref.load();
    });
  }

  void _openCreate() {
    final vm = context.read<StaffManagementViewModel>();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider<StaffManagementViewModel>.value(
          value: vm,
          child: const StaffFormView(),
        ),
      ),
    );
  }

  Future<void> _confirmDelete(UserModel staff) async {
    final vm = context.read<StaffManagementViewModel>();
    final messenger = ScaffoldMessenger.of(context);

    final confirmed = await showAppDialog<bool>(
      context: context,
      title: 'Delete ${staff.fullName}?',
      message:
          'They will no longer be able to use CampusFix. Their sign-in account stays in Firebase Authentication, so remove it there as well if you want to reuse the email address.',
      actions: const [
        AppDialogAction(label: 'Cancel', value: false),
        AppDialogAction(label: 'Delete', value: true, isPrimary: true),
      ],
    );
    if (confirmed != true) return;

    final error = await vm.deleteStaff(staff);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(error ?? '${staff.fullName} was deleted.'),
      ));
  }

  Future<void> _changeDepartment(UserModel staff) async {
    final vm = context.read<StaffManagementViewModel>();
    final ref = context.read<ReferenceDataViewModel>();
    final messenger = ScaffoldMessenger.of(context);

    final departmentId = await showStaffDepartmentSheet(
      context,
      staffName: staff.fullName,
      currentDepartmentId: staff.departmentId,
      departments: ref.departments,
    );
    if (departmentId == null) return;

    final error = await vm.updateDepartment(staff, departmentId);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(error ??
            '${staff.fullName} now works in ${ref.departmentName(departmentId)}.'),
      ));
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<StaffManagementViewModel>();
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
    } else if (vm.staff.isEmpty) {
      body = EmptyState(
        icon: Icons.engineering_outlined,
        title: 'No staff accounts yet',
        message: 'Create an account for each department staff member.',
        actionLabel: 'Add staff',
        onAction: _openCreate,
      );
    } else {
      body = ListView.separated(
        padding: const EdgeInsets.only(top: 16, bottom: 96),
        itemCount: vm.staff.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final staff = vm.staff[index];
          return ResponsiveCenter(
            maxWidth: 720,
            child: FadeSlideIn(
              delay: Duration(milliseconds: 40 * (index > 6 ? 6 : index)),
              child: _StaffCard(
              staff: staff,
              departmentName: staff.departmentId == null
                  ? 'No department'
                  : ref.departmentName(staff.departmentId!),
              onTap: vm.isBusy ? null : () => _changeDepartment(staff),
              onDelete: vm.isBusy ? null : () => _confirmDelete(staff),
            ),
            ),
          );
        },
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Staff accounts')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openCreate,
        icon: const Icon(Icons.person_add_alt_outlined),
        label: const Text('Add staff'),
      ),
      body: SafeArea(child: body),
    );
  }
}

class _StaffCard extends StatelessWidget {
  const _StaffCard({
    required this.staff,
    required this.departmentName,
    required this.onTap,
    required this.onDelete,
  });

  final UserModel staff;
  final String departmentName;
  final VoidCallback? onTap;
  final VoidCallback? onDelete;

  String get _initials {
    final parts = staff.fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 6, 14),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: AppColors.secondary,
                  shape: BoxShape.circle,
                ),
                child: Text(_initials,
                    style: theme.textTheme.titleMedium
                        ?.copyWith(color: AppColors.accent)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(staff.fullName,
                        style: theme.textTheme.titleMedium,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                    Text(staff.email,
                        style: theme.textTheme.bodySmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 8),
                    LabelBadge(label: departmentName),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Delete account',
                icon: const Icon(Icons.delete),
                onPressed: onDelete,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
