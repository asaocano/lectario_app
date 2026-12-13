import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lectario_app/core/either/either.dart';
import 'package:lectario_app/core/errors/error_handler.dart';
import 'package:lectario_app/core/errors/failure.dart';
import 'package:lectario_app/core/exceptions/app_exception.dart';
import 'package:lectario_app/domain/entities/book_preview.dart';
import 'package:lectario_app/domain/entities/library_activity.dart';
import 'package:lectario_app/domain/entities/review.dart';
import 'package:lectario_app/domain/repositories/library/library_repository.dart';
import 'package:lectario_app/domain/repositories/reviews/reviews_repository.dart';
import 'package:lectario_app/presentation/providers/auth/auth_provider.dart';
import 'package:lectario_app/presentation/providers/library/library_repository_provider.dart';
import 'package:lectario_app/presentation/providers/profile/profile_provider.dart';
import 'package:lectario_app/presentation/providers/reviews/review_provider.dart';
import 'package:lectario_app/presentation/providers/shared/error_handler_provider.dart';

final book = BookPreview(id: 1, title: 'Rayuela', author: 'C', editions: 1);

class FakeLibrary extends Fake implements LibraryRepository {
  @override
  Result<List<BookPreview>> loadBooks({
    int limit = 10,
    int offset = 0,
    int status = 1,
  }) async => const Right([]);

  @override
  Result<List<LibraryActivity>> loadRecentActivity({int limit = 20}) async =>
      Right([
        LibraryActivity(
          book: book,
          statusId: 2,
          statusName: 'Favoritos',
          createdAt: DateTime(2026, 1, 1),
        ),
        LibraryActivity(
          book: book,
          statusId: 3,
          statusName: 'Leído',
          createdAt: DateTime(2026, 3, 1),
        ),
      ]);
}

class FakeReviews extends Fake implements ReviewsRepository {
  bool fails = false;

  @override
  Result<List<LibraryActivity>> loadRecentReviews({int limit = 20}) async =>
      fails
      ? const Left(Failure(NetworkException()))
      : Right([
          LibraryActivity.review(
            book: book,
            rating: 5,
            createdAt: DateTime(2026, 2, 1),
          ),
        ]);

  @override
  Result<Review?> getReview(int bookId) async => const Right(null);
}

Future<List<String>> load(FakeReviews reviews) async {
  final container = ProviderContainer(
    overrides: [
      authStatusProvider.overrideWithValue(AuthStatus.authenticated),
      libraryRepositoryProvider.overrideWithValue(FakeLibrary()),
      reviewsRepositoryProvider.overrideWithValue(reviews),
      errorHandlerProvider.overrideWithValue(
        ErrorHandler(showToast: (_, _) {}),
      ),
    ],
  );
  addTearDown(container.dispose);
  container.listen(recentActivityProvider, (_, _) {});
  final items = await container.read(recentActivityProvider.future);
  return [for (final item in items) item.statusName];
}

void main() {
  test(
    'mezcla biblioteca y reseñas, de la más reciente a la más antigua',
    () async {
      expect(await load(FakeReviews()), ['Leído', 'Reseña', 'Favoritos']);
    },
  );

  test('si fallan las reseñas se muestra la biblioteca', () async {
    expect(await load(FakeReviews()..fails = true), ['Leído', 'Favoritos']);
  });
}
