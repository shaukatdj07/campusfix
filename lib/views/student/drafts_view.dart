import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_routes.dart';
import '../../core/utils/responsive.dart';
import '../../core/widgets/app_dialog.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/error_state.dart';
import '../../core/widgets/fade_slide_in.dart';
import '../../core/widgets/skeleton.dart';
import '../../models/complaint_draft.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/drafts_viewmodel.dart';
import '../../viewmodels/reference_data_viewmodel.dart';
import 'complaint_form_view.dart';
import 'widgets/draft_card.dart';

class DraftsView extends StatelessWidget {
  const DraftsView({super.key});

  String _studentId(BuildContext context) =>
      context.read<AuthViewModel>().user!.userId;

  Future<void> _openDraft(BuildContext context, ComplaintDraft draft) async {
    final studentId = _studentId(context);
    final drafts = context.read<DraftsViewModel>();
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => ComplaintFormView(draft: draft)),
    );
    await drafts.load(studentId);
  }

  Future<void> _startNew(BuildContext context) async {
    final studentId = _studentId(context);
    final drafts = context.read<DraftsViewModel>();
    await Navigator.of(context).pushNamed(AppRoutes.submitComplaint);
    await drafts.load(studentId);
  }

  Future<void> _confirmDelete(BuildContext context, ComplaintDraft draft) async {
    final drafts = context.read<DraftsViewModel>();
    final messenger = ScaffoldMessenger.of(context);

    final confirmed = await showAppDialog<bool>(
      context: context,
      title: 'Delete this draft?',
      message: 'The draft and its photos will be removed from this device.',
      actions: const [
        AppDialogAction(label: 'Cancel', value: false),
        AppDialogAction(label: 'Delete', value: true, isPrimary: true),
      ],
    );
    if (confirmed != true) return;

    final ok = await drafts.delete(draft);
    if (!ok) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          content: Text(drafts.errorMessage ?? 'Could not delete the draft.'),
        ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final vm = context.watch<DraftsViewModel>();
    final ref = context.watch<ReferenceDataViewModel>();

    final Widget body;
    if (vm.status == DraftsStatus.idle || vm.status == DraftsStatus.loading) {
      body = const SingleChildScrollView(
        padding: EdgeInsets.only(top: 8),
        child: SkeletonList(count: 3),
      );
    } else if (vm.status == DraftsStatus.error) {
      body = ErrorState(
        message: vm.errorMessage ?? 'Something went wrong.',
        onRetry: () => vm.load(_studentId(context)),
      );
    } else if (vm.drafts.isEmpty) {
      body = EmptyState(
        icon: Icons.edit_note_outlined,
        title: 'No drafts',
        message:
            'Save a complaint as a draft and finish it later, even without internet.',
        actionLabel: 'Start a complaint',
        onAction: () => _startNew(context),
      );
    } else {
      body = ListView.separated(
        padding: const EdgeInsets.only(top: 8, bottom: 24),
        itemCount: vm.drafts.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final draft = vm.drafts[index];
          return ResponsiveCenter(
            maxWidth: 720,
            child: FadeSlideIn(
              delay: Duration(milliseconds: 40 * (index > 5 ? 5 : index)),
              child: DraftCard(
                draft: draft,
                categoryName: draft.categoryId == null
                    ? null
                    : ref.categoryById(draft.categoryId!)?.name,
                onTap: () => _openDraft(context, draft),
                onDelete: () => _confirmDelete(context, draft),
              ),
            ),
          );
        },
      );
    }

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ResponsiveCenter(
              maxWidth: 720,
              child: Padding(
                padding: const EdgeInsets.only(top: 16, bottom: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Drafts', style: theme.textTheme.headlineMedium),
                    const SizedBox(height: 2),
                    Text('Saved on this device until you send them.',
                        style: theme.textTheme.bodyMedium),
                  ],
                ),
              ),
            ),
            Expanded(child: body),
          ],
        ),
      ),
    );
  }
}
