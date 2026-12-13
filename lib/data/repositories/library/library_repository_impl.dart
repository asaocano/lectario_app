import 'package:lectario_app/core/errors/failure.dart';
import 'package:lectario_app/domain/datasources/library/library_datasource.dart';
import 'package:lectario_app/domain/entities/book_preview.dart';
import 'package:lectario_app/domain/entities/library_activity.dart';
import 'package:lectario_app/domain/entities/library_stats.dart';
import 'package:lectario_app/domain/repositories/library/library_repository.dart';

class LibraryRepositoryImpl implements LibraryRepository {
  final LibraryDatasource datasource;

  LibraryRepositoryImpl({required this.datasource});

  @override
  Result<int?> toogleBook(BookPreview preview, int status) {
    return guard(() => datasource.toogleBook(preview, status));
  }

  @override
  Result<List<BookPreview>> loadBooks({
    int limit = 10,
    int offset = 0,
    int status = 1,
  }) {
    return guard(
      () => datasource.loadBooks(limit: limit, offset: offset, status: status),
    );
  }

  @override
  Result<int?> getBookStatus(int bookId) =>
      guard(() => datasource.getBookStatus(bookId));

  @override
  Result<LibraryStats> getStats() => guard(() => datasource.getStats());

  @override
  Result<List<LibraryActivity>> loadRecentActivity({int limit = 20}) {
    return guard(() => datasource.loadRecentActivity(limit: limit));
  }
}
