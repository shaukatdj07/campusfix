import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_dropdown_field.dart';
import '../../../core/widgets/reason_sheet.dart';
import '../../../models/complaint.dart';
import '../../../models/complaint_priority.dart';
import '../../../models/complaint_status.dart';
import '../../../models/complaint_workflow.dart';
import '../../../viewmodels/admin_review_viewmodel.dart';
import '../../../viewmodels/reference_data_viewmodel.dart';


/// Review actions for one complaint. Shows only what the current status allows.
class AdminActionsPanel extends StatefulWidget {
  const AdminActionsPanel({super.key, required this.complaint});

  final Complaint complaint;

  @override
  State<AdminActionsPanel> createState() => _AdminActionsPanelState();
}

class _AdminActionsPanelState extends State<AdminActionsPanel> {
  ComplaintPriority? _selectedPriority;
  String? _selectedDepartment;

  @override
  void didUpdateWidget(AdminActionsPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    final a = oldWidget.complaint;
    final b = widget.complaint;
    // The complaint changed (for example after an action): start fresh.
    if (a.status != b.status ||
        a.priority != b.priority ||
        a.assignedDepartmentId != b.assignedDepartmentId) {
      _selectedPriority = null;
      _selectedDepartment = null;
    }
  }

  ComplaintPriority get _priority =>
      _selectedPriority ?? widget.complaint.priority;

  /// Admin's choice, else the current department, else the category default.
  String? _departmentFor(ReferenceDataViewModel ref) {
    final c = widget.complaint;
    final candidate = _selectedDepartment ??
        c.assignedDepartmentId ??
        ref.categoryById(c.categoryId)?.defaultDepartmentId;
    final exists = ref.departments.any((d) => d.id == candidate);
    return exists ? candidate : null;
  }

  Future<void> _run(
    Future<String?> Function() action,
    String successMessage,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final error = await action();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(error ?? successMessage)));
  }

  Future<void> _reject(AdminReviewViewModel vm) async {
    final reason = await showReasonSheet(
      context,
      title: 'Reject complaint',
      message: 'The student will see this reason in the complaint timeline.',
      fieldLabel: 'Reason for rejection',
      confirmLabel: 'Reject complaint',
    );
    if (reason == null || !mounted) return;
    await _run(() => vm.reject(widget.complaint, reason), 'Complaint rejected.');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final vm = context.watch<AdminReviewViewModel>();
    final ref = context.watch<ReferenceDataViewModel>();
    final c = widget.complaint;
    final busy = vm.isBusy;
    final department = _departmentFor(ref);
    final departmentName = department == null ? '' : ref.departmentName(department);

    if (c.parentComplaintId != null) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Admin actions', style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
              Text(
                'This report follows ticket ${c.parentComplaintId}. Change its status, priority or department on the main ticket.',
                style: theme.textTheme.bodyMedium,
              ),
            ],
          ),
        ),
      );
    }

    final children = <Widget>[
      Text('Admin actions', style: theme.textTheme.titleMedium),
      const SizedBox(height: 16),
    ];

    if (ComplaintWorkflow.canChangePriority(c.status)) {
      children.addAll([
        AppDropdownField<ComplaintPriority>(
          key: ValueKey('priority-${c.status.name}-${c.priority.name}'),
          label: 'Priority',
          value: c.priority,
          enabled: !busy,
          items: [
            for (final p in ComplaintPriority.values)
              DropdownMenuItem(value: p, child: Text(p.label)),
          ],
          onChanged: (p) => setState(() => _selectedPriority = p),
        ),
        const SizedBox(height: 12),
        AppButton(
          label: 'Update priority',
          style: AppButtonStyle.outlined,
          onPressed: busy || _priority == c.priority
              ? null
              : () => _run(
                    () => vm.changePriority(c, _priority),
                    'Priority set to ${_priority.label}.',
                  ),
        ),
        const SizedBox(height: 24),
      ]);
    }

    DropdownMenuItem<String> departmentItem(String id, String name) =>
        DropdownMenuItem(value: id, child: Text(name, overflow: TextOverflow.ellipsis));

    Widget departmentField() => AppDropdownField<String>(
          key: ValueKey(
              'dept-${c.status.name}-${c.assignedDepartmentId}-${department ?? 'none'}'),
          label: 'Department',
          value: department,
          enabled: !busy,
          items: [for (final d in ref.departments) departmentItem(d.id, d.name)],
          onChanged: (id) => setState(() => _selectedDepartment = id),
        );

    switch (c.status) {
      case ComplaintStatus.pending:
        children.addAll([
          Text('Verify this report to begin the review, or reject it.',
              style: theme.textTheme.bodyMedium),
          const SizedBox(height: 12),
          AppButton(
            label: 'Start review',
            isLoading: busy,
            onPressed: busy
                ? null
                : () => _run(() => vm.startReview(c), 'Review started.'),
          ),
          const SizedBox(height: 12),
          AppButton(
            label: 'Reject complaint',
            style: AppButtonStyle.outlined,
            onPressed: busy ? null : () => _reject(vm),
          ),
        ]);
      case ComplaintStatus.underReview:
        children.addAll([
          Text(
              'Choose the department that will handle this. The category default is selected first.',
              style: theme.textTheme.bodyMedium),
          const SizedBox(height: 12),
          departmentField(),
          const SizedBox(height: 12),
          AppButton(
            label: 'Assign department',
            isLoading: busy,
            onPressed: busy || department == null
                ? null
                : () => _run(
                      () => vm.assign(
                        c,
                        departmentId: department,
                        departmentName: departmentName,
                        priority: _priority,
                      ),
                      'Assigned to $departmentName.',
                    ),
          ),
          const SizedBox(height: 12),
          AppButton(
            label: 'Reject complaint',
            style: AppButtonStyle.outlined,
            onPressed: busy ? null : () => _reject(vm),
          ),
        ]);
      case ComplaintStatus.assigned:
        children.addAll([
          Text('Change the department to reroute this complaint.',
              style: theme.textTheme.bodyMedium),
          const SizedBox(height: 12),
          departmentField(),
          const SizedBox(height: 12),
          AppButton(
            label: 'Reroute',
            style: AppButtonStyle.outlined,
            isLoading: busy,
            onPressed: busy ||
                    department == null ||
                    department == c.assignedDepartmentId
                ? null
                : () => _run(
                      () => vm.reroute(
                        c,
                        departmentId: department,
                        departmentName: departmentName,
                      ),
                      'Rerouted to $departmentName.',
                    ),
          ),
        ]);
      case ComplaintStatus.inProgress:
        children.add(Text('Department staff are working on this complaint.',
            style: theme.textTheme.bodyMedium));
      case ComplaintStatus.resolved:
      case ComplaintStatus.rejected:
        children.add(Text(
            'This complaint is closed. No further admin actions are available.',
            style: theme.textTheme.bodyMedium));
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    );
  }
}
