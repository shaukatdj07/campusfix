import 'package:cloud_firestore/cloud_firestore.dart';

import 'complaint_priority.dart';
import 'complaint_status.dart';

class Complaint {
  const Complaint({
    required this.id,
    required this.studentId,
    required this.title,
    required this.categoryId,
    required this.building,
    required this.roomNumber,
    required this.imageUrls,
    required this.priority,
    required this.status,
    required this.createdAt,
    this.description = '',
    this.resolutionImageUrls = const [],
    this.recheckCount = 0,
    this.parentComplaintId,
    this.linkedComplaintIds = const [],
    this.latitude,
    this.longitude,
    this.assignedDepartmentId,
    this.hasPendingWrites = false,
  });

  /// Firestore document id (the ticket id, for example CF2026X).
  final String id;
  final String studentId;
  final String title;
  final String description;

  /// Photos of the finished work, uploaded by department staff.
  final List<String> resolutionImageUrls;

  /// How many times the student asked for a recheck after resolution.
  final int recheckCount;

  /// Set on a duplicate report that was combined into a main ticket.
  final String? parentComplaintId;

  /// Set on a main ticket: the duplicate reports combined into it.
  final List<String> linkedComplaintIds;

  bool get isLinked => parentComplaintId != null || linkedComplaintIds.isNotEmpty;
  final String categoryId;
  final String building;
  final String roomNumber;
  final double? latitude;
  final double? longitude;
  final List<String> imageUrls;
  final String? assignedDepartmentId;
  final ComplaintPriority priority;
  final ComplaintStatus status;
  final DateTime createdAt;

  /// True while Firestore still has to send this complaint's latest change to
  /// the server (for example it was saved offline).
  final bool hasPendingWrites;

  factory Complaint.fromMap(
    String id,
    Map<String, dynamic> map, {
    bool hasPendingWrites = false,
  }) {
    final created = map['createdAt'];
    return Complaint(
      id: id,
      hasPendingWrites: hasPendingWrites,
      studentId: (map['studentId'] as String?) ?? '',
      title: (map['title'] as String?) ?? '',
      description: (map['description'] as String?) ?? '',
      resolutionImageUrls:
          List<String>.from((map['resolutionImageUrls'] as List?) ?? const []),
      recheckCount: (map['recheckCount'] as num?)?.toInt() ?? 0,
      parentComplaintId: map['parentComplaintId'] as String?,
      linkedComplaintIds:
          List<String>.from((map['linkedComplaintIds'] as List?) ?? const []),
      categoryId: (map['categoryId'] as String?) ?? '',
      building: (map['building'] as String?) ?? '',
      roomNumber: (map['roomNumber'] as String?) ?? '',
      latitude: (map['latitude'] as num?)?.toDouble(),
      longitude: (map['longitude'] as num?)?.toDouble(),
      imageUrls: List<String>.from((map['imageUrls'] as List?) ?? const []),
      assignedDepartmentId: map['assignedDepartmentId'] as String?,
      priority: ComplaintPriority.fromValue(map['priority'] as String?),
      status: ComplaintStatus.fromValue(map['status'] as String?),
      // A just-written server timestamp is null until the server confirms it.
      createdAt: created is Timestamp ? created.toDate() : DateTime.now(),
    );
  }
}
