class Department {
  const Department({required this.id, required this.name});

  final String id;
  final String name;

  factory Department.fromMap(String id, Map<String, dynamic> map) {
    return Department(id: id, name: (map['name'] as String?) ?? id);
  }

  Map<String, dynamic> toMap() => {'name': name};
}
