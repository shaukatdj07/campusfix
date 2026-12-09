import 'package:flutter/material.dart';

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
        title: Text(title, style: theme.textTheme.titleLarge),
        content: Text(message, style: theme.textTheme.bodyMedium),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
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
