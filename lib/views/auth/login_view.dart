import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_routes.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/auth_scaffold.dart';
import '../../core/widgets/error_banner.dart';
import '../../core/widgets/role_selector.dart';
import '../../models/user_model.dart';
import '../../viewmodels/auth_viewmodel.dart';

class LoginView extends StatefulWidget {
  const LoginView({super.key});

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  UserRole _role = UserRole.student;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _selectRole(UserRole role) {
    if (role == _role) return;
    context.read<AuthViewModel>().clearError();
    _email.clear();
    _password.clear();
    _formKey.currentState?.reset();
    setState(() => _role = role);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    await context
        .read<AuthViewModel>()
        .signIn(
          email: _email.text,
          password: _password.text,
          expectedRole: _role,
        );
  }

  void _open(String route) {
    final vm = context.read<AuthViewModel>()..clearError();
    Navigator.of(context).pushNamed(route).then((_) {
      if (mounted) vm.clearError();
    });
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AuthViewModel>();
    final theme = Theme.of(context);

    return AuthScaffold(
      title: 'Welcome back',
      subtitle: 'Sign in to report and track campus issues.',
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            RoleSelector(
              selected: _role,
              onChanged: _selectRole,
              enabled: !vm.isBusy,
            ),
            const SizedBox(height: 20),
            AnimatedSize(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOut,
              alignment: Alignment.topCenter,
              child: vm.errorMessage == null
                  ? const SizedBox(width: double.infinity)
                  : Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: ErrorBanner(message: vm.errorMessage!),
                    ),
            ),
            AppTextField(
              label: 'Email',
              controller: _email,
              prefixIcon: Icons.mail_outline,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              validator: Validators.email,
              enabled: !vm.isBusy,
            ),
            const SizedBox(height: 16),
            AppTextField(
              label: 'Password',
              controller: _password,
              prefixIcon: Icons.lock_outline,
              obscureText: true,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _submit(),
              validator: (v) => Validators.requiredField(v, 'Password'),
              enabled: !vm.isBusy,
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed:
                    vm.isBusy ? null : () => _open(AppRoutes.forgotPassword),
                child: const Text('Forgot password?'),
              ),
            ),
            const SizedBox(height: 8),
            AppButton(
              label: 'Sign in',
              isLoading: vm.isBusy,
              onPressed: _submit,
            ),
            const SizedBox(height: 20),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: _role == UserRole.student
                  ? Wrap(
                      key: const ValueKey('register'),
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text('New to CampusFix?',
                            style: theme.textTheme.bodyMedium),
                        TextButton(
                          onPressed:
                              vm.isBusy ? null : () => _open(AppRoutes.signUp),
                          child: const Text('Create account'),
                        ),
                      ],
                    )
                  : Text(
                      'Your account is created by an administrator.',
                      key: const ValueKey('note'),
                      style: theme.textTheme.bodySmall,
                      textAlign: TextAlign.center,
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
