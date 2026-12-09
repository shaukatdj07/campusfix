import 'package:flutter/material.dart';
import '../../models/user_model.dart';
import '../shared/profile_view.dart';
import 'admin_home_view.dart';
import 'admin_manage_view.dart';
import 'analytics_view.dart';

class AdminDashboardView extends StatefulWidget {
  const AdminDashboardView({super.key, required this.user});

  final UserModel user;

  @override
  State<AdminDashboardView> createState() => _AdminDashboardViewState();
}

class _AdminDashboardViewState extends State<AdminDashboardView> {
  int _index = 0;
  final Set<int> _visited = {0};

  void _select(int index) {
    if (index == _index) return;
    setState(() {
      _index = index;
      _visited.add(index);
    });
  }

  Widget _tab(int index, Widget Function() build) =>
      _visited.contains(index) ? build() : const SizedBox.shrink();

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _index == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _select(0);
      },
      child: Scaffold(
        body: IndexedStack(
          index: _index,
          children: [
            AdminHomeView(user: widget.user),
            _tab(1, () => const AnalyticsView()),
            _tab(2, () => const AdminManageView()),
            _tab(3, () => const ProfileView()),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: _select,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.dashboard_rounded),
              label: 'Dashboard',
            ),
            NavigationDestination(
              icon: Icon(Icons.analytics),
              label: 'Analytics',
            ),
            NavigationDestination(
              icon: Icon(Icons.tune_rounded),
              label: 'Manage',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_rounded),
              label: 'Account',
            ),
          ],
        ),
      ),
    );
  }
}
