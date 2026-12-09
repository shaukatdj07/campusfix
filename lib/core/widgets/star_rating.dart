import 'package:flutter/material.dart';

import '../theme/app_colors.dart';


class StarRating extends StatelessWidget {
  const StarRating({
    super.key,
    required this.rating,
    this.onChanged,
    this.size = 28,
  });

  final int rating;
  final ValueChanged<int>? onChanged;
  final double size;

  @override
  Widget build(BuildContext context) {
    final stars = List.generate(5, (i) {
      final value = i + 1;
      final icon = Icon(
        value <= rating ? Icons.star : Icons.star_border,
        size: size,
        color: AppColors.accent,
      );
      if (onChanged == null) return icon;
      return IconButton(
        tooltip: value == 1 ? '1 star' : '$value stars',
        icon: icon,
        onPressed: () => onChanged!(value),
      );
    });

    return Semantics(
      label: '$rating out of 5 stars',
      child: Row(mainAxisSize: MainAxisSize.min, children: stars),
    );
  }
}
