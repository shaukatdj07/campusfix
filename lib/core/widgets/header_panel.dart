import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Navy gradient header with rounded bottom corners. It reaches under the
/// status bar, so the content is padded by the status bar height.
class HeaderPanel extends StatelessWidget {
  const HeaderPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(20, 16, 20, 28),
  });

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;

    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: AppColors.headerGradient,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      padding: padding.copyWith(top: padding.top + top),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: child,
        ),
      ),
    );
  }
}
