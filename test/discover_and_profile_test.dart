import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lectario_app/core/either/either.dart';
import 'package:lectario_app/core/errors/error_handler.dart';
import 'package:lectario_app/core/errors/failure.dart';
import 'package:lectario_app/core/exceptions/app_exception.dart';
import 'package:lectario_app/domain/entities/book.dart';
import 'package:lectario_app/domain/entities/book_category.dart';
import 'package:lectario_app/domain/entities/book_preview.dart';
import 'package:lectario_app/domain/entities/library_stats.dart';
import 'package:lectario_app/domain/entities/user_profile.dart';
import 'package:lectario_app/domain/repositories/books/books_repository.dart';
import 'package:lectario_app/presentation/providers/auth/auth_provider.dart';
import 'package:lectario_app/presentation/providers/library/library_repository_provider.dart';
import 'package:lectario_app/presentation/providers/books/preview_books_provider.dart';
import 'package:lectario_app/presentation/providers/profile/profile_provider.dart';
import 'package:lectario_app/presentation/views/discover_view.dart';
import 'package:lectario_app/presentation/views/profile_view.dart';

import 'bookshelf_notifier_test.dart' show FakeLibrary, book;

class FakeBooks implements BooksRepository {
  /// Libros que devuelve cada categoría.
  List<BookPreview> Function(BookCategory category) books = (_) => [
    BookPreview(id: 1, title: 'Libro', author: 'Autor', editions: 1),
  ];

  /// Decide qué categorías fallan.
  bool Function(BookCategory category) fails = (_) => false;

  @override
  Result<List<BookPreview>> getBooksByCategory(
    BookCategory category,
    int limit,
    int offset,
  ) async {
    if (fails(category)) return const Left(Failure(NetworkException()));
    return Right(books(category));
  }

  @override
  Result<Book> getBookDetails(BookPreview preview) async =>
      throw UnimplementedError();

  @override
  Result<List<BookPreview>> getBooksByQuery(String query) async =>
      const Right([]);
}

Future<void> pumpDiscover(WidgetTester tester, FakeBooks books) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        previewBooksProvider.overrideWith(
          (ref) => PreviewBooksNotifier(
            repository: books,
            errorHandler: ErrorHandler(showToast: (_, _) {}),
          )..loadInitialCatalogs(),
        ),
      ],
      child: const MaterialApp(home: Scaffold(body: DiscoverView())),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('si todo falla no se queda cargando y permite reintentar', (
    tester,
  ) async {
    final books = FakeBooks()..fails = (_) => true;
    await pumpDiscover(tester, books);

    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('No se pudo cargar el catálogo'), findsOneWidget);

    books.fails = (_) => false;
    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();

    expect(find.text('Libro'), findsWidgets);
    expect(find.text('Reintentar'), findsNothing);
  });

  testWidgets('si falla una categoría se muestran las demás', (tester) async {
    var first = true;
    final books = FakeBooks()
      ..fails = (_) {
        final fail = first;
        first = false;
        return fail;
      };
    await pumpDiscover(tester, books);

    expect(find.text('Libro'), findsWidgets);
    await tester.scrollUntilVisible(
      find.text('Algunas categorías no se pudieron cargar'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
  });

  testWidgets('destaca un libro y no repite los demás', (tester) async {
    BookPreview preview(int id, String title) =>
        BookPreview(id: id, title: title, author: 'Autor', editions: 1);
    final books = FakeBooks()
      ..books = (_) => [preview(1, 'Alicia'), preview(2, 'Drácula')];

    await pumpDiscover(tester, books);

    expect(find.textContaining('Destacado en'), findsOneWidget);
    expect(find.text('Alicia'), findsOneWidget);
    expect(find.text('Drácula'), findsOneWidget);
  });

  testWidgets('el perfil ya no tiene la sección Actividad', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          profileProvider.overrideWith(
            (ref) async => const UserProfile(
              id: 1,
              firstName: 'Ana',
              lastName: 'López',
              email: 'ana@example.test',
              slug: 'ana',
            ),
          ),
          libraryStatsProvider.overrideWith(
            (ref) async => const LibraryStats(read: 1, favorites: 2),
          ),
          authStatusProvider.overrideWithValue(AuthStatus.authenticated),
          libraryRepositoryProvider.overrideWithValue(
            FakeLibrary()..server[2] = [book(1), book(2)],
          ),
        ],
        child: const MaterialApp(home: ProfileView()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Ana López'), findsOneWidget);
    expect(find.text('Actividad'), findsNothing);
    expect(find.text('libro leído'), findsOneWidget);
    expect(find.text('2 favoritos · 0 por leer'), findsOneWidget);
    expect(find.text('Tus favoritos'), findsOneWidget);
    // Un solo autor aunque tenga dos libros
    expect(find.text('A'), findsNWidgets(2)); // avatar y etiqueta
  });
}
