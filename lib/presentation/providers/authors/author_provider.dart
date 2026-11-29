import 'package:lectario_app/core/errors/error_handler.dart';
import 'package:lectario_app/core/errors/failure.dart';
import 'package:lectario_app/presentation/providers/shared/error_handler_provider.dart';
import 'package:lectario_app/domain/entities/author.dart';
import 'package:lectario_app/domain/entities/book_preview.dart';
import 'package:lectario_app/domain/repositories/authors/authors_repository.dart';
import 'package:lectario_app/presentation/providers/authors/authors_repository_provider.dart';
import 'package:riverpod/legacy.dart';

final authorsProvider = StateNotifierProvider<AuthorNotifier, AuthorState>((
  ref,
) {
  final authorRepository = ref.watch(authorsRepositoryProvider);
  return AuthorNotifier(
    repository: authorRepository,
    errorHandler: ref.watch(errorHandlerProvider),
  );
});

class AuthorNotifier extends StateNotifier<AuthorState> {
  final AuthorsRepository repository;

  final ErrorHandler errorHandler;

  AuthorNotifier({required this.repository, required this.errorHandler})
    : super(AuthorState());

  /// Carga el autor y sus libros, descartando los del autor anterior.
  Future<void> load(int? authorId) async {
    if (authorId == null) {
      state = AuthorState(isLoading: false);
      return;
    }

    state = AuthorState();
    await Future.wait([loadAuthor(authorId), loadAuthorBooks(authorId)]);
  }

  Future<void> loadAuthor(int authorId) async {
    state = state.copyWith(isLoading: true);

    final result = await repository.getAuthorById(authorId);
    if (!mounted) return;

    result.fold(
      (failure) => _fail(
        failure,
        fallback: 'No se pudo cargar la información del autor',
      ),
      (author) => state = state.copyWith(author: author, isLoading: false),
    );
  }

  Future<void> loadAuthorBooks(int authorId) async {
    final result = await repository.getBooksByAuthor(authorId);
    if (!mounted) return;

    result.fold(
      (failure) => _fail(
        failure,
        fallback: 'No se pudieron cargar más libros del autor',
        isLoading: state.isLoading,
      ),
      (books) => state = state.copyWith(authorBooks: books),
    );
  }

  void _fail(
    Failure failure, {
    required String fallback,
    bool isLoading = false,
  }) {
    state = state.copyWith(
      isLoading: isLoading,
      error: failure.messageOr(fallback),
    );
    errorHandler.report(failure, fallback: fallback);
  }

  void resetState() {
    state = AuthorState();
  }
}

class AuthorState {
  final Author? author;
  final List<BookPreview> authorBooks;
  final bool isLoading;
  final String error;

  AuthorState({
    this.author,
    this.authorBooks = const [],
    this.isLoading = true,
    this.error = "",
  });

  AuthorState copyWith({
    Author? author,
    List<BookPreview>? authorBooks,
    bool? isLoading,
    String? error,
  }) {
    return AuthorState(
      author: author ?? this.author,
      authorBooks: authorBooks ?? this.authorBooks,
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
    );
  }
}
