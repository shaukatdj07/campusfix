abstract final class DurationFormatter {
  /// Hours as short text: "40 min", "5.5 h", "3.2 days".
  static String hours(double hours) {
    if (hours < 1) return '${(hours * 60).round()} min';
    if (hours < 48) {
      return '${hours.toStringAsFixed(hours < 10 ? 1 : 0)} h';
    }
    return '${(hours / 24).toStringAsFixed(1)} days';
  }

  static String duration(Duration d) => hours(d.inMinutes / 60.0);
}
