import 'package:lectario_app/core/network/api_client.dart';
import 'package:lectario_app/data/mappers/book_preview_mapper.dart';
import 'package:lectario_app/domain/datasources/reviews/reviews_datasource.dart';
import 'package:lectario_app/domain/entities/library_activity.dart';
import 'package:lectario_app/domain/entities/review.dart';

class ReviewsDatasourceImpl implements ReviewsDatasource {
  final ApiClient apiClient;

  ReviewsDatasourceImpl({required this.apiClient});

  @override
  Future<Review?> getReview(int bookId) async {
    final response = await apiClient.get<Map<String, dynamic>>(
      'books/$bookId/review',
    );
    final review = response.data?['review'] as Map<String, dynamic>?;
    return review == null ? null : Review.fromJson(review);
  }

  @override
  Future<Review> saveReview(
    int bookId, {
    required int rating,
    String comment = '',
  }) async {
    final response = await apiClient.put<Map<String, dynamic>>(
      'books/$bookId/review',
      body: {'rating': rating, 'comment': comment.trim()},
    );
    return Review.fromJson(response.data!);
  }

  @override
  Future<List<LibraryActivity>> loadRecentReviews({int limit = 20}) async {
    final response = await apiClient.get<List<dynamic>>(
      'reviews',
      queryParams: {'limit': limit},
    );

    return (response.data ?? []).cast<Map<String, dynamic>>().map((row) {
      return LibraryActivity.review(
        book: BookPreviewMapper.fromJson(row['book'] as Map<String, dynamic>),
        rating: row['rating'] as int,
        comment: row['comment'] as String? ?? '',
        createdAt: DateTime.parse(row['updatedAt'] as String).toLocal(),
      );
    }).toList();
  }

  @override
  Future<void> deleteReview(int bookId) async {
    await apiClient.delete('books/$bookId/review');
  }
}
