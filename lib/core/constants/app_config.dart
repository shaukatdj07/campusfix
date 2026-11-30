abstract final class AppConfig {
  /// Institutional email domains allowed for student self-registration.
  /// Keep in sync with the domain check in firestore.rules.
  static const List<String> allowedEmailDomains = ['test.edu'];

  static const int minPasswordLength = 8;

  // Complaint form limits. Keep in sync with firestore.rules.
  static const int maxComplaintImages = 3;
  static const int maxResolutionImages = 3;

  // Feedback and recheck. Keep maxRechecks in sync with firestore.rules.
  static const int maxFeedbackLength = 500;
  static const int maxRechecks = 1;
  static const int maxTitleLength = 100;
  static const int maxDescriptionLength = 500;

  // Map and geocoding. Set the campus coordinates to the real campus.
  static const double campusLatitude = 31.5204;
  static const double campusLongitude = 74.3587;
  static const double defaultMapZoom = 16;
  static const String appPackageName = 'com.cyphernex.campusfix';

  /// Nominatim requires an identifying User-Agent.
  static const String nominatimUserAgent =
      'CampusFix/1.0 (com.cyphernex.campusfix; CypherNex internship project)';
}
