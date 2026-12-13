import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lectario_app/domain/entities/author.dart';
import 'package:lectario_app/domain/entities/book_preview.dart';
import 'package:lectario_app/presentation/providers/authors/authors_repository_provider.dart';
import 'package:lectario_app/presentation/providers/shared/error_handler_provider.dart';

/// Datos del autor de la página de autor. Es un provider por autor y se
/// descarta al salir, así que no se mezcla con el de la ficha del libro.
final authorPageProvider = FutureProvider.autoDispose.family<Author, int>((
  ref,
  authorId,
) {
  return unwrapOrReport(
    ref.watch(errorHandlerProvider),
    ref.watch(authorsRepositoryProvider).getAuthorById(authorId),
    fallback: 'No se pudo cargar la información del autor',
  );
}, retry: noRetry);

/// Hasta 20 libros del autor guardados en el catálogo, elegidos al azar. Al
/// recargar la página se obtiene otra selección.
final authorPageBooksProvider = FutureProvider.autoDispose
    .family<List<BookPreview>, int>((ref, authorId) {
      return unwrapOrReport(
        ref.watch(errorHandlerProvider),
        ref
            .watch(authorsRepositoryProvider)
            .getBooksByAuthor(authorId, random: true),
        fallback: 'No se pudieron cargar los libros del autor',
      );
    }, retry: noRetry);
