import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/repositories/admin_complaint_repository.dart';
import '../../data/repositories/complaint_deletion_repository.dart';
import '../../viewmodels/admin_review_viewmodel.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/complaint_deletion_viewmodel.dart';
import '../../viewmodels/duplicate_viewmodel.dart';
import '../shared/delete_complaint_card.dart';
import '../student/complaint_details_view.dart';
import 'widgets/admin_actions_panel.dart';
import 'widgets/duplicate_panel.dart';

/// The shared details screen with the admin's priority row, review actions,
/// duplicate tools and delete.
class AdminComplaintReviewView extends StatelessWidget {
  const AdminComplaintReviewView({super.key, required this.complaintId});

  final String complaintId;

  @override
  Widget build(BuildContext context) {
    final adminId = context.read<AuthViewModel>().user!.userId;
    final repository = context.read<AdminComplaintRepository>();
    final deletionRepository = context.read<ComplaintDeletionRepository>();

    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AdminReviewViewModel>(
          create: (_) => AdminReviewViewModel(repository, adminId),
        ),
        ChangeNotifierProvider<DuplicateViewModel>(
          create: (_) => DuplicateViewModel(repository, adminId)..start(),
        ),
        ChangeNotifierProvider<ComplaintDeletionViewModel>(
          create: (_) => ComplaintDeletionViewModel(
            deletionRepository,
            adminId,
            asAdmin: true,
          ),
        ),
      ],
      child: ComplaintDetailsView(
        complaintId: complaintId,
        showPriority: true,
        actionsBuilder: (context, complaint) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AdminActionsPanel(complaint: complaint),
            const SizedBox(height: 12),
            DuplicatePanel(
              complaint: complaint,
              onOpenTicket: (id) => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => AdminComplaintReviewView(complaintId: id),
                ),
              ),
            ),
            const SizedBox(height: 12),
            DeleteComplaintCard(complaint: complaint),
          ],
        ),
      ),
    );
  }
}
