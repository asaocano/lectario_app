import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lectario_app/core/errors/error_handler.dart';
import 'package:lectario_app/presentation/providers/auth/auth_provider.dart';
import 'package:lectario_app/presentation/providers/library/library_repository_provider.dart';
import 'package:lectario_app/presentation/providers/shared/error_handler_provider.dart';
import 'package:lectario_app/presentation/views/bookshelf_view.dart';

import 'bookshelf_notifier_test.dart' show FakeLibrary, book;

Future<void> pumpShelf(WidgetTester tester, FakeLibrary repo) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authStatusProvider.overrideWithValue(AuthStatus.authenticated),
        libraryRepositoryProvider.overrideWithValue(repo),
        errorHandlerProvider.overrideWithValue(
          ErrorHandler(showToast: (_, _) {}),
        ),
      ],
      child: const MaterialApp(home: BookshelfView()),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('cada filtro muestra solo los libros de su sección', (
    tester,
  ) async {
    final repo = FakeLibrary()
      ..server[2] = [book(1)]
      ..server[3] = [book(2)];
    await pumpShelf(tester, repo);

    expect(find.text('T1'), findsOneWidget);
    expect(find.text('T2'), findsNothing);

    await tester.tap(find.textContaining('Leídos'));
    await tester.pumpAndSettle();

    expect(find.text('T2'), findsOneWidget);
    expect(find.text('T1'), findsNothing);
  });

  testWidgets('una sección vacía invita a descubrir libros', (tester) async {
    await pumpShelf(tester, FakeLibrary());

    expect(find.text('Aún no tienes favoritos'), findsOneWidget);
    expect(find.text('Descubrir libros'), findsOneWidget);
  });

  testWidgets('"Cargar más" pide la siguiente página', (tester) async {
    final repo = FakeLibrary()..server[2] = List.generate(25, book);
    await pumpShelf(tester, repo);

    final more = find.text('Cargar\nmás');
    await tester.scrollUntilVisible(
      more,
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(more);
    await tester.pumpAndSettle();

    expect(more, findsNothing);
  });

  testWidgets('si la carga falla permite reintentar', (tester) async {
    final repo = FakeLibrary()..loadError = Exception('sin red');
    await pumpShelf(tester, repo);

    expect(find.text('No se pudo cargar tu biblioteca'), findsOneWidget);

    repo
      ..loadError = null
      ..server[2] = [book(7)];
    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();

    expect(find.text('T7'), findsOneWidget);
  });
}
