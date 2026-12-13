import 'package:lectario_app/domain/entities/library_activity.dart';
import 'package:lectario_app/domain/entities/review.dart';

abstract class ReviewsDatasource {
  /// Reseña del usuario sobre el libro, o `null` si aún no la hizo.
  Future<Review?> getReview(int bookId);

  /// Crea la reseña o reemplaza la existente. Con [comment] vacío queda solo
  /// el puntaje.
  Future<Review> saveReview(int bookId, {required int rating, String comment});

  /// Reseñas del usuario como actividad, la más reciente primero.
  Future<List<LibraryActivity>> loadRecentReviews({int limit = 20});

  /// Elimina puntaje y opinión.
  Future<void> deleteReview(int bookId);
}
