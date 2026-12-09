import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/user_model.dart';
import '../../viewmodels/drafts_viewmodel.dart';
import '../../viewmodels/reference_data_viewmodel.dart';
import '../shared/profile_view.dart';
import 'drafts_view.dart';
import 'my_complaints_view.dart';
import 'student_home_view.dart';

/// The student area: four tabs with a bottom navigation bar.
class StudentDashboardView extends StatefulWidget {
  const StudentDashboardView({super.key, required this.user});

  final UserModel user;

  @override
  State<StudentDashboardView> createState() => _StudentDashboardViewState();
}

class _StudentDashboardViewState extends State<StudentDashboardView> {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<DraftsViewModel>().load(widget.user.userId);
      final ref = context.read<ReferenceDataViewModel>();
      if (ref.status == ReferenceDataStatus.idle) ref.load();
    });
  }

  void _select(int index) {
    if (index != _index) setState(() => _index = index);
  }

  @override
  Widget build(BuildContext context) {
    final draftCount = context.watch<DraftsViewModel>().count;

    return PopScope(
      // Back from another tab returns to Home first.
      canPop: _index == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _select(0);
      },
      child: Scaffold(
        body: IndexedStack(
          index: _index,
          children: [
            StudentHomeView(user: widget.user, onOpenTab: _select),
            const MyComplaintsView(),
            const DraftsView(),
            const ProfileView(),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: _select,
          destinations: [
            const NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home_rounded),
              label: 'Home',
            ),
            const NavigationDestination(
              icon: Icon(Icons.assignment_outlined),
              selectedIcon: Icon(Icons.assignment_rounded),
              label: 'Complaints',
            ),
            NavigationDestination(
              icon: Badge(
                isLabelVisible: draftCount > 0,
                label: Text('$draftCount'),
                child: const Icon(Icons.edit_note_outlined),
              ),
              selectedIcon: Badge(
                isLabelVisible: draftCount > 0,
                label: Text('$draftCount'),
                child: const Icon(Icons.edit_note_rounded),
              ),
              label: 'Drafts',
            ),
            const NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person_rounded),
              label: 'Account',
            ),
          ],
        ),
      ),
    );
  }
}
