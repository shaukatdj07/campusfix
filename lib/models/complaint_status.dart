enum ComplaintStatus {
  pending('Pending'),
  underReview('Under Review'),
  assigned('Assigned'),
  inProgress('In Progress'),
  resolved('Resolved'),
  rejected('Rejected');

  const ComplaintStatus(this.label);

  /// The label is also the value stored in Firestore.
  final String label;

  static ComplaintStatus fromValue(String? value) {
    for (final status in ComplaintStatus.values) {
      if (status.label == value) return status;
    }
    return ComplaintStatus.pending;
  }
}
