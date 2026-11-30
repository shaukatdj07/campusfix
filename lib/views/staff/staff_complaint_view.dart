import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/repositories/staff_work_repository.dart';
import '../../data/services/image_picker_service.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/staff_work_viewmodel.dart';
import '../student/complaint_details_view.dart';
import 'widgets/staff_actions_panel.dart';

/// The shared details screen with the priority row and the staff work actions.
class StaffComplaintView extends StatelessWidget {
  const StaffComplaintView({super.key, required this.complaintId});

  final String complaintId;

  @override
  Widget build(BuildContext context) {
    final staffId = context.read<AuthViewModel>().user!.userId;
    return ChangeNotifierProvider<StaffWorkViewModel>(
      create: (ctx) => StaffWorkViewModel(
        ctx.read<StaffWorkRepository>(),
        ctx.read<ImagePickerService>(),
        staffId,
      ),
      child: ComplaintDetailsView(
        complaintId: complaintId,
        showPriority: true,
        actionsBuilder: (context, complaint) =>
            StaffActionsPanel(complaint: complaint),
      ),
    );
  }
}
