class ComplaintCategory {
  const ComplaintCategory({
    required this.id,
    required this.name,
    required this.defaultDepartmentId,
    required this.sortOrder,
    this.isActive = true,
  });

  final String id;
  final String name;
  final String defaultDepartmentId;
  final int sortOrder;
  final bool isActive;

  factory ComplaintCategory.fromMap(String id, Map<String, dynamic> map) {
    return ComplaintCategory(
      id: id,
      name: (map['name'] as String?) ?? id,
      defaultDepartmentId: (map['defaultDepartmentId'] as String?) ?? '',
      sortOrder: (map['sortOrder'] as num?)?.toInt() ?? 0,
      isActive: (map['isActive'] as bool?) ?? true,
    );
  }

  Map<String, dynamic> toMap() => {
        'name': name,
        'defaultDepartmentId': defaultDepartmentId,
        'sortOrder': sortOrder,
        'isActive': isActive,
      };
}
