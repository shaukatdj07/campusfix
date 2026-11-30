class Building {
  const Building({
    required this.id,
    required this.name,
    required this.sortOrder,
  });

  final String id;
  final String name;
  final int sortOrder;

  factory Building.fromMap(String id, Map<String, dynamic> map) {
    return Building(
      id: id,
      name: (map['name'] as String?) ?? id,
      sortOrder: (map['sortOrder'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toMap() => {'name': name, 'sortOrder': sortOrder};
}
