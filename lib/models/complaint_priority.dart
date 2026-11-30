enum ComplaintPriority {
  low('Low'),
  medium('Medium'),
  high('High'),
  critical('Critical');

  const ComplaintPriority(this.label);

  final String label;

  static ComplaintPriority fromValue(String? value) {
    // The SRS schema writes "Med"; accept it as Medium.
    if (value == 'Med') return ComplaintPriority.medium;
    for (final priority in ComplaintPriority.values) {
      if (priority.label == value) return priority;
    }
    return ComplaintPriority.medium;
  }
}
