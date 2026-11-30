import 'package:flutter/material.dart';

import '../../core/utils/responsive.dart';
import 'categories_management_view.dart';
import 'staff_management_view.dart';

/// Entry point for admin management tools.
class AdminManageView extends StatelessWidget {
  const AdminManageView({super.key});

  void _open(BuildContext context, Widget page) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Manage')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: ResponsiveCenter(
            maxWidth: 720,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _ManageTile(
                  icon: Icons.category_outlined,
                  title: 'Categories',
                  subtitle: 'Add or edit complaint categories and their default departments.',
                  onTap: () => _open(context, const CategoriesManagementView()),
                ),
                const SizedBox(height: 12),
                _ManageTile(
                  icon: Icons.engineering_outlined,
                  title: 'Staff accounts',
                  subtitle: 'Create department staff accounts and change their department.',
                  onTap: () => _open(context, const StaffManagementView()),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ManageTile extends StatelessWidget {
  const _ManageTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(icon, size: 32, color: theme.colorScheme.primary),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: theme.textTheme.titleMedium),
                    const SizedBox(height: 4),
                    Text(subtitle, style: theme.textTheme.bodyMedium),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }
}
