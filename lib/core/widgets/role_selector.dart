import 'package:flutter/material.dart';

import '../../models/user_model.dart';
import '../theme/app_colors.dart';

/// Segmented control to pick who is signing in. The chosen role is checked
/// against the account after sign in.
class RoleSelector extends StatelessWidget {
  const RoleSelector({
    super.key,
    required this.selected,
    required this.onChanged,
    this.enabled = true,
  });

  final UserRole selected;
  final ValueChanged<UserRole> onChanged;
  final bool enabled;

  static const List<UserRole> _roles = [
    UserRole.student,
    UserRole.admin,
    UserRole.staff,
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.secondary,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          for (final role in _roles)
            Expanded(
              child: Semantics(
                button: true,
                selected: role == selected,
                label: 'Sign in as ${role.shortLabel}',
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: enabled ? () => onChanged(role) : null,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOut,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: role == selected
                          ? AppColors.accent
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: role == selected
                          ? const [
                              BoxShadow(
                                color: Color(0x401B4DDB),
                                blurRadius: 10,
                                offset: Offset(0, 4),
                              ),
                            ]
                          : null,
                    ),
                    child: Center(
                      child: AnimatedDefaultTextStyle(
                        duration: const Duration(milliseconds: 220),
                        style: theme.textTheme.titleSmall!.copyWith(
                          color: role == selected
                              ? Colors.white
                              : AppColors.textSecondary,
                        ),
                        child: Text(role.shortLabel),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
