import 'package:lectario_app/core/exceptions/error_message.dart';
import 'package:lectario_app/domain/entities/book_preview.dart';
import 'package:lectario_app/domain/repositories/library/library_repository.dart';
import 'package:lectario_app/presentation/providers/auth/auth_provider.dart';
import 'package:lectario_app/presentation/providers/library/library_repository_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart'
    show FutureProvider, Provider;
import 'package:riverpod/legacy.dart';

/// Biblioteca del usuario (Quiero leer, Favoritos, Leídos) guardada en la BD
/// remota a través de la API.
///
/// Como los datos son de cada usuario, el provider depende del estado de
/// autenticación: al cerrar o iniciar sesión se crea un notifier nuevo, así
/// nunca se muestra la biblioteca de otra cuenta. Solo carga con sesión activa.
final bookshelfProvider =
    StateNotifierProvider<BookshelfNotifier, BookshelfState>((ref) {
      final repository = ref.watch(libraryRepositoryProvider);
      final authStatus = ref.watch(authStatusProvider);

      final notifier = BookshelfNotifier(repository: repository);
      if (authStatus == AuthStatus.authenticated) {
        notifier.loadInitialCatalogs();
      }
      return notifier;
    });

/// Se incrementa cada vez que el usuario agrega, mueve o quita un libro.
/// Permite que otras pantallas (ej: perfil) recarguen sus datos solo cuando
/// la biblioteca realmente cambió.
final Provider<int> libraryRevisionProvider = Provider<int>(
  (ref) => ref.watch(bookshelfProvider).revision,
);

class BookshelfNotifier extends StateNotifier<BookshelfState> {
  final LibraryRepository repository;
  final int _limit = 20; // Tamaño de la página
  final Set<int> _loadingStatuses = {};

  BookshelfNotifier({required this.repository}) : super(BookshelfState());

  Future<void> loadInitialCatalogs() async {
    await Future.wait([loadNextPage(1), loadNextPage(2), loadNextPage(3)]);
  }

  /// Vuelve a cargar desde cero las tres secciones (pull to refresh)
  Future<void> refresh() async {
    state = BookshelfState();
    await loadInitialCatalogs();
  }

  /// Carga la siguiente página de una categoría específica (1: WantToRead, 2: Favorites, 3: Read)
  Future<void> loadNextPage(int status) async {
    // 1. Verificar si ya llegamos al final de esa lista para no hacer peticiones en vano
    if (status == 1 && state.wantToReadLastPage) return;
    if (status == 2 && state.favoritesLastPage) return;
    if (status == 3 && state.readLastPage) return;

    // 2. Determinar la página actual basándonos en el status
    int currentPage = 0;
    if (status == 1) currentPage = state.wantToReadPage;
    if (status == 2) currentPage = state.favoritesPage;
    if (status == 3) currentPage = state.readPage;

    // Evita peticiones duplicadas de la misma sección (ej: doble toque)
    if (!_loadingStatuses.add(status)) return;

    // 3. Consultar a la API con el offset correcto
    final List<BookPreview> newBooks;
    try {
      newBooks = await repository.loadBooks(
        status: status,
        limit: _limit,
        offset: currentPage * _limit,
      );
    } catch (e) {
      _loadingStatuses.remove(status);
      if (mounted) {
        state = state.copyWith(
          error: errorMessageFrom(
            e,
            fallback: 'No se pudo cargar tu biblioteca',
          ),
        );
      }
      return;
    }
    _loadingStatuses.remove(status);
    if (!mounted) return;

    // Si vinieron menos libros que el límite, significa que es la última página
    final isLastPage = newBooks.length < _limit;

    // 4. Actualizar el estado de manera atómica según la categoría
    if (status == 1) {
      state = state.copyWith(
        wantToRead: [...state.wantToRead, ...newBooks],
        wantToReadPage: currentPage + 1,
        wantToReadLastPage: isLastPage,
      );
    } else if (status == 2) {
      state = state.copyWith(
        favorites: [...state.favorites, ...newBooks],
        favoritesPage: currentPage + 1,
        favoritesLastPage: isLastPage,
      );
    } else if (status == 3) {
      state = state.copyWith(
        read: [...state.read, ...newBooks],
        readPage: currentPage + 1,
        readLastPage: isLastPage,
      );
    }
  }

  /// Agrega, mueve o quita un libro de una categoría (1: Quiero leer, 2: Favoritos, 3: Leído).
  ///
  /// Primero se confirma el cambio en la API y la UI se actualiza con el estatus
  /// que la API reporta, no con lo que las listas cargadas sugieren: un libro
  /// puede estar en la biblioteca sin estar en la primera página cargada.
  Future<void> toogleBook(BookPreview preview, int status) async {
    final int? resultingStatus;
    try {
      resultingStatus = await repository.toogleBook(preview, status);
    } catch (e) {
      if (mounted) {
        state = state.copyWith(
          error: errorMessageFrom(
            e,
            fallback: 'No se pudo actualizar tu biblioteca',
          ),
        );
      }
      return;
    }
    if (!mounted) return;

    // Se quita de todas las listas y se inserta (al inicio) donde quedó
    List<BookPreview> without(List<BookPreview> list) =>
        list.where((b) => b.id != preview.id).toList();

    final want = without(state.wantToRead);
    final favs = without(state.favorites);
    final readBooks = without(state.read);

    if (resultingStatus == 1) want.insert(0, preview);
    if (resultingStatus == 2) favs.insert(0, preview);
    if (resultingStatus == 3) readBooks.insert(0, preview);

    state = state.copyWith(
      wantToRead: want,
      favorites: favs,
      read: readBooks,
      error: '',
      revision: state.revision + 1,
    );
  }
}

class BookshelfState {
  // Datos de las categorías
  final List<BookPreview> wantToRead;
  final List<BookPreview> favorites;
  final List<BookPreview> read;

  // Paginación individual (Página actual de cada una)
  final int wantToReadPage;
  final int favoritesPage;
  final int readPage;

  // Control de fin de scroll individual
  final bool wantToReadLastPage;
  final bool favoritesLastPage;
  final bool readLastPage;

  final bool isLoading;

  /// Mensaje de error listo para mostrarse (vacío si no hay error)
  final String error;

  /// Contador de cambios hechos a la biblioteca (ver [libraryRevisionProvider])
  final int revision;

  BookshelfState({
    this.wantToRead = const [],
    this.favorites = const [],
    this.read = const [],
    this.wantToReadPage = 0,
    this.favoritesPage = 0,
    this.readPage = 0,
    this.wantToReadLastPage = false,
    this.favoritesLastPage = false,
    this.readLastPage = false,
    this.isLoading = false,
    this.error = '',
    this.revision = 0,
  });

  BookshelfState copyWith({
    List<BookPreview>? wantToRead,
    List<BookPreview>? favorites,
    List<BookPreview>? read,
    int? wantToReadPage,
    int? favoritesPage,
    int? readPage,
    bool? wantToReadLastPage,
    bool? favoritesLastPage,
    bool? readLastPage,
    bool? isLoading,
    String? error,
    int? revision,
  }) {
    return BookshelfState(
      wantToRead: wantToRead ?? this.wantToRead,
      favorites: favorites ?? this.favorites,
      read: read ?? this.read,
      wantToReadPage: wantToReadPage ?? this.wantToReadPage,
      favoritesPage: favoritesPage ?? this.favoritesPage,
      readPage: readPage ?? this.readPage,
      wantToReadLastPage: wantToReadLastPage ?? this.wantToReadLastPage,
      favoritesLastPage: favoritesLastPage ?? this.favoritesLastPage,
      readLastPage: readLastPage ?? this.readLastPage,
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
      revision: revision ?? this.revision,
    );
  }
}

/// Estatus actual de un libro según la API (`null` si no está en la biblioteca).
/// Sirve para mostrar el estado correcto aunque el libro no esté en las listas
/// cargadas (que están paginadas). Se recarga cuando cambia la biblioteca.
final bookLibraryStatusProvider = FutureProvider.autoDispose.family<int?, int>((
  ref,
  bookId,
) {
  ref.watch(authStatusProvider);
  ref.watch(libraryRevisionProvider);
  return ref.watch(libraryRepositoryProvider).getBookStatus(bookId);
});
