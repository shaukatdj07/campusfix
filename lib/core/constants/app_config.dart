abstract final class AppConfig {

  static const List<String> allowedEmailDomains = ['test.edu'];

  static const int minPasswordLength = 8;

  static const int maxComplaintImages = 3;
  static const int maxResolutionImages = 3;

  static const int maxFeedbackLength = 500;
  static const int maxRechecks = 1;
  static const int maxTitleLength = 100;
  static const int maxDescriptionLength = 500;

  static const double campusLatitude = 31.5204;
  static const double campusLongitude = 74.3587;
  static const double defaultMapZoom = 16;
  static const String appPackageName = 'com.cyphernex.campusfix';

  static const String nominatimUserAgent =
      'CampusFix/1.0 (com.cyphernex.campusfix; CypherNex internship project)';
}
