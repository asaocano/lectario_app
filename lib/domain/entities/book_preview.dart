class BookPreview {
  /// Id del libro en el catálogo de Lectario.
  final int id;
  final String title;
  final String author;
  final int? authorId;
  final int editions;
  final String? coverUrl;
  final int? publishYear;

  BookPreview({
    required this.id,
    required this.title,
    required this.author,
    this.authorId,
    required this.editions,
    this.coverUrl,
    this.publishYear,
  });
}
