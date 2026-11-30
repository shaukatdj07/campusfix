import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/widgets/error_state.dart';
import '../../core/widgets/loading_indicator.dart';
import '../../viewmodels/splash_viewmodel.dart';
import '../auth/auth_gate.dart';

class SplashView extends StatelessWidget {
  const SplashView({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SplashViewModel>();

    if (vm.status == InitStatus.ready) return const AuthGate();

    return Scaffold(
      body: SafeArea(
        child: vm.status == InitStatus.failure
            ? ErrorState(
                message: vm.errorMessage ?? 'Unknown error.',
                onRetry: () => context.read<SplashViewModel>().initialize(),
              )
            : const LoadingIndicator(message: 'Starting CampusFix'),
      ),
    );
  }
}
