import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/repositories/complaint_deletion_repository.dart';
import '../../data/repositories/feedback_repository.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/complaint_deletion_viewmodel.dart';
import '../../viewmodels/feedback_viewmodel.dart';
import '../shared/delete_complaint_card.dart';
import 'complaint_details_view.dart';
import 'widgets/feedback_panel.dart';

/// The student's complaint details, with rating, recheck and delete.
class StudentComplaintView extends StatelessWidget {
  const StudentComplaintView({super.key, required this.complaintId});

  final String complaintId;

  @override
  Widget build(BuildContext context) {
    final studentId = context.read<AuthViewModel>().user!.userId;
    final feedbackRepository = context.read<FeedbackRepository>();
    final deletionRepository = context.read<ComplaintDeletionRepository>();

    return MultiProvider(
      providers: [
        ChangeNotifierProvider<FeedbackViewModel>(
          create: (_) =>
              FeedbackViewModel(feedbackRepository, studentId, complaintId)
                ..start(),
        ),
        ChangeNotifierProvider<ComplaintDeletionViewModel>(
          create: (_) => ComplaintDeletionViewModel(
            deletionRepository,
            studentId,
            asAdmin: false,
          ),
        ),
      ],
      child: ComplaintDetailsView(
        complaintId: complaintId,
        actionsBuilder: (context, complaint) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FeedbackPanel(complaint: complaint),
            const SizedBox(height: 12),
            DeleteComplaintCard(complaint: complaint),
          ],
        ),
      ),
    );
  }
}
