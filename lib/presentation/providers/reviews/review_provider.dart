import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lectario_app/config/constants/environment.dart';
import 'package:lectario_app/data/datasources/reviews/reviews_datasource_impl.dart';
import 'package:lectario_app/data/repositories/reviews/reviews_repository_impl.dart';
import 'package:lectario_app/domain/entities/review.dart';
import 'package:lectario_app/domain/repositories/reviews/reviews_repository.dart';
import 'package:lectario_app/presentation/providers/network/api_client_provider.dart';
import 'package:lectario_app/presentation/providers/shared/error_handler_provider.dart';

final reviewsRepositoryProvider = Provider<ReviewsRepository>((ref) {
  return ReviewsRepositoryImpl(
    datasource: ReviewsDatasourceImpl(
      apiClient: ref.watch(apiClientProvider(Environment.lectarioApi)),
    ),
  );
});

/// Reseña del usuario sobre un libro (`null` si no ha hecho una). Si no se
/// puede cargar se avisa y queda en error: el botón de reseña no se
/// ofrece a ciegas, porque al guardar podría pisar una reseña existente.
final myReviewProvider = FutureProvider.autoDispose.family<Review?, int>((
  ref,
  bookId,
) {
  return unwrapOrReport(
    ref.watch(errorHandlerProvider),
    ref.watch(reviewsRepositoryProvider).getReview(bookId),
    fallback: 'No se pudo cargar tu reseña',
  );
}, retry: noRetry);
