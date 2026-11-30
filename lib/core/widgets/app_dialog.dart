import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

class AppDialogAction<T> {
  const AppDialogAction({
    required this.label,
    required this.value,
    this.isPrimary = false,
  });

  final String label;
  final T value;
  final bool isPrimary;
}

/// Flat dialog that follows the app style. Returns the chosen action value,
/// or null if dismissed.
Future<T?> showAppDialog<T>({
  required BuildContext context,
  required String title,
  required String message,
  required List<AppDialogAction<T>> actions,
  bool barrierDismissible = true,
}) {
  return showDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    builder: (dialogContext) {
      final theme = Theme.of(dialogContext);
      return AlertDialog(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        shadowColor: Colors.transparent,
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: AppTheme.borderRadius,
          side: BorderSide(color: AppColors.border),
        ),
        title: Text(title, style: theme.textTheme.titleLarge),
        content: Text(message, style: theme.textTheme.bodyMedium),
        actions: [
          for (final action in actions)
            action.isPrimary
                ? FilledButton(
                    style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 44)),
                    onPressed: () =>
                        Navigator.of(dialogContext).pop(action.value),
                    child: Text(action.label),
                  )
                : TextButton(
                    onPressed: () =>
                        Navigator.of(dialogContext).pop(action.value),
                    child: Text(action.label),
                  ),
        ],
      );
    },
  );
}
