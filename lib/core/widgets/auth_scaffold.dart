import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../utils/responsive.dart';
import 'brand_mark.dart';
import 'fade_slide_in.dart';
import 'light_status_bar.dart';


class AuthScaffold extends StatelessWidget {
  const AuthScaffold({
    super.key,
    required this.title,
    required this.subtitle,
    required this.child,
    this.showBack = false,
  });

  final String title;
  final String subtitle;
  final Widget child;
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;

    return LightStatusBar(
      child: Scaffold(
      backgroundColor: AppColors.navy,
      body: DecoratedBox(
        decoration: const BoxDecoration(gradient: AppColors.headerGradient),
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              SizedBox(
                height: 48,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: showBack
                      ? IconButton(
                          tooltip: 'Back',
                          icon: const Icon(Icons.arrow_back,
                              color: AppColors.onNavy),
                          onPressed: () => Navigator.of(context).maybePop(),
                        )
                      : null,
                ),
              ),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: keyboardOpen
                    ? const SizedBox(key: ValueKey('compact'), height: 4)
                    : const Padding(
                        key: ValueKey('full'),
                        padding: EdgeInsets.only(bottom: 24),
                        child: BrandMark(),
                      ),
              ),
              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: const BoxDecoration(
                    color: AppColors.surface,
                    borderRadius:
                        BorderRadius.vertical(top: Radius.circular(28)),
                  ),
                  child: ClipRRect(
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(28)),
                    child: SingleChildScrollView(
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: const EdgeInsets.only(top: 28, bottom: 24),
                      child: ResponsiveCenter(
                        maxWidth: 440,
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: FadeSlideIn(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(title, style: theme.textTheme.headlineMedium),
                              const SizedBox(height: 4),
                              Text(subtitle, style: theme.textTheme.bodyMedium),
                              const SizedBox(height: 24),
                              child,
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ));
  }
}
