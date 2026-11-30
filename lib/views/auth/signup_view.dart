import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_config.dart';
import '../../core/utils/responsive.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/error_banner.dart';
import '../../viewmodels/auth_viewmodel.dart';

class SignUpView extends StatefulWidget {
  const SignUpView({super.key});

  @override
  State<SignUpView> createState() => _SignUpViewState();
}

class _SignUpViewState extends State<SignUpView> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _registration = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _registration.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final ok = await context.read<AuthViewModel>().signUp(
          fullName: _name.text,
          email: _email.text,
          registrationNumber: _registration.text,
          password: _password.text,
        );
    if (ok && mounted) {
      // Account created and signed in: return to AuthGate, which shows the role area.
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AuthViewModel>();
    final theme = Theme.of(context);
    final domains =
        AppConfig.allowedEmailDomains.map((d) => '@$d').join(', ');

    return Scaffold(
      appBar: AppBar(title: const Text('Create account')),
      body: SafeArea(
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: ResponsiveCenter(
            maxWidth: 440,
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Register with your university email ($domains).',
                      style: theme.textTheme.bodyMedium),
                  const SizedBox(height: 24),
                  if (vm.errorMessage != null) ...[
                    ErrorBanner(message: vm.errorMessage!),
                    const SizedBox(height: 16),
                  ],
                  AppTextField(
                    label: 'Full name',
                    controller: _name,
                    textInputAction: TextInputAction.next,
                    validator: Validators.fullName,
                    enabled: !vm.isBusy,
                  ),
                  const SizedBox(height: 16),
                  AppTextField(
                    label: 'Registration number',
                    controller: _registration,
                    textInputAction: TextInputAction.next,
                    validator: Validators.registrationNumber,
                    enabled: !vm.isBusy,
                  ),
                  const SizedBox(height: 16),
                  AppTextField(
                    label: 'University email',
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    validator: Validators.universityEmail,
                    enabled: !vm.isBusy,
                  ),
                  const SizedBox(height: 16),
                  AppTextField(
                    label: 'Password',
                    controller: _password,
                    obscureText: true,
                    textInputAction: TextInputAction.next,
                    validator: Validators.password,
                    enabled: !vm.isBusy,
                  ),
                  const SizedBox(height: 16),
                  AppTextField(
                    label: 'Confirm password',
                    controller: _confirm,
                    obscureText: true,
                    textInputAction: TextInputAction.done,
                    onFieldSubmitted: (_) => _submit(),
                    validator: (v) =>
                        Validators.confirmPassword(v, _password.text),
                    enabled: !vm.isBusy,
                  ),
                  const SizedBox(height: 24),
                  AppButton(
                    label: 'Create account',
                    isLoading: vm.isBusy,
                    onPressed: _submit,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
