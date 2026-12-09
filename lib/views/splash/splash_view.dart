import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/brand_mark.dart';
import '../../core/widgets/fade_slide_in.dart';
import '../../core/widgets/light_status_bar.dart';
import '../../viewmodels/splash_viewmodel.dart';
import '../auth/auth_gate.dart';

class SplashView extends StatelessWidget {
  const SplashView({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SplashViewModel>();

    if (vm.status == InitStatus.ready) return const AuthGate();

    final theme = Theme.of(context);
    final failed = vm.status == InitStatus.failure;

    return LightStatusBar(
      child: Scaffold(
      backgroundColor: AppColors.navy,
      body: DecoratedBox(
        decoration: const BoxDecoration(gradient: AppColors.headerGradient),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 360),
                child: FadeSlideIn(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const BrandMark(large: true),
                      const SizedBox(height: 48),
                      if (!failed)
                        const ClipRRect(
                          borderRadius: BorderRadius.all(Radius.circular(4)),
                          child: LinearProgressIndicator(
                            minHeight: 4,
                            color: AppColors.accentLight,
                            backgroundColor: AppColors.onNavySubtle,
                          ),
                        )
                      else
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text('Could not start',
                                  style: theme.textTheme.titleLarge),
                              const SizedBox(height: 6),
                              Text(
                                vm.errorMessage ?? 'Unknown error.',
                                style: theme.textTheme.bodyMedium,
                              ),
                              const SizedBox(height: 16),
                              AppButton(
                                label: 'Try again',
                                icon: Icons.refresh,
                                onPressed: () => context
                                    .read<SplashViewModel>()
                                    .initialize(),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ));
  }
}
