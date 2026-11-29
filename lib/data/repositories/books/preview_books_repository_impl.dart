import 'package:lectario_app/core/errors/failure.dart';
import 'package:lectario_app/domain/datasources/books/books_datasource.dart';
import 'package:lectario_app/domain/entities/book.dart';
import 'package:lectario_app/domain/entities/book_category.dart';
import 'package:lectario_app/domain/entities/book_preview.dart';
import 'package:lectario_app/domain/repositories/books/books_repository.dart';

class BooksRepositoryImpl implements BooksRepository {
  final BooksDatasource datasource;

  BooksRepositoryImpl({required this.datasource});

  @override
  Result<List<BookPreview>> getBooksByCategory(
    BookCategory category,
    int limit,
    int offset,
  ) {
    return guard(() => datasource.getBooksByCategory(category, limit, offset));
  }

  @override
  Result<Book> getBookDetails(BookPreview preview) {
    return guard(() => datasource.getBookDetails(preview));
  }

  @override
  Result<List<BookPreview>> getBooksByQuery(String query) {
    return guard(() => datasource.getBooksByQuery(query));
  }
}
