import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/utils/validators.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/auth_scaffold.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/error_banner.dart';
import '../../viewmodels/auth_viewmodel.dart';

class ForgotPasswordView extends StatefulWidget {
  const ForgotPasswordView({super.key});

  @override
  State<ForgotPasswordView> createState() => _ForgotPasswordViewState();
}

class _ForgotPasswordViewState extends State<ForgotPasswordView> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  bool _sent = false;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final ok = await context.read<AuthViewModel>().sendPasswordReset(_email.text);
    if (ok && mounted) setState(() => _sent = true);
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AuthViewModel>();

    return AuthScaffold(
      showBack: true,
      title: 'Reset password',
      subtitle: 'Enter your email and we will send you a reset link.',
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        child: _sent
            ? Padding(
                key: const ValueKey('sent'),
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: EmptyState(
                  scrollable: false,
                  icon: Icons.mark_email_read_outlined,
                  title: 'Check your email',
                  message:
                      'If an account exists for ${_email.text.trim()}, a reset link has been sent.',
                  actionLabel: 'Back to sign in',
                  onAction: () => Navigator.of(context).pop(),
                ),
              )
            : Form(
                key: _formKey,
                child: Column(
                  key: const ValueKey('form'),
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
                      label: 'Email',
                      controller: _email,
                      prefixIcon: Icons.mail_outline,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) => _submit(),
                      validator: Validators.email,
                      enabled: !vm.isBusy,
                    ),
                    const SizedBox(height: 24),
                    AppButton(
                      label: 'Send reset link',
                      isLoading: vm.isBusy,
                      onPressed: _submit,
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}
