class UserProfile {
  final int id;
  final String firstName;
  final String lastName;
  final String email;
  final String slug;
  final DateTime? createdAt;

  const UserProfile({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.slug,
    this.createdAt,
  });

  String get fullName => '$firstName $lastName'.trim();

  /// Inicial para el avatar (primera letra del nombre, o del slug)
  String get initial {
    final source = firstName.isNotEmpty ? firstName : slug;
    return source.isEmpty ? '?' : source[0].toUpperCase();
  }
}
