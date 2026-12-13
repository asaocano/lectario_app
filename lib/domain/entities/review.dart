/// Reseña del usuario sobre un libro: puntaje de 1 a 5 y opinión opcional.
class Review {
  /// Máximo de caracteres de la opinión (el mismo límite que valida la API).
  static const int maxCommentLength = 500;

  final int rating;

  /// Vacía si el usuario solo puntuó.
  final String comment;

  const Review({required this.rating, this.comment = ''});

  factory Review.fromJson(Map<String, dynamic> json) => Review(
    rating: json['rating'] as int,
    comment: json['comment'] as String? ?? '',
  );
}
