class PickedLocation {
  const PickedLocation({
    required this.latitude,
    required this.longitude,
    this.address,
  });

  final double latitude;
  final double longitude;

  /// Reverse geocoded text. Null when the lookup was unavailable.
  final String? address;
}
