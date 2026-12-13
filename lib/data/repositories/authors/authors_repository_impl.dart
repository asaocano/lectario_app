import 'package:lectario_app/core/errors/failure.dart';
import 'package:lectario_app/data/datasources/authors/authors_datasource_impl.dart';
import 'package:lectario_app/domain/entities/author.dart';
import 'package:lectario_app/domain/entities/book_preview.dart';
import 'package:lectario_app/domain/repositories/authors/authors_repository.dart';

class AuthorsRepositoryImpl implements AuthorsRepository {
  final AuthorsDatasourceImpl datasource;

  AuthorsRepositoryImpl({required this.datasource});

  @override
  Result<Author> getAuthorById(int authorId) {
    return guard(() => datasource.getAuthorById(authorId));
  }

  @override
  Result<List<BookPreview>> getBooksByAuthor(
    int authorId, {
    bool random = false,
  }) {
    return guard(() => datasource.getBooksByAuthor(authorId, random: random));
  }
}
