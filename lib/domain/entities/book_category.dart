class BookCategory {
  final String id;
  final String title;

  /// Identificador de la categoría en la API de Lectario.
  final String apiValue;

  const BookCategory({
    required this.id,
    required this.title,
    required this.apiValue,
  });
}
