import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_dialog.dart';
import '../../models/complaint.dart';
import '../../viewmodels/complaint_deletion_viewmodel.dart';


class DeleteComplaintCard extends StatelessWidget {
  const DeleteComplaintCard({super.key, required this.complaint});

  final Complaint complaint;

  Future<void> _delete(BuildContext context) async {
    final vm = context.read<ComplaintDeletionViewModel>();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    final confirmed = await showAppDialog<bool>(
      context: context,
      title: 'Delete this complaint?',
      message: vm.asAdmin
          ? '${complaint.id} will be removed with its timeline and photos. This cannot be undone.${complaint.linkedComplaintIds.isEmpty ? '' : ' Its ${complaint.linkedComplaintIds.length} combined ${complaint.linkedComplaintIds.length == 1 ? 'report' : 'reports'} will be separated and handled on their own.'}'
          : 'Your report ${complaint.id} will be removed with its timeline and photos. This cannot be undone.',
      actions: const [
        AppDialogAction(label: 'Cancel', value: false),
        AppDialogAction(label: 'Delete', value: true, isPrimary: true),
      ],
    );
    if (confirmed != true) return;

    final error = await vm.delete(complaint);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(error ?? 'Complaint deleted.')));
    if (error == null) navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final vm = context.watch<ComplaintDeletionViewModel>();

    if (!vm.canDelete(complaint)) return const SizedBox.shrink();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Delete complaint', style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              vm.asAdmin
                  ? 'Permanently removes this complaint, its timeline and its photos, whatever its status.'
                  : 'You can delete your report until an administrator starts reviewing it.',
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 12),
            AppButton(
              label: 'Delete complaint',
              icon: Icons.delete_outline,
              style: AppButtonStyle.danger,
              isLoading: vm.isBusy,
              onPressed: vm.isBusy ? null : () => _delete(context),
            ),
          ],
        ),
      ),
    );
  }
}
