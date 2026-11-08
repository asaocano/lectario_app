import 'dart:async';

import 'package:animate_do/animate_do.dart';
import 'package:flutter/material.dart';
import 'package:lectario_app/core/exceptions/app_exception.dart';
import 'package:lectario_app/domain/entities/book_preview.dart';
import 'package:lectario_app/presentation/screens/barcode_scanner_screen.dart';

typedef SearchBooksCallback = Future<List<BookPreview>> Function(String query);

class SearchBookDelegate extends SearchDelegate<BookPreview?> {
  String _lastSavedQuery = '';
  final SearchBooksCallback searchBooks;
  List<BookPreview> initialBooks;
  StreamController<List<BookPreview>> debouncedBooks =
      StreamController.broadcast();
  StreamController<bool> isLoadingStream = StreamController.broadcast();
  Timer? _debounceTimer;
  bool _isLoading = false;

  SearchBookDelegate({required this.searchBooks, required this.initialBooks});

  /// Cierra cualquier timer que no se haya terminado aún
  void _clearStreams() {
    _debounceTimer?.cancel();
    debouncedBooks.close();
    isLoadingStream.close();
  }

  /// Función que controlará los cambios de la query (texto) que ingrese el usuario
  void _onQueryChanged(String query) {
    _isLoading = true;
    isLoadingStream.add(true);
    if (_debounceTimer?.isActive ?? false) {
      _debounceTimer!.cancel();
    }

    _debounceTimer = Timer(const Duration(milliseconds: 500), () async {
      try {
        final books = await searchBooks(query);
        if (debouncedBooks.isClosed || isLoadingStream.isClosed) return;
        _isLoading = false;
        debouncedBooks.add(books);
        initialBooks = books;
      } catch (e) {
        if (debouncedBooks.isClosed || isLoadingStream.isClosed) return;
        _isLoading = false;
        debouncedBooks.addError(e);
      }
      if (!isLoadingStream.isClosed) isLoadingStream.add(false);
    });
  }

  @override
  void close(BuildContext context, BookPreview? result) {
    // Si la búsqueda no estaba vacía al momento de cerrar,
    // guardamos el texto actual para que se mantenga la próxima vez.
    if (query.isNotEmpty) {
      _lastSavedQuery = query;
    }
    super.close(context, result);
  }

  Widget _buildResultsAndSuggestions() {
    return StreamBuilder(
      initialData: initialBooks,
      stream: debouncedBooks.stream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(
            child: FadeIn(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Image.asset('assets/loaders/book.gif', height: 120),
                  const SizedBox(height: 12),
                  const Text('Buscando libros...'),
                ],
              ),
            ),
          );
        }

        if (snapshot.hasError) {
          final isNetworkError = snapshot.error is NetworkException;
          return Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    isNetworkError
                        ? Icons.wifi_off_rounded
                        : Icons.error_outline,
                    color: Theme.of(context).colorScheme.error,
                    size: 48,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    isNetworkError
                        ? 'Sin conexión. Revisa tu internet e intenta de nuevo'
                        : 'Ocurrió un error al buscar. Intenta de nuevo',
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          );
        }

        final books = snapshot.data ?? [];

        // Se muestra solo cuando ya terminó la búsqueda del texto actual.
        // (El StreamBuilder nunca llega a `done` porque el stream no se cierra,
        // por eso se usa _isLoading en lugar de connectionState)
        if (books.isEmpty && query.trim().isNotEmpty && !_isLoading) {
          return const _NoResults();
        }

        return ListView.builder(
          itemCount: books.length,
          itemBuilder: (context, index) {
            final book = books[index];

            return _Book(
              preview: book,
              onBookSelected: (context, book) {
                _clearStreams();
                close(context, book);
              },
            );
          },
        );
      },
    );
  }

  @override
  String? get searchFieldLabel => "Escanear ISBN o buscar";

  /// Muestra acciones que tendrá la pantalla de búsqueda
  @override
  List<Widget>? buildActions(BuildContext context) {
    return [
      StreamBuilder(
        initialData: false,
        stream: isLoadingStream.stream,
        builder: (context, snapshot) {
          final isLoading = snapshot.data ?? false;

          if (isLoading) {
            return SpinPerfect(
              infinite: true,
              spins: 20,
              duration: const Duration(seconds: 5),
              child: IconButton(
                onPressed: () => query = '',
                icon: const Icon(Icons.refresh_rounded),
              ),
            );
          }

          return Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // 1. Botón de la Cámara: SIEMPRE VISIBLE
              IconButton(
                icon: const Icon(Icons.camera_alt_outlined),
                onPressed: () async {
                  // 1. Abrir la pantalla del escáner y esperar el resultado
                  final String? scannedIsbn = await Navigator.push<String>(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const BarcodeScannerScreen(),
                    ),
                  );

                  // 2. Si se escaneó un ISBN válido, se asigna al 'query' de la búsqueda
                  if (scannedIsbn != null && scannedIsbn.isNotEmpty) {
                    query =
                        scannedIsbn; // Al reasignar query, 'buildSuggestions' disparará el debounce automáticamente
                  }
                },
              ),

              // 2. Botón para Limpiar Texto: Solo visible si hay texto en el input
              if (query.isNotEmpty)
                FadeIn(
                  duration: const Duration(milliseconds: 200),
                  child: IconButton(
                    onPressed: () {
                      query = ''; // Limpia el texto en pantalla
                      _lastSavedQuery =
                          ''; // Resetea también la búsqueda guardada
                      showSuggestions(
                        context,
                      ); // Fuerza a la UI a refrescarse como limpia
                    },
                    icon: const Icon(Icons.clear_rounded),
                  ),
                ),
            ],
          );
        },
      ),
    ];
  }

  @override
  Widget? buildLeading(BuildContext context) {
    return IconButton(
      onPressed: () {
        _clearStreams();
        close(context, null);
      },
      icon: const Icon(Icons.arrow_back_ios_new),
    );
  }

  @override
  Widget buildResults(BuildContext context) {
    _lastSavedQuery = query; // Actualizamos el último texto buscado
    return _buildResultsAndSuggestions();
  }

  @override
  Widget buildSuggestions(BuildContext context) {
    if (query.isEmpty && _lastSavedQuery.isNotEmpty) {
      query = _lastSavedQuery;
    }
    _onQueryChanged(query);
    return _buildResultsAndSuggestions();
  }
}

class _NoResults extends StatelessWidget {
  const _NoResults();

  @override
  Widget build(BuildContext context) {
    final textStyles = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: FadeIn(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.search_off_rounded, size: 64, color: colors.outline),
              const SizedBox(height: 12),
              Text(
                'La búsqueda no generó resultados',
                textAlign: TextAlign.center,
                style: textStyles.titleMedium,
              ),
              const SizedBox(height: 4),
              Text(
                'Revisa el título o el ISBN e intenta de nuevo',
                textAlign: TextAlign.center,
                style: textStyles.bodyMedium?.copyWith(color: colors.outline),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Book extends StatelessWidget {
  final BookPreview preview;
  final Function onBookSelected;
  final String cover =
      "https://upload.wikimedia.org/wikipedia/commons/thumb/6/65/No-Image-Placeholder.svg/1920px-No-Image-Placeholder.svg.png";

  const _Book({required this.preview, required this.onBookSelected});

  @override
  Widget build(BuildContext context) {
    final textStyles = Theme.of(context).textTheme;
    final size = MediaQuery.of(context).size;

    return GestureDetector(
      onTap: () {
        onBookSelected(context, preview);
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        child: Row(
          children: [
            SizedBox(
              width: size.width * 0.2,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: FadeInImage(
                  fit: BoxFit.cover,
                  height: 120,
                  fadeOutDuration: const Duration(milliseconds: 100),
                  fadeInDuration: const Duration(milliseconds: 200),
                  placeholder: const AssetImage('assets/loaders/book.gif'),
                  image: NetworkImage(preview.coverUrl ?? cover),
                ),
              ),
            ),
            const SizedBox(width: 10),
            SizedBox(
              width: size.width * 0.7,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [Text(preview.title, style: textStyles.titleMedium)],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
