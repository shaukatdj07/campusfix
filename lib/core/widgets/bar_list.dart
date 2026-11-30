import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class BarItem {
  const BarItem(this.label, this.value);

  final String label;
  final int value;
}

/// Horizontal bars with a label and a value on each row.
class BarList extends StatelessWidget {
  const BarList({super.key, required this.items});

  final List<BarItem> items;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final maxValue = items.fold<int>(0, (m, i) => math.max(m, i.value));

    return Column(
      children: [
        for (var i = 0; i < items.length; i++)
          Padding(
            padding: EdgeInsets.only(bottom: i == items.length - 1 ? 0 : 12),
            child: Semantics(
              label: '${items[i].label}: ${items[i].value}',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(items[i].label,
                            style: theme.textTheme.bodyLarge,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis),
                      ),
                      const SizedBox(width: 12),
                      Text('${items[i].value}',
                          style: theme.textTheme.titleMedium),
                    ],
                  ),
                  const SizedBox(height: 6),
                  LinearProgressIndicator(
                    value: maxValue == 0 ? 0 : items[i].value / maxValue,
                    minHeight: 8,
                    borderRadius: BorderRadius.circular(2),
                    backgroundColor: AppColors.secondary,
                    color: AppColors.accent,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
