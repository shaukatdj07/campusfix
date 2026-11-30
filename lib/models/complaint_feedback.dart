import 'package:cloud_firestore/cloud_firestore.dart';

/// A student's rating of the resolved work. The document id is the complaint
/// id, so a complaint has at most one.
class ComplaintFeedback {
  const ComplaintFeedback({
    required this.complaintId,
    required this.studentId,
    required this.rating,
    required this.message,
    required this.createdAt,
  });

  final String complaintId;
  final String studentId;
  final int rating;
  final String message;
  final DateTime createdAt;

  factory ComplaintFeedback.fromMap(String id, Map<String, dynamic> map) {
    final created = map['createdAt'];
    return ComplaintFeedback(
      complaintId: (map['complaintId'] as String?) ?? id,
      studentId: (map['studentId'] as String?) ?? '',
      rating: ((map['rating'] as num?)?.toInt() ?? 0).clamp(0, 5),
      message: (map['message'] as String?) ?? '',
      // A just-written server timestamp is null until the server confirms it.
      createdAt: created is Timestamp ? created.toDate() : DateTime.now(),
    );
  }
}
