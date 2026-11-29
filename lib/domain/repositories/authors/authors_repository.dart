import 'package:lectario_app/domain/entities/author.dart';
import 'package:lectario_app/domain/entities/book_preview.dart';

abstract class AuthorsRepository {
  Future<Author> getAuthorById(int authorId);
  Future<List<BookPreview>> getBooksByAuthor(int authorId);
}