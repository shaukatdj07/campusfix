import 'package:cloud_firestore/cloud_firestore.dart';

import 'complaint_status.dart';

/// One audit record from complaint_status_history.
class StatusHistoryEntry {
  const StatusHistoryEntry({
    required this.id,
    required this.complaintId,
    required this.previousStatus,
    required this.newStatus,
    required this.updatedBy,
    required this.remarks,
    required this.timestamp,
  });

  final String id;
  final String complaintId;

  /// Empty for the first entry (the complaint was just created).
  final String previousStatus;
  final ComplaintStatus newStatus;
  final String updatedBy;
  final String remarks;
  final DateTime timestamp;

  factory StatusHistoryEntry.fromMap(String id, Map<String, dynamic> map) {
    final time = map['timestamp'];
    return StatusHistoryEntry(
      id: id,
      complaintId: (map['complaintId'] as String?) ?? '',
      previousStatus: (map['previousStatus'] as String?) ?? '',
      newStatus: ComplaintStatus.fromValue(map['newStatus'] as String?),
      updatedBy: (map['updatedBy'] as String?) ?? '',
      remarks: (map['remarks'] as String?) ?? '',
      // A just-written server timestamp is null until the server confirms it.
      timestamp: time is Timestamp ? time.toDate() : DateTime.now(),
    );
  }
}
