import 'package:lectario_app/core/errors/failure.dart';
import 'package:lectario_app/domain/datasources/reviews/reviews_datasource.dart';
import 'package:lectario_app/domain/entities/library_activity.dart';
import 'package:lectario_app/domain/entities/review.dart';
import 'package:lectario_app/domain/repositories/reviews/reviews_repository.dart';

class ReviewsRepositoryImpl implements ReviewsRepository {
  final ReviewsDatasource datasource;

  ReviewsRepositoryImpl({required this.datasource});

  @override
  Result<Review?> getReview(int bookId) =>
      guard(() => datasource.getReview(bookId));

  @override
  Result<Review> saveReview(
    int bookId, {
    required int rating,
    String comment = '',
  }) => guard(
    () => datasource.saveReview(bookId, rating: rating, comment: comment),
  );

  @override
  Result<List<LibraryActivity>> loadRecentReviews({int limit = 20}) =>
      guard(() => datasource.loadRecentReviews(limit: limit));

  @override
  Result<void> deleteReview(int bookId) =>
      guard(() => datasource.deleteReview(bookId));
}
