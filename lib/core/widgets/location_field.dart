import 'package:flutter/material.dart';

import '../../models/picked_location.dart';
import '../theme/app_colors.dart';

/// Shows the chosen map location, or a tile to pick one.
class LocationField extends StatelessWidget {
  const LocationField({
    super.key,
    required this.location,
    required this.onPick,
    required this.onRemove,
    this.enabled = true,
  });

  final PickedLocation? location;
  final VoidCallback onPick;
  final VoidCallback onRemove;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final picked = location;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Map location (optional)', style: theme.textTheme.titleMedium),
        const SizedBox(height: 4),
        Text('Drop a pin on the exact spot of the issue.',
            style: theme.textTheme.bodySmall),
        const SizedBox(height: 12),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          child: picked == null
              ? Material(
                  key: const ValueKey('empty'),
                  color: AppColors.secondary,
                  borderRadius: BorderRadius.circular(16),
                  child: InkWell(
                    onTap: enabled ? onPick : null,
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        border:
                            Border.all(color: AppColors.accentLight, width: 1.4),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.add_location_alt_outlined,
                              color: AppColors.accent),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Pin location on map',
                              style: theme.textTheme.titleSmall
                                  ?.copyWith(color: AppColors.accent),
                            ),
                          ),
                          const Icon(Icons.chevron_right,
                              color: AppColors.accent),
                        ],
                      ),
                    ),
                  ),
                )
              : Container(
                  key: const ValueKey('picked'),
                  padding: const EdgeInsets.fromLTRB(14, 14, 6, 6),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: const BoxDecoration(
                              color: AppColors.secondary,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.place,
                                color: AppColors.accent),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (picked.address != null)
                                  Text(picked.address!,
                                      style: theme.textTheme.bodyLarge,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis),
                                Text(
                                  '${picked.latitude.toStringAsFixed(5)}, '
                                  '${picked.longitude.toStringAsFixed(5)}',
                                  style: theme.textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton(
                            onPressed: enabled ? onPick : null,
                            child: const Text('Change'),
                          ),
                          TextButton(
                            onPressed: enabled ? onRemove : null,
                            style: TextButton.styleFrom(
                                foregroundColor: AppColors.error),
                            child: const Text('Remove'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
        ),
      ],
    );
  }
}
