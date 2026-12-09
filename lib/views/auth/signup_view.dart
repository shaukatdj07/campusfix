import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_config.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/auth_scaffold.dart';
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
    final domains =
        AppConfig.allowedEmailDomains.map((d) => '@$d').join(', ');

    return AuthScaffold(
      showBack: true,
      title: 'Create your account',
      subtitle: 'Register with your university email ($domains).',
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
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
              label: 'Full name',
              controller: _name,
              prefixIcon: Icons.person_outline,
              textInputAction: TextInputAction.next,
              validator: Validators.fullName,
              enabled: !vm.isBusy,
            ),
            const SizedBox(height: 16),
            AppTextField(
              label: 'Registration number',
              controller: _registration,
              prefixIcon: Icons.badge_outlined,
              textInputAction: TextInputAction.next,
              validator: Validators.registrationNumber,
              enabled: !vm.isBusy,
            ),
            const SizedBox(height: 16),
            AppTextField(
              label: 'University email',
              controller: _email,
              prefixIcon: Icons.mail_outline,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              validator: Validators.universityEmail,
              enabled: !vm.isBusy,
            ),
            const SizedBox(height: 16),
            AppTextField(
              label: 'Password',
              controller: _password,
              prefixIcon: Icons.lock_outline,
              obscureText: true,
              textInputAction: TextInputAction.next,
              validator: Validators.password,
              enabled: !vm.isBusy,
            ),
            const SizedBox(height: 16),
            AppTextField(
              label: 'Confirm password',
              controller: _confirm,
              prefixIcon: Icons.lock_outline,
              obscureText: true,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _submit(),
              validator: (v) => Validators.confirmPassword(v, _password.text),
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
    );
  }
}
