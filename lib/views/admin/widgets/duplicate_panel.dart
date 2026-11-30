import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/utils/date_formatter.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_dialog.dart';
import '../../../models/complaint.dart';
import '../../../viewmodels/duplicate_viewmodel.dart';
import 'duplicate_compare.dart';

/// Potential duplicates, combined reports and the actions to link or separate
/// them. Shows nothing when the complaint has no relations.
class DuplicatePanel extends StatelessWidget {
  const DuplicatePanel({
    super.key,
    required this.complaint,
    required this.onOpenTicket,
  });

  final Complaint complaint;
  final ValueChanged<String> onOpenTicket;

  Future<void> _link(
    BuildContext context,
    DuplicateViewModel vm, {
    required Complaint child,
    required Complaint parent,
  }) async {
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showAppDialog<bool>(
      context: context,
      title: 'Combine tickets?',
      message:
          '${child.id} will follow ${parent.id}. Its status, priority and department will match the main ticket, and it leaves the staff queue. You can separate them later.',
      actions: const [
        AppDialogAction(label: 'Cancel', value: false),
        AppDialogAction(label: 'Combine', value: true, isPrimary: true),
      ],
    );
    if (confirmed != true) return;

    final error = await vm.link(child: child, parent: parent);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(error ?? 'Tickets combined.')));
  }

  Future<void> _unlink(
    BuildContext context,
    DuplicateViewModel vm,
    Complaint child,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showAppDialog<bool>(
      context: context,
      title: 'Separate this report?',
      message:
          '${child.id} will no longer follow its main ticket. It keeps its current status and will be handled on its own.',
      actions: const [
        AppDialogAction(label: 'Cancel', value: false),
        AppDialogAction(label: 'Separate', value: true, isPrimary: true),
      ],
    );
    if (confirmed != true) return;

    final error = await vm.unlink(child);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(error ?? 'Report separated.')));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final vm = context.watch<DuplicateViewModel>();

    if (vm.errorMessage != null) {
      return Text(vm.errorMessage!, style: theme.textTheme.bodyMedium);
    }
    if (!vm.loaded) {
      return const Center(child: CircularProgressIndicator());
    }

    final c = complaint;
    final busy = vm.isBusy;
    final cards = <Widget>[];

    if (c.parentComplaintId != null) {
      cards.add(_PanelCard(
        title: 'Duplicate report',
        children: [
          Text('This report is combined with ticket ${c.parentComplaintId}.',
              style: theme.textTheme.bodyMedium),
          const SizedBox(height: 12),
          AppButton(
            label: 'Open main ticket',
            onPressed: () => onOpenTicket(c.parentComplaintId!),
          ),
          const SizedBox(height: 12),
          AppButton(
            label: 'Separate from main ticket',
            style: AppButtonStyle.outlined,
            onPressed: busy ? null : () => _unlink(context, vm, c),
          ),
        ],
      ));
    }

    final children = vm.childrenOf(c);
    if (children.isNotEmpty) {
      cards.add(_PanelCard(
        title: 'Combined reports (${children.length})',
        children: [
          Text('These follow this ticket and stay out of the staff queue.',
              style: theme.textTheme.bodyMedium),
          for (final child in children) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(child.id, style: theme.textTheme.titleMedium),
                      Text(
                        '${child.title} | ${DateFormatter.shortDate(child.createdAt)}',
                        style: theme.textTheme.bodyMedium,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: busy ? null : () => _unlink(context, vm, child),
                  child: const Text('Separate'),
                ),
              ],
            ),
          ],
        ],
      ));
    }

    for (final other in vm.candidatesFor(c)) {
      final canMakeThisChild = c.linkedComplaintIds.isEmpty;
      final canMakeOtherChild = other.linkedComplaintIds.isEmpty;
      cards.add(_PanelCard(
        title: 'Potential duplicate',
        children: [
          Text(
            'Same category, building and room, within 48 hours of each other.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 12),
          DuplicateCompare(thisTicket: c, otherTicket: other),
          const SizedBox(height: 12),
          if (canMakeThisChild)
            AppButton(
              label: 'Combine this ticket into ${other.id}',
              onPressed: busy
                  ? null
                  : () => _link(context, vm, child: c, parent: other),
            ),
          if (canMakeThisChild && canMakeOtherChild) const SizedBox(height: 12),
          if (canMakeOtherChild)
            AppButton(
              label: 'Combine ${other.id} into this ticket',
              style: AppButtonStyle.outlined,
              onPressed: busy
                  ? null
                  : () => _link(context, vm, child: other, parent: c),
            ),
          if (!canMakeThisChild && !canMakeOtherChild)
            Text('Both tickets already have combined reports.',
                style: theme.textTheme.bodyMedium),
        ],
      ));
    }

    if (cards.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < cards.length; i++) ...[
          if (i > 0) const SizedBox(height: 12),
          cards[i],
        ],
      ],
    );
  }
}

class _PanelCard extends StatelessWidget {
  const _PanelCard({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            ...children,
          ],
        ),
      ),
    );
  }
}
