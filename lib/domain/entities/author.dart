class Author {
  final int id;
  final String name;
  final String fullName;
  final String birthDate;
  final String deathDate;
  final String biography;
  final String? photoUrl;

  Author({
    required this.id,
    required this.name,
    this.fullName = '',
    this.birthDate = '',
    this.deathDate = '',
    this.biography = '',
    this.photoUrl,
  });
}
