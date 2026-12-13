import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lectario_app/config/theme/app_theme.dart';
import 'package:lectario_app/domain/entities/book_preview.dart';
import 'package:lectario_app/presentation/providers/books/preview_books_provider.dart';
import 'package:lectario_app/presentation/shared/custom_appbar.dart';
import 'package:lectario_app/presentation/widgets/book_horizontal_listview.dart';
import 'package:lectario_app/presentation/widgets/remote_image.dart';

/// Catálogo de libros y sugerencias para encontrar nuevas lecturas.
class DiscoverView extends ConsumerWidget {
  const DiscoverView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final booksState = ref.watch(previewBooksProvider);
    final theme = Theme.of(context);

    // Se muestra el catálogo en cuanto llega la primera categoría
    if (booksState.isInitialLoading) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(
              strokeWidth: 2.5,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(height: 16),
            Text(
              "Cargando catálogo...",
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.textTheme.bodyMedium?.color?.withValues(
                  alpha: 0.7,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final activeSections = booksState.sections
        .where((section) => section.books.isNotEmpty)
        .toList();
    void retry() => ref.read(previewBooksProvider.notifier).retryFailed();

    // El primer libro con portada se destaca arriba. Cada libro aparece una
    // sola vez: se queda en la primera categoría que lo trae.
    final candidates = activeSections.expand((section) => section.books);
    final featured =
        candidates.where((book) => book.coverUrl != null).firstOrNull ??
        candidates.firstOrNull;
    final featuredSection = activeSections
        .where((section) => section.books.contains(featured))
        .firstOrNull;
    final shown = <int>{?featured?.id};
    final rows = [
      for (final section in activeSections)
        (
          section: section,
          books: section.books.where((book) => shown.add(book.id)).toList(),
        ),
    ];

    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        SliverAppBar(
          floating: true,
          elevation: 0,
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          flexibleSpace: FlexibleSpaceBar(
            title: const CustomAppbar(title: 'Descubre'),
            titlePadding: EdgeInsets.zero,
          ),
        ),
        if (activeSections.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: _CatalogNotice(
              text: booksState.hasFailedSections
                  ? 'No se pudo cargar el catálogo'
                  : 'No hay libros para mostrar por ahora',
              onRetry: booksState.hasFailedSections ? retry : null,
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.only(bottom: 24),
            sliver: SliverList.list(
              children: [
                if (featured != null && featuredSection != null)
                  _FeaturedBook(
                    book: featured,
                    category: featuredSection.category.title,
                  ),
                for (final (:section, :books) in rows)
                  if (books.isNotEmpty)
                    BookHorizontalListview(
                      // Evita que una fila herede el scroll de otra al reintentar
                      key: ValueKey(section.category.id),
                      title: section.category.title,
                      books: books,
                      loadCategory: () {
                        if (!section.isLoading) {
                          ref
                              .read(previewBooksProvider.notifier)
                              .loadCategory(category: section.category);
                        }
                      },
                    ),
                if (booksState.hasFailedSections)
                  _CatalogNotice(
                    text: 'Algunas categorías no se pudieron cargar',
                    onRetry: retry,
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Un libro en grande sobre su propia portada desenfocada.
class _FeaturedBook extends StatelessWidget {
  final BookPreview book;
  final String category;

  const _FeaturedBook({required this.book, required this.category});

  @override
  Widget build(BuildContext context) {
    final textStyles = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: SizedBox(
          height: 210,
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Color de fondo por si la portada no carga
              const ColoredBox(color: AppTheme.ink),
              ImageFiltered(
                imageFilter: ImageFilter.blur(
                  sigmaX: 18,
                  sigmaY: 18,
                  tileMode: TileMode.clamp,
                ),
                child: RemoteImage(book.coverUrl, loading: const SizedBox()),
              ),
              // Oscurece el fondo para que el texto blanco siempre se lea
              ColoredBox(color: Colors.black.withValues(alpha: 0.55)),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    AspectRatio(
                      aspectRatio: 2 / 3,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: RemoteImage(book.coverUrl),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Destacado en $category',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textStyles.labelMedium?.copyWith(
                              color: AppTheme.amber,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            book.title,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: textStyles.titleLarge?.copyWith(
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            book.author,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textStyles.bodyMedium?.copyWith(
                              color: Colors.white.withValues(alpha: 0.85),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Material(
                type: MaterialType.transparency,
                child: InkWell(
                  onTap: () => context.push('/home/0/book/', extra: book),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Aviso del catálogo, con opción de reintentar cuando algo falló.
class _CatalogNotice extends StatelessWidget {
  final String text;
  final VoidCallback? onRetry;

  const _CatalogNotice({required this.text, this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(text, textAlign: TextAlign.center),
          if (onRetry != null) ...[
            const SizedBox(height: 16),
            FilledButton(onPressed: onRetry, child: const Text('Reintentar')),
          ],
        ],
      ),
    );
  }
}
