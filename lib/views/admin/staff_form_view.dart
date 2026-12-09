import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/password_generator.dart';
import '../../core/utils/responsive.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_dropdown_field.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/error_banner.dart';
import '../../core/widgets/fade_slide_in.dart';
import '../../core/widgets/form_section.dart';
import '../../viewmodels/reference_data_viewmodel.dart';
import '../../viewmodels/staff_management_viewmodel.dart';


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
    final theme = Theme.of(context);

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
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 20),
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
              FadeSlideIn(
                child: FormSection(
                  icon: Icons.person,
                  title: 'Staff member',
                  children: [
                    AppTextField(
                      label: 'Full name',
                      controller: _name,
                      prefixIcon: Icons.person,
                      textInputAction: TextInputAction.next,
                      validator: Validators.fullName,
                      enabled: !busy,
                    ),
                    const SizedBox(height: 16),
                    AppTextField(
                      label: 'Email',
                      controller: _email,
                      prefixIcon: Icons.mail_outline,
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
                  ],
                ),
              ),
              const SizedBox(height: 16),
              FadeSlideIn(
                delay: const Duration(milliseconds: 60),
                child: FormSection(
                  icon: Icons.lock_outline,
                  title: 'Temporary password',
                  children: [
                    AppTextField(
                      label: 'Password',
                      controller: _password,
                      prefixIcon: Icons.lock_outline,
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
                  ],
                ),
              ),
              const SizedBox(height: 24),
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

    Widget row(IconData icon, String label, String value) => Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppColors.secondary,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 19, color: AppColors.accent),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: theme.textTheme.bodySmall),
                    SelectableText(value, style: theme.textTheme.bodyLarge),
                  ],
                ),
              ),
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
            Center(
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.6, end: 1),
                duration: const Duration(milliseconds: 600),
                curve: Curves.elasticOut,
                builder: (context, scale, child) =>
                    Transform.scale(scale: scale, child: child),
                child: Container(
                  width: 84,
                  height: 84,
                  decoration: const BoxDecoration(
                    color: Color(0xFFDFF5EB),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.check_rounded,
                      size: 46, color: AppColors.success),
                ),
              ),
            ),
            const SizedBox(height: 20),
            FadeSlideIn(
              delay: const Duration(milliseconds: 150),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('${account.name} can now sign in.',
                      style: theme.textTheme.titleLarge,
                      textAlign: TextAlign.center),
                  const SizedBox(height: 8),
                  Text(
                    'The password is shown only now and is not stored. Copy it and share it securely.',
                    style: theme.textTheme.bodyMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 2),
                      child: Column(
                        children: [
                          row(Icons.mail_outline, 'Email', account.email),
                          row(Icons.lock_outline, 'Temporary password',
                              account.password),
                          row(Icons.apartment_outlined, 'Department',
                              account.departmentName),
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
          ],
        ),
      ),
    );
  }
}
