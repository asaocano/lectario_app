import 'package:lectario_app/core/errors/failure.dart';
import 'package:lectario_app/domain/entities/author.dart';
import 'package:lectario_app/domain/entities/book_preview.dart';

abstract class AuthorsRepository {
  Result<Author> getAuthorById(int authorId);
  Result<List<BookPreview>> getBooksByAuthor(int authorId);
}
