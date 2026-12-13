import 'package:lectario_app/core/either/either.dart';
import 'package:lectario_app/core/errors/error_handler.dart';
import 'package:lectario_app/core/errors/failure.dart';
import 'package:lectario_app/presentation/providers/shared/error_handler_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lectario_app/domain/entities/book_preview.dart';
import 'package:lectario_app/presentation/providers/books/books_repository_provider.dart';
import 'package:riverpod/legacy.dart';

final searchQueryProvider = StateProvider<String>((ref) => '');

final searchedBooksProvider =
    StateNotifierProvider<SearchBooksNotifier, List<BookPreview>>((ref) {
      final bookRepository = ref.read(booksRepositoryProvider);
      return SearchBooksNotifier(
        searchBooks: bookRepository.getBooksByQuery,
        errorHandler: ref.read(errorHandlerProvider),
        ref: ref,
      );
    });

typedef SearchBooksCallback = Result<List<BookPreview>> Function(String query);

class SearchBooksNotifier extends StateNotifier<List<BookPreview>> {
  final SearchBooksCallback searchBooks;
  final ErrorHandler errorHandler;
  final Ref ref;

  SearchBooksNotifier({
    required this.searchBooks,
    required this.errorHandler,
    required this.ref,
  }) : super([]);

  Result<List<BookPreview>> searchBooksByQuery(String query) async {
    if (query.isEmpty) {
      ref.read(searchQueryProvider.notifier).update((state) => "");
      state = [];
      return const Right([]);
    }

    final result = await searchBooks(query);

    result.fold(
      (failure) => errorHandler.report(
        failure,
        fallback: 'No se pudo completar la búsqueda',
      ),
      (books) {
        ref.read(searchQueryProvider.notifier).update((state) => query);
        state = books;
      },
    );
    return result;
  }
}
