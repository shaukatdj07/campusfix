/// Starting reference data, loaded once by an admin into an empty project.
/// The category list and building names are proposals: replace them with the
/// university's approved lists (edit here before seeding, or in Firestore).
abstract final class ReferenceSeedData {
  static const List<Map<String, Object>> departments = [
    {'id': 'electrical', 'name': 'Electrical Department'},
    {'id': 'plumbing', 'name': 'Plumbing and Water'},
    {'id': 'carpentry', 'name': 'Carpentry and Furniture'},
    {'id': 'it-services', 'name': 'IT Services'},
    {'id': 'housekeeping', 'name': 'Housekeeping'},
    {'id': 'lab-maintenance', 'name': 'Lab Maintenance'},
    {'id': 'security', 'name': 'Security Office'},
    {'id': 'civil-works', 'name': 'Civil Works'},
    {'id': 'grounds', 'name': 'Grounds and Parking'},
  ];

  static const List<Map<String, Object>> categories = [
    {'id': 'electricity', 'name': 'Electricity', 'defaultDepartmentId': 'electrical', 'sortOrder': 1, 'isActive': true},
    {'id': 'water-supply', 'name': 'Water Supply', 'defaultDepartmentId': 'plumbing', 'sortOrder': 2, 'isActive': true},
    {'id': 'furniture', 'name': 'Furniture', 'defaultDepartmentId': 'carpentry', 'sortOrder': 3, 'isActive': true},
    {'id': 'it-wifi', 'name': 'IT and WiFi', 'defaultDepartmentId': 'it-services', 'sortOrder': 4, 'isActive': true},
    {'id': 'cleanliness', 'name': 'Cleanliness', 'defaultDepartmentId': 'housekeeping', 'sortOrder': 5, 'isActive': true},
    {'id': 'washrooms', 'name': 'Washrooms', 'defaultDepartmentId': 'housekeeping', 'sortOrder': 6, 'isActive': true},
    {'id': 'labs', 'name': 'Labs', 'defaultDepartmentId': 'lab-maintenance', 'sortOrder': 7, 'isActive': true},
    {'id': 'security', 'name': 'Security', 'defaultDepartmentId': 'security', 'sortOrder': 8, 'isActive': true},
    {'id': 'air-conditioning', 'name': 'Air Conditioning and Fans', 'defaultDepartmentId': 'electrical', 'sortOrder': 9, 'isActive': true},
    {'id': 'building-civil', 'name': 'Building and Civil', 'defaultDepartmentId': 'civil-works', 'sortOrder': 10, 'isActive': true},
    {'id': 'classroom-equipment', 'name': 'Classroom Equipment', 'defaultDepartmentId': 'it-services', 'sortOrder': 11, 'isActive': true},
    {'id': 'grounds', 'name': 'Grounds and Parking', 'defaultDepartmentId': 'grounds', 'sortOrder': 12, 'isActive': true},
  ];

  static const List<Map<String, Object>> buildings = [
    {'id': 'main-block', 'name': 'Main Block', 'sortOrder': 1},
    {'id': 'science-block', 'name': 'Science Block', 'sortOrder': 2},
    {'id': 'computer-science-block', 'name': 'Computer Science Block', 'sortOrder': 3},
    {'id': 'library', 'name': 'Library', 'sortOrder': 4},
    {'id': 'admin-block', 'name': 'Administration Block', 'sortOrder': 5},
    {'id': 'cafeteria', 'name': 'Cafeteria', 'sortOrder': 6},
    {'id': 'sports-complex', 'name': 'Sports Complex', 'sortOrder': 7},
  ];
}
