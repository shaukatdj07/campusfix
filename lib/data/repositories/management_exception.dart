class ManagementException implements Exception {
  const ManagementException(this.message);
  final String message;

  @override
  String toString() => message;
}
