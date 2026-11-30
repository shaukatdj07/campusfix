/// Data collected by the complaint form.
class ComplaintSubmission {
  const ComplaintSubmission({
    required this.ticketId,
    required this.title,
    required this.description,
    required this.categoryId,
    required this.building,
    required this.roomNumber,
    required this.imagePaths,
    this.latitude,
    this.longitude,
  });

  final String ticketId;
  final String title;
  final String description;
  final String categoryId;
  final String building;
  final String roomNumber;
  final List<String> imagePaths;
  final double? latitude;
  final double? longitude;
}

class SubmissionResult {
  const SubmissionResult({required this.ticketId, required this.queuedOffline});

  final String ticketId;

  /// True when the server did not confirm in time. Firestore keeps the write
  /// on the device and sends it when the connection returns.
  final bool queuedOffline;
}
