import 'package:lectario_app/domain/entities/book_preview.dart';

/// Un movimiento del usuario: un libro que agregó a una sección o que reseñó.
class LibraryActivity {
  final BookPreview book;
  final String statusName;
  final int statusId;
  final DateTime createdAt;

  /// Puntaje de la reseña; `null` si el movimiento no es una reseña.
  final int? rating;

  /// Opinión de la reseña (vacía si solo puntuó).
  final String comment;

  bool get isReview => rating != null;

  /// Qué hizo el usuario con el libro, para mostrarlo en la actividad.
  String get action => switch (statusId) {
    _ when isReview => 'Reseñaste este libro',
    3 => 'Agregado a Leídos',
    _ => 'Agregado a $statusName',
  };

  const LibraryActivity({
    required this.book,
    required this.statusName,
    required this.statusId,
    required this.createdAt,
    this.rating,
    this.comment = '',
  });

  /// Reseña de un libro, fechada en su última edición.
  const LibraryActivity.review({
    required this.book,
    required int this.rating,
    required this.createdAt,
    this.comment = '',
  }) : statusId = 0,
       statusName = 'Reseña';
}
