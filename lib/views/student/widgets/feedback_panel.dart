import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_config.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/reason_sheet.dart';
import '../../../core/widgets/star_rating.dart';
import '../../../models/complaint.dart';
import '../../../models/complaint_feedback.dart';
import '../../../models/complaint_status.dart';
import '../../../models/complaint_workflow.dart';
import '../../../viewmodels/feedback_viewmodel.dart';

/// Rating and recheck for the student, or the rating they already gave.
/// Shows nothing while the complaint is not resolved and has no feedback.
class FeedbackPanel extends StatefulWidget {
  const FeedbackPanel({super.key, required this.complaint});

  final Complaint complaint;

  @override
  State<FeedbackPanel> createState() => _FeedbackPanelState();
}

class _FeedbackPanelState extends State<FeedbackPanel> {
  final _formKey = GlobalKey<FormState>();
  final _message = TextEditingController();
  int _rating = 0;

  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _submitFeedback(FeedbackViewModel vm) async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final result = await vm.submitFeedback(
      widget.complaint,
      rating: _rating,
      message: _message.text,
    );
    if (!mounted) return;
    _showMessage(result.error ??
        (result.queued
            ? 'Saved on this device. It will be sent when you are online.'
            : 'Thank you for your feedback.'));
  }

  Future<void> _requestRecheck(FeedbackViewModel vm) async {
    final reason = await showReasonSheet(
      context,
      title: 'Request a recheck',
      message:
          'An administrator will review the complaint again. Tell us what is still wrong.',
      fieldLabel: 'What is still wrong?',
      confirmLabel: 'Request recheck',
    );
    if (reason == null || !mounted) return;
    final error = await vm.requestRecheck(widget.complaint, reason);
    if (!mounted) return;
    _showMessage(error ?? 'Recheck requested. An administrator will review it.');
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<FeedbackViewModel>();
    final c = widget.complaint;
    final isResolved = c.status == ComplaintStatus.resolved;

    if (vm.feedback != null) return _FeedbackSummary(feedback: vm.feedback!);
    if (!isResolved) return const SizedBox.shrink();

    if (vm.loadError != null) {
      return Text(vm.loadError!, style: Theme.of(context).textTheme.bodyMedium);
    }
    if (!vm.loaded) {
      return const Center(child: CircularProgressIndicator());
    }

    final theme = Theme.of(context);
    final busy = vm.isBusy;
    final canRecheck = ComplaintWorkflow.canRequestRecheck(
      c.status,
      recheckCount: c.recheckCount,
      hasFeedback: vm.hasFeedback,
      isLinked: c.isLinked,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Rate the work', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text('How well was the issue fixed?',
                      style: theme.textTheme.bodyMedium),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: StarRating(
                      rating: _rating,
                      size: 32,
                      onChanged:
                          busy ? null : (v) => setState(() => _rating = v),
                    ),
                  ),
                  const SizedBox(height: 12),
                  AppTextField(
                    label: 'Comments (optional)',
                    controller: _message,
                    maxLines: 3,
                    enabled: !busy,
                    validator: (v) =>
                        (v?.trim().length ?? 0) > AppConfig.maxFeedbackLength
                            ? 'Keep it under ${AppConfig.maxFeedbackLength} characters'
                            : null,
                  ),
                  const SizedBox(height: 12),
                  AppButton(
                    label: 'Submit feedback',
                    isLoading: busy,
                    onPressed:
                        busy || _rating == 0 ? null : () => _submitFeedback(vm),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Issue still not fixed?',
                    style: theme.textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(
                  canRecheck
                      ? 'Request a recheck and an administrator will review it again. You can do this once, and only before rating.'
                      : c.isLinked
                          ? 'This report is combined with others, so a recheck is handled by an administrator.'
                          : 'A recheck was already requested for this complaint.',
                  style: theme.textTheme.bodyMedium,
                ),
                if (canRecheck) ...[
                  const SizedBox(height: 12),
                  AppButton(
                    label: 'Request recheck',
                    style: AppButtonStyle.outlined,
                    onPressed: busy ? null : () => _requestRecheck(vm),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _FeedbackSummary extends StatelessWidget {
  const _FeedbackSummary({required this.feedback});

  final ComplaintFeedback feedback;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Your feedback', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            StarRating(rating: feedback.rating, size: 24),
            if (feedback.message.trim().isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(feedback.message, style: theme.textTheme.bodyLarge),
            ],
            const SizedBox(height: 8),
            Text(DateFormatter.dateTime(feedback.createdAt),
                style: theme.textTheme.bodyMedium),
          ],
        ),
      ),
    );
  }
}
