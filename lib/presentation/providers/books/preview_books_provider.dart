import 'package:lectario_app/core/errors/error_handler.dart';
import 'package:lectario_app/presentation/providers/shared/error_handler_provider.dart';
import 'package:lectario_app/config/constants/book_categories.dart';
import 'package:lectario_app/domain/entities/book_category.dart';
import 'package:lectario_app/domain/entities/book_preview.dart';
import 'package:lectario_app/domain/repositories/books/books_repository.dart';
import 'package:lectario_app/presentation/providers/books/books_repository_provider.dart';
import 'package:riverpod/legacy.dart';

/// Provider encargado de administrar el catálogo principal de libros.
///
/// Inicializa una instancia de [PreviewBooksNotifier] y carga
/// automáticamente las categorías configuradas en [BookCategories]
/// cuando el provider es creado.
final previewBooksProvider =
    StateNotifierProvider<PreviewBooksNotifier, PreviewBooksState>((ref) {
      final previewBooksRepository = ref.watch(booksRepositoryProvider);

      return PreviewBooksNotifier(
        repository: previewBooksRepository,
        errorHandler: ref.watch(errorHandlerProvider),
      )..loadInitialCatalogs();
    });

/// Gestiona el estado del catálogo de libros mostrado en la aplicación.
///
/// Cada categoría se almacena en una sección independiente, permitiendo
/// controlar su paginación, estado de carga y lista de libros de forma
/// individual.
class PreviewBooksNotifier extends StateNotifier<PreviewBooksState> {
  /// Repositorio utilizado para obtener los libros.
  final BooksRepository repository;

  /// Avisa al usuario cuando una petición falla.
  final ErrorHandler errorHandler;

  /// Crea un nuevo notifier inicializando una sección vacía para cada
  /// categoría definida en [BookCategories].
  PreviewBooksNotifier({required this.repository, required this.errorHandler})
    : super(
        PreviewBooksState(
          sections: BookCategories.values
              .map((category) => BookSection(category: category))
              .toList(),
        ),
      );

  /// Obtiene una nueva página de libros para la categoría indicada.
  ///
  /// El proceso:
  /// * Marca la sección como cargando.
  /// * Calcula el offset correspondiente a la página actual.
  /// * Solicita los libros al repositorio.
  /// * Agrega los resultados a la lista existente.
  /// * Incrementa el contador de página.
  ///
  /// Si ocurre un error, se almacena un mensaje listo para mostrarse
  /// en la interfaz y la sección vuelve a estado no cargando.
  Future<void> loadCategory({required BookCategory category}) async {
    final section = state.sections.firstWhere(
      (section) => section.category == category,
    );

    state = state.copyWith(
      error: '',
      sections: _updateSection(
        category,
        (s) => s.copyWith(isLoading: true, hasError: false),
      ),
    );

    const limit = 20;
    final offset = limit * section.page;

    final result = await repository.getBooksByCategory(category, limit, offset);
    if (!mounted) return;

    result.fold(
      (failure) {
        final fallback =
            'No se pudieron cargar los libros de ${category.title}';
        state = state.copyWith(
          error: failure.messageOr(fallback),
          sections: _updateSection(
            category,
            (s) => s.copyWith(isLoading: false, hasError: true),
          ),
        );
        errorHandler.report(failure, fallback: fallback);
      },
      (newBooks) => state = state.copyWith(
        sections: _updateSection(
          category,
          (s) => s.copyWith(
            books: [...s.books, ...newBooks],
            page: s.page + 1,
            isLoading: false,
          ),
        ),
      ),
    );
  }

  /// Secciones actuales aplicando [update] a la de [category].
  List<BookSection> _updateSection(
    BookCategory category,
    BookSection Function(BookSection section) update,
  ) => state.sections
      .map((s) => s.category.id == category.id ? update(s) : s)
      .toList();

  /// Vuelve a pedir las categorías cuya última carga falló.
  Future<void> retryFailed() async {
    await Future.wait(
      state.sections
          .where((section) => section.hasError)
          .map((section) => loadCategory(category: section.category)),
    );
  }

  /// Carga simultáneamente las categorías iniciales del catálogo.
  ///
  /// Utiliza [Future.wait] para ejecutar todas las solicitudes en paralelo,
  /// reduciendo el tiempo de carga inicial de la pantalla principal.
  Future<void> loadInitialCatalogs() async {
    await Future.wait(
      BookCategories.values.map((category) => loadCategory(category: category)),
    );
  }
}

/// Representa una sección del catálogo de libros.
///
/// Cada sección mantiene la información asociada a una categoría:
/// * Categoría mostrada.
/// * Libros cargados.
/// * Estado de carga.
/// * Página actual utilizada para la paginación.
class BookSection {
  /// Categoría a la que pertenece la sección.
  final BookCategory category;

  /// Libros actualmente cargados para la categoría.
  final List<BookPreview> books;

  /// Indica si la sección se encuentra realizando una petición.
  final bool isLoading;

  /// Página actual utilizada para calcular el siguiente offset.
  final int page;

  /// Indica si la última petición de la sección falló.
  final bool hasError;

  /// Crea una nueva sección del catálogo.
  const BookSection({
    required this.category,
    this.books = const [],
    this.page = 0,
    this.isLoading = true,
    this.hasError = false,
  });

  /// Devuelve una nueva instancia reemplazando únicamente las propiedades
  /// indicadas.
  BookSection copyWith({
    List<BookPreview>? books,
    int? page,
    bool? isLoading,
    bool? hasError,
  }) {
    return BookSection(
      category: category,
      books: books ?? this.books,
      page: page ?? this.page,
      isLoading: isLoading ?? this.isLoading,
      hasError: hasError ?? this.hasError,
    );
  }
}

/// Estado del catálogo principal de libros.
///
/// Contiene todas las secciones disponibles y cualquier mensaje de error
/// generado durante la carga de información.
class PreviewBooksState {
  /// Secciones mostradas en el catálogo.
  final List<BookSection> sections;

  /// Mensaje de error listo para mostrarse en la interfaz.
  final String error;

  /// Crea un nuevo estado del catálogo.
  const PreviewBooksState({required this.sections, this.error = ""});

  /// Todavía no hay nada que mostrar y se sigue esperando respuesta.
  bool get isInitialLoading =>
      sections.every((section) => section.books.isEmpty) &&
      sections.any((section) => section.isLoading);

  /// Alguna categoría no se pudo cargar.
  bool get hasFailedSections => sections.any((section) => section.hasError);

  /// Devuelve una nueva instancia reemplazando únicamente las propiedades
  /// indicadas.
  PreviewBooksState copyWith({List<BookSection>? sections, String? error}) {
    return PreviewBooksState(
      sections: sections ?? this.sections,
      error: error ?? this.error,
    );
  }
}
