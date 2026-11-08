import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lectario_app/presentation/providers/books/book_details_provider.dart';
import 'package:lectario_app/presentation/providers/books/preview_books_provider.dart';
import 'package:lectario_app/presentation/providers/library/bookshelf_provider.dart';
import 'package:lectario_app/presentation/shared/app_toast.dart';
import 'package:lectario_app/presentation/shared/custom_bottom_navigation.dart';
import 'package:lectario_app/presentation/views/views.dart';

class HomeScreen extends ConsumerWidget {
  final int viewIndex;
  static const name = 'home-screen';

  const HomeScreen({super.key, required this.viewIndex});

  final viewRoutes = const <Widget>[
    HomeView(),
    BookshelfView(),
    ProfileView(),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Listeners generales de errores: cualquier fallo de carga de libros
    // se comunica al usuario con un toast, sin importar la vista activa
    ref.listen<PreviewBooksState>(previewBooksProvider, (previous, next) {
      if (next.error.isNotEmpty && next.error != previous?.error) {
        AppToast.error(next.error);
      }
    });

    ref.listen<BookDetailsState>(bookDetailsProvider, (previous, next) {
      if (next.error.isNotEmpty && next.error != previous?.error) {
        AppToast.error(next.error);
      }
    });

    ref.listen<BookshelfState>(bookshelfProvider, (previous, next) {
      if (next.error.isNotEmpty && next.error != previous?.error) {
        AppToast.error(next.error);
      }
    });

    return Scaffold(
      body: IndexedStack(index: viewIndex, children: viewRoutes),
      bottomNavigationBar: CustomBottomNavigation(currentIndex: viewIndex),
    );
  }
}
