import 'package:lectario_app/core/errors/failure.dart';
import 'package:lectario_app/domain/entities/author.dart';
import 'package:lectario_app/domain/entities/book_preview.dart';

abstract class AuthorsRepository {
  Result<Author> getAuthorById(int authorId);

  /// Con [random], una selección distinta de los libros guardados del autor
  /// en lugar de los de más ediciones.
  Result<List<BookPreview>> getBooksByAuthor(
    int authorId, {
    bool random = false,
  });
}
