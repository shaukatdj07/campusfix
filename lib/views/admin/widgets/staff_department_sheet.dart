import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_dropdown_field.dart';
import '../../../models/department.dart';

/// Bottom sheet to pick a new department for a staff member. Returns the new
/// department id, or null if cancelled or unchanged.
Future<String?> showStaffDepartmentSheet(
  BuildContext context, {
  required String staffName,
  required String? currentDepartmentId,
  required List<Department> departments,
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    elevation: 0,
    shape: const RoundedRectangleBorder(
      borderRadius:
          BorderRadius.vertical(top: Radius.circular(AppTheme.radius)),
    ),
    builder: (_) => _StaffDepartmentSheet(
      staffName: staffName,
      currentDepartmentId: currentDepartmentId,
      departments: departments,
    ),
  );
}

class _StaffDepartmentSheet extends StatefulWidget {
  const _StaffDepartmentSheet({
    required this.staffName,
    required this.currentDepartmentId,
    required this.departments,
  });

  final String staffName;
  final String? currentDepartmentId;
  final List<Department> departments;

  @override
  State<_StaffDepartmentSheet> createState() => _StaffDepartmentSheetState();
}

class _StaffDepartmentSheetState extends State<_StaffDepartmentSheet> {
  late String? _selected = widget.departments
          .any((d) => d.id == widget.currentDepartmentId)
      ? widget.currentDepartmentId
      : null;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final changed = _selected != null && _selected != widget.currentDepartmentId;

    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + bottomInset),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Change department', style: theme.textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(widget.staffName, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 16),
            AppDropdownField<String>(
              label: 'Department',
              value: _selected,
              items: [
                for (final d in widget.departments)
                  DropdownMenuItem(
                    value: d.id,
                    child: Text(d.name, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (id) => setState(() => _selected = id),
            ),
            const SizedBox(height: 16),
            AppButton(
              label: 'Save',
              onPressed:
                  changed ? () => Navigator.of(context).pop(_selected) : null,
            ),
            const SizedBox(height: 8),
            AppButton(
              label: 'Cancel',
              style: AppButtonStyle.outlined,
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    );
  }
}
