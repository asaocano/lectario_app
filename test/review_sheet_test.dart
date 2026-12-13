import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lectario_app/core/either/either.dart';
import 'package:lectario_app/core/errors/error_handler.dart';
import 'package:lectario_app/core/errors/failure.dart';
import 'package:lectario_app/core/exceptions/app_exception.dart';
import 'package:lectario_app/domain/entities/library_activity.dart';
import 'package:lectario_app/domain/entities/review.dart';
import 'package:lectario_app/domain/repositories/reviews/reviews_repository.dart';
import 'package:lectario_app/presentation/providers/reviews/review_provider.dart';
import 'package:lectario_app/presentation/providers/shared/error_handler_provider.dart';
import 'package:lectario_app/presentation/widgets/review/review_sheet.dart';

class FakeReviews implements ReviewsRepository {
  Review? stored;
  bool fails = false;
  int saves = 0;
  int deletes = 0;

  @override
  Result<Review?> getReview(int bookId) async => Right(stored);

  @override
  Result<Review> saveReview(
    int bookId, {
    required int rating,
    String comment = '',
  }) async {
    saves++;
    if (fails) return const Left(Failure(NetworkException()));
    return Right(stored = Review(rating: rating, comment: comment.trim()));
  }

  @override
  Result<List<LibraryActivity>> loadRecentReviews({int limit = 20}) async =>
      const Right([]);

  @override
  Result<void> deleteReview(int bookId) async {
    deletes++;
    if (fails) return const Left(Failure(NetworkException()));
    stored = null;
    return const Right(null);
  }
}

Future<void> openSheet(WidgetTester tester, FakeReviews reviews) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        reviewsRepositoryProvider.overrideWithValue(reviews),
        errorHandlerProvider.overrideWithValue(
          ErrorHandler(showToast: (_, _) {}),
        ),
      ],
      child: MaterialApp(
        home: Consumer(
          builder: (context, ref, _) {
            final review = ref.watch(myReviewProvider(1));
            return Scaffold(
              body: review.when(
                loading: () => const SizedBox(),
                error: (_, _) => const Text('error'),
                data: (current) => Column(
                  children: [
                    Text(
                      current == null
                          ? 'sin reseña'
                          : 'puntaje ${current.rating}',
                    ),
                    TextButton(
                      onPressed: () => showReviewSheet(
                        context,
                        bookId: 1,
                        bookTitle: 'Rayuela',
                        current: current,
                      ),
                      child: const Text('abrir'),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('abrir'));
  await tester.pumpAndSettle();
}

FilledButton saveButton(WidgetTester tester) => tester.widget<FilledButton>(
  find.widgetWithText(FilledButton, 'Guardar reseña'),
);

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
  });

  testWidgets('el puntaje es obligatorio: sin estrellas no se puede guardar', (
    tester,
  ) async {
    await openSheet(tester, FakeReviews());

    expect(find.text('Reseña este libro'), findsOneWidget);
    expect(saveButton(tester).onPressed, isNull);

    await tester.tap(find.bySemanticsLabel('3 estrellas'));
    await tester.pump();

    expect(saveButton(tester).onPressed, isNotNull);
  });

  testWidgets('guarda puntaje sin opinión y cierra el modal', (tester) async {
    final reviews = FakeReviews();
    await openSheet(tester, reviews);

    await tester.tap(find.bySemanticsLabel('4 estrellas'));
    await tester.pump();
    await tester.tap(find.text('Guardar reseña'));
    await tester.pumpAndSettle();

    expect(reviews.stored?.rating, 4);
    expect(reviews.stored?.comment, '');
    expect(find.text('Guardar reseña'), findsNothing);
    expect(find.text('puntaje 4'), findsOneWidget);
  });

  testWidgets('la opinión se limita al máximo de caracteres', (tester) async {
    await openSheet(tester, FakeReviews());

    await tester.enterText(
      find.byType(TextField),
      'a' * (Review.maxCommentLength + 50),
    );
    await tester.pump();

    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.controller!.text.length, Review.maxCommentLength);
    expect(
      find.text('${Review.maxCommentLength}/${Review.maxCommentLength}'),
      findsOneWidget,
    );
  });

  testWidgets('una reseña existente se muestra y se puede editar', (
    tester,
  ) async {
    final reviews = FakeReviews()
      ..stored = const Review(rating: 2, comment: 'Regular');
    await openSheet(tester, reviews);

    expect(find.text('Tu reseña'), findsOneWidget);
    expect(find.text('Regular'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('5 estrellas'));
    await tester.enterText(find.byType(TextField), '');
    await tester.pump();
    await tester.tap(find.text('Guardar reseña'));
    await tester.pumpAndSettle();

    // Se cambia el puntaje y se quita la opinión
    expect(reviews.stored?.rating, 5);
    expect(reviews.stored?.comment, '');
    expect(find.text('puntaje 5'), findsOneWidget);
  });

  testWidgets('eliminar pide confirmación y deja reseñar de nuevo', (
    tester,
  ) async {
    final reviews = FakeReviews()..stored = const Review(rating: 3);
    await openSheet(tester, reviews);

    await tester.tap(find.text('Eliminar reseña'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(reviews.deletes, 0);

    await tester.tap(find.text('Eliminar reseña'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Eliminar'));
    await tester.pumpAndSettle();

    expect(reviews.deletes, 1);
    expect(find.text('sin reseña'), findsOneWidget);
  });

  testWidgets('si falla al guardar el modal sigue abierto con lo escrito', (
    tester,
  ) async {
    final reviews = FakeReviews()..fails = true;
    await openSheet(tester, reviews);

    await tester.tap(find.bySemanticsLabel('1 estrella'));
    await tester.enterText(find.byType(TextField), 'Mi opinión');
    await tester.pump();
    await tester.tap(find.text('Guardar reseña'));
    await tester.pumpAndSettle();

    expect(reviews.saves, 1);
    expect(find.text('Guardar reseña'), findsOneWidget);
    expect(find.text('Mi opinión'), findsOneWidget);
    expect(saveButton(tester).onPressed, isNotNull);
  });
}
