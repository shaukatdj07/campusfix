import 'package:campusfix/models/complaint.dart';
import 'package:campusfix/models/complaint_priority.dart';
import 'package:campusfix/models/complaint_status.dart';

/// Builds a complaint for tests. Only the fields a test cares about need to be
/// passed.
Complaint makeComplaint({
  String id = 'CF2026AAAAAA',
  String studentId = 'student1',
  String title = 'Broken light',
  String categoryId = 'electricity',
  String building = 'Main Block',
  String roomNumber = '12',
  ComplaintPriority priority = ComplaintPriority.medium,
  ComplaintStatus status = ComplaintStatus.pending,
  DateTime? createdAt,
  String? assignedDepartmentId,
  String? parentComplaintId,
  List<String> linkedComplaintIds = const [],
}) {
  return Complaint(
    id: id,
    studentId: studentId,
    title: title,
    categoryId: categoryId,
    building: building,
    roomNumber: roomNumber,
    imageUrls: const [],
    priority: priority,
    status: status,
    createdAt: createdAt ?? DateTime(2026, 11, 1, 9),
    assignedDepartmentId: assignedDepartmentId,
    parentComplaintId: parentComplaintId,
    linkedComplaintIds: linkedComplaintIds,
  );
}
