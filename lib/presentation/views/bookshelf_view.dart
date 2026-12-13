import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lectario_app/domain/entities/book_preview.dart';
import 'package:lectario_app/domain/enums/bookshelf_status.dart';
import 'package:lectario_app/presentation/providers/library/bookshelf_provider.dart';
import 'package:lectario_app/presentation/providers/profile/profile_provider.dart';
import 'package:lectario_app/presentation/widgets/remote_image.dart';

const _booksPerShelf = 3;
const _shelfGap = 14.0;

/// Secciones de la biblioteca, en el orden en que se muestran los filtros.
enum _Shelf {
  favorites(BookshelfStatus.favorite, 'Favoritos', 'Aún no tienes favoritos'),
  wantToRead(
    BookshelfStatus.wantToRead,
    'Quiero leer',
    'No tienes libros por leer',
  ),
  read(BookshelfStatus.read, 'Leídos', 'Aún no has marcado libros como leídos');

  const _Shelf(this.status, this.label, this.emptyMessage);

  final BookshelfStatus status;
  final String label;
  final String emptyMessage;
}

/// La biblioteca del usuario como una estantería: un filtro por sección y las
/// portadas apoyadas sobre repisas.
class BookshelfView extends ConsumerStatefulWidget {
  const BookshelfView({super.key});

  @override
  ConsumerState<BookshelfView> createState() => _BookshelfViewState();
}

class _BookshelfViewState extends ConsumerState<BookshelfView> {
  _Shelf _selected = _Shelf.favorites;

  Future<void> _refresh() async {
    ref.invalidate(libraryStatsProvider);
    await ref.read(bookshelfProvider.notifier).refresh();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(bookshelfProvider);
    final stats = ref.watch(libraryStatsProvider).asData?.value;

    (List<BookPreview>, bool) contentOf(_Shelf shelf) => switch (shelf) {
      _Shelf.favorites => (state.favorites, state.favoritesLastPage),
      _Shelf.wantToRead => (state.wantToRead, state.wantToReadLastPage),
      _Shelf.read => (state.read, state.readLastPage),
    };

    // El total lo da la API; mientras llega se cuenta lo ya cargado, con un
    // "+" si quedan páginas por pedir
    String countOf(_Shelf shelf) {
      final total = switch (shelf) {
        _Shelf.favorites => stats?.favorites,
        _Shelf.wantToRead => stats?.wantToRead,
        _Shelf.read => stats?.read,
      };
      if (total != null) return '$total';
      final (books, isLastPage) = contentOf(shelf);
      return isLastPage ? '${books.length}' : '${books.length}+';
    }

    final (books, isLastPage) = contentOf(_selected);

    return Scaffold(
      appBar: AppBar(title: const Text('Mi librero')),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Row(
              spacing: 8,
              children: [
                for (final shelf in _Shelf.values)
                  _ShelfFilter(
                    shelf: shelf,
                    count: countOf(shelf),
                    selected: shelf == _selected,
                    onSelected: () => setState(() => _selected = shelf),
                  ),
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                // Cada sección recuerda su propia posición
                key: PageStorageKey(_selected),
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                children: [
                  if (books.isNotEmpty)
                    ..._shelves(books, isLastPage)
                  else if (isLastPage)
                    _EmptyShelf(message: _selected.emptyMessage)
                  else if (state.error.isNotEmpty)
                    _LoadError(onRetry: _refresh)
                  else
                    const Padding(
                      padding: EdgeInsets.only(top: 80),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Reparte los libros (y el botón de cargar más) en repisas.
  List<Widget> _shelves(List<BookPreview> books, bool isLastPage) {
    final items = <Widget>[
      for (final book in books) _ShelfBook(preview: book),
      if (!isLastPage)
        _LoadMoreSlot(
          onTap: () => ref
              .read(bookshelfProvider.notifier)
              .loadNextPage(_selected.status.value),
        ),
    ];

    return [
      for (var start = 0; start < items.length; start += _booksPerShelf)
        _ShelfRow(
          items: items.skip(start).take(_booksPerShelf).toList(),
          titles: [
            for (var i = start; i < start + _booksPerShelf; i++)
              i < books.length ? books[i].title : '',
          ],
        ),
    ];
  }
}

class _ShelfFilter extends StatelessWidget {
  final _Shelf shelf;
  final String count;
  final bool selected;
  final VoidCallback onSelected;

  const _ShelfFilter({
    required this.shelf,
    required this.count,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return ChoiceChip(
      selected: selected,
      onSelected: (_) => onSelected(),
      showCheckmark: false,
      label: Text('${shelf.label} $count'),
      labelStyle: Theme.of(context).textTheme.labelLarge?.copyWith(
        color: selected ? colors.onPrimary : colors.onSurface,
      ),
      selectedColor: colors.primary,
      backgroundColor: colors.surfaceContainer,
      side: BorderSide.none,
      shape: const StadiumBorder(),
    );
  }
}

/// Una repisa: los libros de pie, la tabla y los títulos debajo.
class _ShelfRow extends StatelessWidget {
  final List<Widget> items;
  final List<String> titles;

  const _ShelfRow({required this.items, required this.titles});

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelMedium?.copyWith(
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    );

    // Reparte el ancho en columnas iguales aunque la repisa no esté llena
    Widget columns(Widget Function(int index) child) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        spacing: _shelfGap,
        children: [
          for (var i = 0; i < _booksPerShelf; i++) Expanded(child: child(i)),
        ],
      ),
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 22),
      child: Column(
        children: [
          columns((i) => i < items.length ? items[i] : const SizedBox.shrink()),
          const _ShelfBoard(),
          const SizedBox(height: 6),
          columns(
            (i) => ExcludeSemantics(
              child: Text(
                titles[i],
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: style,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// La tabla de madera sobre la que se apoyan los libros.
class _ShelfBoard extends StatelessWidget {
  const _ShelfBoard();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      height: 10,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(3),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: isDark
              ? const [Color(0xFF8A6A45), Color(0xFF5A432B)]
              : const [Color(0xFFD3A873), Color(0xFFAA7C4A)],
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.5 : 0.18),
            blurRadius: 8,
            offset: const Offset(0, 5),
          ),
        ],
      ),
    );
  }
}

class _ShelfBook extends StatelessWidget {
  final BookPreview preview;

  const _ShelfBook({required this.preview});

  @override
  Widget build(BuildContext context) {
    const radius = BorderRadius.vertical(top: Radius.circular(5));

    return Semantics(
      button: true,
      label: '${preview.title}, ${preview.author}',
      child: GestureDetector(
        onTap: () => context.push('/home/0/book/', extra: preview),
        child: AspectRatio(
          aspectRatio: 2 / 3,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: radius,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.25),
                  blurRadius: 6,
                  offset: const Offset(3, 0),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: radius,
              child: RemoteImage(
                preview.coverUrl,
                width: double.infinity,
                height: double.infinity,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Hueco al final de la repisa para pedir la siguiente página.
class _LoadMoreSlot extends StatelessWidget {
  final VoidCallback onTap;

  const _LoadMoreSlot({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return AspectRatio(
      aspectRatio: 2 / 3,
      child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          padding: EdgeInsets.zero,
          side: BorderSide(color: colors.outlineVariant, width: 1.5),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
        ),
        child: const Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 6,
          children: [
            Icon(Icons.add_rounded, size: 28),
            Text('Cargar\nmás', textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

class _EmptyShelf extends StatelessWidget {
  final String message;

  const _EmptyShelf({required this.message});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 64),
        Icon(
          Icons.auto_stories_outlined,
          size: 48,
          color: Theme.of(context).colorScheme.outline,
        ),
        const SizedBox(height: 12),
        const _ShelfBoard(),
        const SizedBox(height: 20),
        Text(
          message,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: () => context.go('/home/1'),
          child: const Text('Descubrir libros'),
        ),
      ],
    );
  }
}

class _LoadError extends StatelessWidget {
  final VoidCallback onRetry;

  const _LoadError({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 80),
      child: Column(
        spacing: 16,
        children: [
          const Text('No se pudo cargar tu biblioteca'),
          FilledButton(onPressed: onRetry, child: const Text('Reintentar')),
        ],
      ),
    );
  }
}
