import 'package:lectario_app/core/errors/failure.dart';
import 'package:lectario_app/domain/entities/library_activity.dart';
import 'package:lectario_app/domain/entities/review.dart';

abstract class ReviewsRepository {
  /// Reseña del usuario sobre el libro, o `null` si aún no la hizo.
  Result<Review?> getReview(int bookId);

  /// Crea la reseña o reemplaza la existente. Con [comment] vacío queda solo
  /// el puntaje.
  Result<Review> saveReview(int bookId, {required int rating, String comment});

  /// Reseñas del usuario como actividad, la más reciente primero.
  Result<List<LibraryActivity>> loadRecentReviews({int limit = 20});

  /// Elimina puntaje y opinión.
  Result<void> deleteReview(int bookId);
}
