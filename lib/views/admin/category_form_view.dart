import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/utils/responsive.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_dialog.dart';
import '../../core/widgets/app_dropdown_field.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/error_banner.dart';
import '../../core/widgets/form_section.dart';
import '../../models/complaint_category.dart';
import '../../viewmodels/category_management_viewmodel.dart';
import '../../viewmodels/reference_data_viewmodel.dart';


class CategoryFormView extends StatefulWidget {
  const CategoryFormView({super.key, this.category});

  final ComplaintCategory? category;

  @override
  State<CategoryFormView> createState() => _CategoryFormViewState();
}

class _CategoryFormViewState extends State<CategoryFormView> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name =
      TextEditingController(text: widget.category?.name);
  late String? _departmentId = widget.category?.defaultDepartmentId;
  late bool _isActive = widget.category?.isActive ?? true;
  String? _error;

  bool get _isEditing => widget.category != null;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _error = null);

    final vm = context.read<CategoryManagementViewModel>();
    final ref = context.read<ReferenceDataViewModel>();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    final error = await vm.save(
      existing: widget.category,
      name: _name.text,
      departmentId: _departmentId!,
      isActive: _isActive,
    );
    if (!mounted) return;

    if (error != null) {
      setState(() => _error = error);
      return;
    }
    ref.load();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Category saved.')));
    navigator.pop();
  }

  Future<void> _delete() async {
    final category = widget.category;
    if (category == null) return;

    final confirmed = await showAppDialog<bool>(
      context: context,
      title: 'Delete ${category.name}?',
      message:
          'This cannot be undone. A category that existing complaints use cannot be deleted. Set it to inactive instead.',
      actions: const [
        AppDialogAction(label: 'Cancel', value: false),
        AppDialogAction(label: 'Delete', value: true, isPrimary: true),
      ],
    );
    if (confirmed != true || !mounted) return;

    final vm = context.read<CategoryManagementViewModel>();
    final ref = context.read<ReferenceDataViewModel>();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    final error = await vm.delete(category);
    if (!mounted) return;

    if (error != null) {
      setState(() => _error = error);
      return;
    }
    ref.load();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Category deleted.')));
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<CategoryManagementViewModel>();
    final ref = context.watch<ReferenceDataViewModel>();
    final busy = vm.isSaving;
    final departmentValue =
        ref.departments.any((d) => d.id == _departmentId) ? _departmentId : null;

    return Scaffold(
      appBar: AppBar(
          title: Text(_isEditing ? 'Edit category' : 'Add category')),
      body: SafeArea(
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: ResponsiveCenter(
            maxWidth: 560,
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AnimatedSize(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOut,
                    alignment: Alignment.topCenter,
                    child: _error == null
                        ? const SizedBox(width: double.infinity)
                        : Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: ErrorBanner(message: _error!),
                          ),
                  ),
                  FormSection(
                    icon: Icons.category_rounded,
                    title: 'Category details',
                    children: [
                      AppTextField(
                        label: 'Category name',
                        controller: _name,
                        textInputAction: TextInputAction.done,
                        validator: Validators.categoryName,
                        enabled: !busy,
                      ),
                      const SizedBox(height: 16),
                      AppDropdownField<String>(
                        label: 'Default department',
                        value: departmentValue,
                        enabled: !busy,
                        items: [
                          for (final d in ref.departments)
                            DropdownMenuItem(
                              value: d.id,
                              child: Text(d.name,
                                  overflow: TextOverflow.ellipsis),
                            ),
                        ],
                        onChanged: (id) => setState(() => _departmentId = id),
                        validator: (v) => Validators.selection(v, 'department'),
                      ),
                      const SizedBox(height: 8),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Active'),
                        subtitle: const Text(
                            'Inactive categories are hidden from the complaint form.'),
                        value: _isActive,
                        onChanged:
                            busy ? null : (v) => setState(() => _isActive = v),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  AppButton(
                    label: _isEditing ? 'Save changes' : 'Add category',
                    isLoading: busy,
                    onPressed: _submit,
                  ),
                  if (_isEditing) ...[
                    const SizedBox(height: 12),
                    AppButton(
                      label: 'Delete category',
                      icon: Icons.delete,
                      style: AppButtonStyle.danger,
                      onPressed: busy ? null : _delete,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
