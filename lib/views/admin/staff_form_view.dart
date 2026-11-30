import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/utils/password_generator.dart';
import '../../core/utils/responsive.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_dropdown_field.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/error_banner.dart';
import '../../viewmodels/reference_data_viewmodel.dart';
import '../../viewmodels/staff_management_viewmodel.dart';

/// Create a department staff account. After success the temporary password is
/// shown once so the admin can hand it over.
class StaffFormView extends StatefulWidget {
  const StaffFormView({super.key});

  @override
  State<StaffFormView> createState() => _StaffFormViewState();
}

class _StaffFormViewState extends State<StaffFormView> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  String? _departmentId;
  String? _error;

  // Set after a successful creation, for the credentials screen.
  _CreatedAccount? _created;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _generatePassword() {
    setState(() => _password.text = PasswordGenerator.generate());
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _error = null);

    final vm = context.read<StaffManagementViewModel>();
    final ref = context.read<ReferenceDataViewModel>();
    final email = _email.text.trim().toLowerCase();
    final password = _password.text;
    final departmentId = _departmentId!;

    final error = await vm.createStaff(
      fullName: _name.text,
      email: email,
      password: password,
      departmentId: departmentId,
    );
    if (!mounted) return;

    if (error != null) {
      setState(() => _error = error);
      return;
    }
    setState(() {
      _created = _CreatedAccount(
        name: _name.text.trim(),
        email: email,
        password: password,
        departmentName: ref.departmentName(departmentId),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<StaffManagementViewModel>();
    final ref = context.watch<ReferenceDataViewModel>();
    final created = _created;

    final Widget body;
    if (created != null) {
      body = _CredentialsView(account: created);
    } else if (ref.departments.isEmpty) {
      body = const EmptyState(
        icon: Icons.settings_outlined,
        title: 'No departments yet',
        message:
            'Load the default reference data from the control center first.',
      );
    } else {
      body = _buildForm(vm, ref);
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(created == null ? 'Add staff' : 'Account created'),
      ),
      body: SafeArea(child: body),
    );
  }

  Widget _buildForm(StaffManagementViewModel vm, ReferenceDataViewModel ref) {
    final busy = vm.isBusy;
    return SingleChildScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: ResponsiveCenter(
        maxWidth: 560,
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Set a temporary password. The staff member can change it later with "Forgot password" on the sign in screen.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 24),
              if (_error != null) ...[
                ErrorBanner(message: _error!),
                const SizedBox(height: 16),
              ],
              AppTextField(
                label: 'Full name',
                controller: _name,
                textInputAction: TextInputAction.next,
                validator: Validators.fullName,
                enabled: !busy,
              ),
              const SizedBox(height: 16),
              AppTextField(
                label: 'Email',
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                validator: Validators.email,
                enabled: !busy,
              ),
              const SizedBox(height: 16),
              AppDropdownField<String>(
                label: 'Department',
                value: _departmentId,
                enabled: !busy,
                items: [
                  for (final d in ref.departments)
                    DropdownMenuItem(
                      value: d.id,
                      child: Text(d.name, overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: (id) => setState(() => _departmentId = id),
                validator: (v) => Validators.selection(v, 'department'),
              ),
              const SizedBox(height: 16),
              AppTextField(
                label: 'Temporary password',
                controller: _password,
                obscureText: true,
                textInputAction: TextInputAction.done,
                validator: Validators.password,
                enabled: !busy,
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: busy ? null : _generatePassword,
                  icon: const Icon(Icons.autorenew),
                  label: const Text('Generate password'),
                ),
              ),
              const SizedBox(height: 16),
              AppButton(
                label: 'Create account',
                isLoading: busy,
                onPressed: _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CreatedAccount {
  const _CreatedAccount({
    required this.name,
    required this.email,
    required this.password,
    required this.departmentName,
  });

  final String name;
  final String email;
  final String password;
  final String departmentName;
}

class _CredentialsView extends StatelessWidget {
  const _CredentialsView({required this.account});

  final _CreatedAccount account;

  Future<void> _copy(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(ClipboardData(
      text: 'CampusFix staff account\nEmail: ${account.email}\n'
          'Temporary password: ${account.password}',
    ));
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Credentials copied.')));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    Widget row(String label, String value) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: theme.textTheme.bodyMedium),
              const SizedBox(height: 2),
              SelectableText(value, style: theme.textTheme.bodyLarge),
            ],
          ),
        );

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: ResponsiveCenter(
        maxWidth: 560,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('${account.name} can now sign in.',
                style: theme.textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(
              'The password is shown only now and is not stored. Copy it and share it securely.',
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 24),
            Card(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    row('Email', account.email),
                    row('Temporary password', account.password),
                    row('Department', account.departmentName),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            AppButton(
              label: 'Copy credentials',
              icon: Icons.copy_outlined,
              onPressed: () => _copy(context),
            ),
            const SizedBox(height: 12),
            AppButton(
              label: 'Done',
              style: AppButtonStyle.outlined,
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    );
  }
}
