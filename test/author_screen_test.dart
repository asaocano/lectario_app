import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lectario_app/core/either/either.dart';
import 'package:lectario_app/core/errors/error_handler.dart';
import 'package:lectario_app/core/errors/failure.dart';
import 'package:lectario_app/core/exceptions/app_exception.dart';
import 'package:lectario_app/domain/entities/author.dart';
import 'package:lectario_app/domain/entities/book_preview.dart';
import 'package:lectario_app/domain/entities/user_profile.dart';
import 'package:lectario_app/domain/entities/library_stats.dart';
import 'package:lectario_app/domain/repositories/authors/authors_repository.dart';
import 'package:lectario_app/presentation/providers/auth/auth_provider.dart';
import 'package:lectario_app/presentation/providers/authors/authors_repository_provider.dart';
import 'package:lectario_app/presentation/providers/library/library_repository_provider.dart';
import 'package:lectario_app/presentation/providers/profile/profile_provider.dart';
import 'package:lectario_app/presentation/providers/shared/error_handler_provider.dart';
import 'package:lectario_app/presentation/screens/author_screen.dart';
import 'package:lectario_app/presentation/views/profile_view.dart';

import 'bookshelf_notifier_test.dart' show FakeLibrary;

class FakeAuthors implements AuthorsRepository {
  Author author = Author(id: 7, name: 'Julio Cortázar');
  List<BookPreview> books = [];
  bool fails = false;

  /// Si la última petición de libros pidió una selección al azar.
  bool? askedRandom;

  @override
  Result<Author> getAuthorById(int authorId) async =>
      fails ? const Left(Failure(NetworkException())) : Right(author);

  @override
  Result<List<BookPreview>> getBooksByAuthor(
    int authorId, {
    bool random = false,
  }) async {
    askedRandom = random;
    return Right(books);
  }
}

BookPreview book(int id, String title) =>
    BookPreview(id: id, title: title, author: 'Julio Cortázar', editions: 1);

final errorHandler = ErrorHandler(showToast: (_, _) {});

Future<void> pumpAuthor(WidgetTester tester, FakeAuthors authors) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authorsRepositoryProvider.overrideWithValue(authors),
        errorHandlerProvider.overrideWithValue(errorHandler),
      ],
      child: const MaterialApp(home: AuthorScreen(authorId: 7)),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('muestra foto, nombre, fechas, biografía y libros al azar', (
    tester,
  ) async {
    final authors = FakeAuthors()
      ..author = Author(
        id: 7,
        name: 'Julio Cortázar',
        fullName: 'Julio Florencio Cortázar',
        birthDate: '26 de agosto de 1914',
        deathDate: '12 de febrero de 1984',
        biography: 'Escritor argentino.',
      )
      ..books = [book(1, 'Rayuela'), book(2, 'Bestiario')];

    await pumpAuthor(tester, authors);

    expect(find.text('Julio Cortázar'), findsOneWidget);
    expect(find.text('Julio Florencio Cortázar'), findsOneWidget);
    expect(find.text('Nació el 26 de agosto de 1914'), findsOneWidget);
    expect(find.text('Falleció el 12 de febrero de 1984'), findsOneWidget);
    expect(find.text('Escritor argentino.'), findsOneWidget);
    expect(find.text('Libros de Julio Cortázar'), findsOneWidget);
    expect(find.text('Rayuela'), findsOneWidget);
    expect(find.text('Bestiario'), findsOneWidget);
    expect(authors.askedRandom, isTrue);
  });

  testWidgets('sin fecha de muerte, biografía ni libros lo dice', (
    tester,
  ) async {
    await pumpAuthor(tester, FakeAuthors());

    expect(find.textContaining('Falleció'), findsNothing);
    expect(find.text('Aún no tenemos la biografía de este autor.'), findsOne);
    expect(
      find.text('Todavía no hay libros de este autor en el catálogo.'),
      findsOneWidget,
    );
  });

  testWidgets('una biografía larga se pliega y se puede expandir', (
    tester,
  ) async {
    final authors = FakeAuthors()
      ..author = Author(id: 7, name: 'Autor', biography: 'Texto largo. ' * 60);
    await pumpAuthor(tester, authors);

    await tester.tap(find.text('Leer más'));
    await tester.pumpAndSettle();

    expect(find.text('Mostrar menos'), findsOneWidget);
  });

  testWidgets('si falla la carga permite reintentar', (tester) async {
    final authors = FakeAuthors()..fails = true;
    await pumpAuthor(tester, authors);

    expect(find.text('No se pudo cargar al autor'), findsOneWidget);

    authors.fails = false;
    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();

    expect(find.text('Julio Cortázar'), findsOneWidget);
  });

  group('etiquetas de autor en el perfil', () {
    Future<GoRouter> pumpProfile(WidgetTester tester) async {
      // Pantalla alta para que las etiquetas queden a la vista
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final repo = FakeLibrary()
        ..server[2] = [
          BookPreview(
            id: 1,
            title: 'T1',
            author: 'Con página',
            authorId: 9,
            editions: 1,
          ),
          BookPreview(id: 2, title: 'T2', author: 'Sin página', editions: 1),
        ];
      final router = GoRouter(
        routes: [
          GoRoute(path: '/', builder: (_, _) => const ProfileView()),
          GoRoute(
            path: '/author/:id',
            builder: (_, state) =>
                Text('página del autor ${state.pathParameters['id']}'),
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authStatusProvider.overrideWithValue(AuthStatus.authenticated),
            libraryRepositoryProvider.overrideWithValue(repo),
            errorHandlerProvider.overrideWithValue(errorHandler),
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
              (ref) async => const LibraryStats(),
            ),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();
      return router;
    }

    testWidgets('tocar un autor con página abre su pantalla', (tester) async {
      await pumpProfile(tester);

      await tester.tap(find.text('Con página'));
      await tester.pumpAndSettle();

      expect(find.text('página del autor 9'), findsOneWidget);
    });

    testWidgets('solo las etiquetas con página se anuncian como botón', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pumpProfile(tester);

      expect(find.bySemanticsLabel('Ver a Con página'), findsOneWidget);
      expect(find.bySemanticsLabel('Ver a Sin página'), findsNothing);
      expect(find.byIcon(Icons.arrow_forward_rounded), findsOneWidget);
      semantics.dispose();
    });
  });
}
