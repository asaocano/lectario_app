import 'package:lectario_app/core/errors/failure.dart';
import 'package:lectario_app/domain/entities/book.dart';
import 'package:lectario_app/domain/entities/book_category.dart';
import 'package:lectario_app/domain/entities/book_preview.dart';

abstract class BooksRepository {
  Result<List<BookPreview>> getBooksByCategory(
    BookCategory category,
    int limit,
    int offset,
  );
  Result<Book> getBookDetails(BookPreview preview);
  Result<List<BookPreview>> getBooksByQuery(String query);
}
