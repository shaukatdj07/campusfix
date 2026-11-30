class GeocodingException implements Exception {
  const GeocodingException(this.message);
  final String message;

  @override
  String toString() => message;
}

abstract class GeocodingRepository {
  /// Returns a readable address, or null when none exists for the point.
  /// Throws [GeocodingException] when the lookup fails.
  Future<String?> reverseGeocode(double latitude, double longitude);
}
