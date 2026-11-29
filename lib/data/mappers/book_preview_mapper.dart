import 'package:lectario_app/domain/entities/book_preview.dart';

/// Convierte los libros que devuelve la API de Lectario.
class BookPreviewMapper {
  static BookPreview fromJson(Map<String, dynamic> json) => BookPreview(
    id: json['id'] as int,
    title: json['title'] as String,
    author: json['author'] as String,
    authorId: json['authorId'] as int?,
    coverUrl: json['coverUrl'] as String?,
    publishYear: json['publishYear'] as int?,
    editions: json['editions'] as int? ?? 1,
  );

  static List<BookPreview> fromJsonList(List<dynamic>? json) =>
      (json ?? []).cast<Map<String, dynamic>>().map(fromJson).toList();
}
