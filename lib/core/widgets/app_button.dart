import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

enum AppButtonStyle { filled, outlined, danger }

class AppButton extends StatefulWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.isLoading = false,
    this.style = AppButtonStyle.filled,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isLoading;
  final AppButtonStyle style;

  @override
  State<AppButton> createState() => _AppButtonState();
}

class _AppButtonState extends State<AppButton> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed != value) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final filled = widget.style == AppButtonStyle.filled;
    final VoidCallback? action = widget.isLoading ? null : widget.onPressed;

    final Widget content = widget.isLoading
        ? SizedBox(
            height: 22,
            width: 22,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: filled
                  ? Colors.white
                  : widget.style == AppButtonStyle.danger
                      ? AppColors.error
                      : AppColors.accent,
            ),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.icon != null) ...[
                Icon(widget.icon, size: 20),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: Text(widget.label, overflow: TextOverflow.ellipsis),
              ),
            ],
          );

    final Widget button;
    if (filled) {
      button = FilledButton(onPressed: action, child: content);
    } else if (widget.style == AppButtonStyle.danger) {
      button = OutlinedButton(
        onPressed: action,
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.error,
          side: const BorderSide(color: Color(0xFFF3C4C4), width: 1.2),
        ),
        child: content,
      );
    } else {
      button = OutlinedButton(onPressed: action, child: content);
    }

    return Listener(
      onPointerDown: (_) => _setPressed(true),
      onPointerUp: (_) => _setPressed(false),
      onPointerCancel: (_) => _setPressed(false),
      child: AnimatedScale(
        scale: _pressed && action != null ? 0.97 : 1,
        duration: const Duration(milliseconds: 90),
        curve: Curves.easeOut,
        child: button,
      ),
    );
  }
}
