import 'picked_location.dart';

/// An unsent complaint stored on the device (SQLite).
class ComplaintDraft {
  const ComplaintDraft({
    this.id,
    required this.studentId,
    required this.updatedAt,
    this.title = '',
    this.description = '',
    this.categoryId,
    this.building,
    this.roomNumber = '',
    this.imagePaths = const [],
    this.location,
  });

  /// Null until the draft has been saved once.
  final int? id;
  final String studentId;
  final DateTime updatedAt;
  final String title;
  final String description;
  final String? categoryId;
  final String? building;
  final String roomNumber;
  final List<String> imagePaths;
  final PickedLocation? location;

  bool get hasContent =>
      title.trim().isNotEmpty ||
      description.trim().isNotEmpty ||
      roomNumber.trim().isNotEmpty ||
      categoryId != null ||
      building != null ||
      imagePaths.isNotEmpty ||
      location != null;

  ComplaintDraft copyWith({
    int? id,
    List<String>? imagePaths,
    DateTime? updatedAt,
  }) {
    return ComplaintDraft(
      id: id ?? this.id,
      studentId: studentId,
      updatedAt: updatedAt ?? this.updatedAt,
      title: title,
      description: description,
      categoryId: categoryId,
      building: building,
      roomNumber: roomNumber,
      imagePaths: imagePaths ?? this.imagePaths,
      location: location,
    );
  }

  Map<String, dynamic> toJson() => {
        'title': title,
        'description': description,
        'categoryId': categoryId,
        'building': building,
        'roomNumber': roomNumber,
        'imagePaths': imagePaths,
        'latitude': location?.latitude,
        'longitude': location?.longitude,
        'address': location?.address,
      };

  factory ComplaintDraft.fromJson({
    required int id,
    required String studentId,
    required DateTime updatedAt,
    required Map<String, dynamic> json,
  }) {
    final lat = (json['latitude'] as num?)?.toDouble();
    final lng = (json['longitude'] as num?)?.toDouble();
    return ComplaintDraft(
      id: id,
      studentId: studentId,
      updatedAt: updatedAt,
      title: (json['title'] as String?) ?? '',
      description: (json['description'] as String?) ?? '',
      categoryId: json['categoryId'] as String?,
      building: json['building'] as String?,
      roomNumber: (json['roomNumber'] as String?) ?? '',
      imagePaths: List<String>.from((json['imagePaths'] as List?) ?? const []),
      location: lat != null && lng != null
          ? PickedLocation(
              latitude: lat,
              longitude: lng,
              address: json['address'] as String?,
            )
          : null,
    );
  }
}
