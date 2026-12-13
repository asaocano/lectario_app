import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lectario_app/domain/entities/book_preview.dart';
import 'package:lectario_app/domain/entities/library_activity.dart';
import 'package:lectario_app/domain/entities/user_profile.dart';
import 'package:lectario_app/presentation/providers/profile/profile_provider.dart';
import 'package:lectario_app/presentation/shared/custom_bottom_navigation.dart';
import 'package:lectario_app/presentation/views/activity_view.dart';

Future<void> pumpActivity(
  WidgetTester tester,
  List<LibraryActivity> items,
) async {
  final router = GoRouter(
    initialLocation: '/home/0',
    routes: [
      GoRoute(
        path: '/home/:view',
        builder: (_, state) {
          final index = int.parse(state.pathParameters['view']!);
          return Scaffold(
            body: index == 0 ? const ActivityView() : Text('vista $index'),
            bottomNavigationBar: CustomBottomNavigation(currentIndex: index),
          );
        },
      ),
    ],
  );

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        recentActivityProvider.overrideWith((ref) async => items),
        profileProvider.overrideWith(
          (ref) async => const UserProfile(
            id: 1,
            firstName: 'Ana',
            lastName: 'López',
            email: 'ana@example.test',
            slug: 'ana',
          ),
        ),
      ],
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('sin actividad: muestra el aviso y lleva a Descubre', (
    tester,
  ) async {
    await pumpActivity(tester, []);

    expect(
      find.text(
        'No hay actividad reciente. Explora libros nuevos para comenzar',
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('Descubrir libros'));
    await tester.pumpAndSettle();
    expect(find.text('vista 1'), findsOneWidget);
  });

  LibraryActivity added(int id, String title) => LibraryActivity(
    book: BookPreview(id: id, title: title, author: 'Cortázar', editions: 1),
    statusId: 2,
    statusName: 'Favoritos',
    createdAt: DateTime.now(),
  );

  testWidgets('con actividad: saluda y destaca el último libro', (
    tester,
  ) async {
    await pumpActivity(tester, [added(1, 'Rayuela')]);

    expect(find.text('Hola, Ana'), findsOneWidget);
    expect(find.text('Lo último que agregaste'), findsOneWidget);
    // Destacado y también en la lista
    expect(find.text('Rayuela'), findsNWidgets(2));
    expect(find.text('Tu actividad'), findsOneWidget);
    for (final label in ['Descubre', 'Mi librero', 'Perfil']) {
      expect(find.text(label), findsOneWidget);
    }
  });

  testWidgets('un libro aparece una vez por cada acción realizada', (
    tester,
  ) async {
    final book = BookPreview(
      id: 1,
      title: 'Rayuela',
      author: 'Cortázar',
      editions: 1,
    );

    await pumpActivity(tester, [
      LibraryActivity.review(book: book, rating: 5, createdAt: DateTime.now()),
      added(1, 'Rayuela'),
    ]);

    // Una vez destacado y dos en la lista
    expect(find.text('Rayuela'), findsNWidgets(3));
    expect(find.textContaining('Reseñaste este libro ·'), findsNWidgets(2));
    expect(find.textContaining('Agregado a Favoritos ·'), findsOneWidget);
  });

  testWidgets('las reseñas aparecen con puntaje y opinión', (tester) async {
    LibraryActivity review(int id, String title, {String comment = ''}) =>
        LibraryActivity.review(
          book: BookPreview(
            id: id,
            title: title,
            author: 'Cortázar',
            editions: 1,
          ),
          rating: 4,
          comment: comment,
          createdAt: DateTime.now(),
        );

    await pumpActivity(tester, [
      review(1, 'Rayuela'),
      review(2, 'Bestiario', comment: 'Muy bueno'),
    ]);

    expect(find.text('Tu última reseña'), findsOneWidget);
    expect(find.text('Lo último que agregaste'), findsNothing);
    expect(find.text('“Muy bueno”'), findsOneWidget);
    // 4 estrellas en la tarjeta destacada y 4 en cada fila
    expect(find.byIcon(Icons.star_rounded), findsNWidgets(12));
    expect(find.textContaining('Reseñaste este libro ·'), findsNWidgets(3));
  });
}
