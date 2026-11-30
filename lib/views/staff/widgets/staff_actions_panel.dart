import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_config.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_dialog.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/image_upload_field.dart';
import '../../../models/complaint.dart';
import '../../../models/complaint_status.dart';
import '../../../viewmodels/staff_work_viewmodel.dart';

/// Work actions for one complaint. Shows only what the current status allows.
class StaffActionsPanel extends StatefulWidget {
  const StaffActionsPanel({super.key, required this.complaint});

  final Complaint complaint;

  @override
  State<StaffActionsPanel> createState() => _StaffActionsPanelState();
}

class _StaffActionsPanelState extends State<StaffActionsPanel> {
  final _noteKey = GlobalKey<FormState>();
  final _note = TextEditingController();
  final _completion = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    _completion.dispose();
    super.dispose();
  }

  Future<void> _run(
    Future<String?> Function() action,
    String successMessage, {
    VoidCallback? onSuccess,
  }) async {
    final messenger = ScaffoldMessenger.of(context);
    final error = await action();
    if (error == null) onSuccess?.call();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(error ?? successMessage)));
  }

  Future<void> _addNote(StaffWorkViewModel vm) async {
    if (!_noteKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    await _run(
      () => vm.addNote(widget.complaint, _note.text),
      'Progress note added.',
      onSuccess: _note.clear,
    );
  }

  Future<void> _resolve(StaffWorkViewModel vm) async {
    FocusScope.of(context).unfocus();
    final confirmed = await showAppDialog<bool>(
      context: context,
      title: 'Mark as resolved?',
      message:
          'This closes your work on the complaint and the student can then rate it.',
      actions: const [
        AppDialogAction(label: 'Cancel', value: false),
        AppDialogAction(label: 'Mark as resolved', value: true, isPrimary: true),
      ],
    );
    if (confirmed != true || !mounted) return;

    await _run(
      () => vm.resolve(widget.complaint, _completion.text),
      'Complaint marked as resolved.',
      onSuccess: _completion.clear,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final vm = context.watch<StaffWorkViewModel>();
    final c = widget.complaint;
    final busy = vm.isBusy;

    final children = <Widget>[
      Text('Work actions', style: theme.textTheme.titleMedium),
      const SizedBox(height: 16),
    ];

    switch (c.status) {
      case ComplaintStatus.assigned:
        children.addAll([
          Text('Accept this assignment to start work on it.',
              style: theme.textTheme.bodyMedium),
          const SizedBox(height: 12),
          AppButton(
            label: 'Accept work',
            isLoading: busy,
            onPressed: busy
                ? null
                : () => _run(() => vm.accept(c), 'Work accepted.'),
          ),
        ]);
      case ComplaintStatus.inProgress:
        children.addAll([
          Text('Progress note', style: theme.textTheme.titleMedium),
          const SizedBox(height: 4),
          Text('The student sees notes in the complaint timeline.',
              style: theme.textTheme.bodyMedium),
          const SizedBox(height: 12),
          Form(
            key: _noteKey,
            child: AppTextField(
              label: 'Note',
              controller: _note,
              maxLines: 3,
              enabled: !busy,
              validator: (v) {
                final t = v?.trim() ?? '';
                if (t.length < 3) return 'Enter at least 3 characters';
                if (t.length > 400) return 'Keep it under 400 characters';
                return null;
              },
            ),
          ),
          const SizedBox(height: 12),
          AppButton(
            label: 'Add note',
            style: AppButtonStyle.outlined,
            onPressed: busy ? null : () => _addNote(vm),
          ),
          const SizedBox(height: 24),
          Text('Complete the work', style: theme.textTheme.titleMedium),
          const SizedBox(height: 12),
          ImageUploadField(
            title: 'Completion photos (optional)',
            imagePaths: vm.photos,
            maxImages: AppConfig.maxResolutionImages,
            enabled: !busy,
            errorText: vm.photoError,
            onPick: vm.addPhotos,
            onRemove: vm.removePhoto,
          ),
          const SizedBox(height: 16),
          AppTextField(
            label: 'Completion note (optional)',
            controller: _completion,
            maxLines: 2,
            enabled: !busy,
          ),
          const SizedBox(height: 12),
          AppButton(
            label: 'Mark as resolved',
            isLoading: busy,
            onPressed: busy ? null : () => _resolve(vm),
          ),
        ]);
      case ComplaintStatus.resolved:
        children.add(Text(
            'You resolved this complaint. No further work actions are available.',
            style: theme.textTheme.bodyMedium));
      default:
        children.add(Text('No work actions are available for this complaint.',
            style: theme.textTheme.bodyMedium));
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    );
  }
}
