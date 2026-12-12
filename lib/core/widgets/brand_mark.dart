import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.large = false, this.showTagline = true});

  final bool large;
  final bool showTagline;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tile = large ? 112.0 : 72.0;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(tile * 0.24),
          child: Image.asset(
            'assets/icon/app_icon_foreground.png',
            width: tile,
            height: tile,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => Container(
              width: tile,
              height: tile,
              color: AppColors.onNavySubtle,
              child: Icon(Icons.account_balance,
                  size: tile * 0.5, color: AppColors.onNavy),
            ),
          ),
        ),
        SizedBox(height: large ? 20 : 12),
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: 'Campus',
                style: theme.textTheme.headlineLarge
                    ?.copyWith(color: AppColors.onNavy),
              ),
              TextSpan(
                text: 'Fix',
                style: theme.textTheme.headlineLarge
                    ?.copyWith(color: AppColors.accentLight),
              ),
            ],
          ),
          textAlign: TextAlign.center,
        ),
        if (showTagline) ...[
          const SizedBox(height: 4),
          Text(
            'Report  |  Track  |  Resolve',
            style: theme.textTheme.bodySmall?.copyWith(
              color: AppColors.onNavyMuted,
              letterSpacing: 1.2,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ],
    );
  }
}
