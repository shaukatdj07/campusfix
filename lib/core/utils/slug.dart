abstract final class Slug {
  /// "IT and WiFi" becomes "it-and-wifi". Empty when nothing usable remains.
  static String from(String input) {
    final lower = input.trim().toLowerCase();
    final dashed = lower.replaceAll(RegExp(r'[^a-z0-9]+'), '-');
    return dashed.replaceAll(RegExp(r'^-+|-+$'), '');
  }
}
