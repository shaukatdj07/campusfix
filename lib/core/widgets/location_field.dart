import 'package:flutter/material.dart';

import '../../models/picked_location.dart';
import 'app_button.dart';

/// Shows the chosen map location, or a button to pick one.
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
            style: theme.textTheme.bodyMedium),
        const SizedBox(height: 12),
        if (picked == null)
          AppButton(
            label: 'Pin location on map',
            icon: Icons.add_location_alt_outlined,
            style: AppButtonStyle.outlined,
            onPressed: enabled ? onPick : null,
          )
        else
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (picked.address != null) ...[
                    Text(picked.address!,
                        style: theme.textTheme.bodyLarge,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 4),
                  ],
                  Text(
                    '${picked.latitude.toStringAsFixed(5)}, '
                    '${picked.longitude.toStringAsFixed(5)}',
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: enabled ? onPick : null,
                        child: const Text('Change'),
                      ),
                      TextButton(
                        onPressed: enabled ? onRemove : null,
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
