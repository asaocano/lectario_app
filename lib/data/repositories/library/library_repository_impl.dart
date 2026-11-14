import 'package:lectario_app/domain/datasources/library/library_datasource.dart';
import 'package:lectario_app/domain/entities/book_preview.dart';
import 'package:lectario_app/domain/entities/library_activity.dart';
import 'package:lectario_app/domain/entities/library_stats.dart';
import 'package:lectario_app/domain/repositories/library/library_repository.dart';

class LibraryRepositoryImpl implements LibraryRepository {
  final LibraryDatasource datasource;

  LibraryRepositoryImpl({required this.datasource});

  @override
  Future<int?> toogleBook(BookPreview preview, int status) {
    return datasource.toogleBook(preview, status);
  }

  @override
  Future<List<BookPreview>> loadBooks({int limit = 10, int offset = 0, int status = 1}) {
    return datasource.loadBooks(limit: limit, offset: offset, status: status);
  }

  @override
  Future<int?> getBookStatus(String bookId) => datasource.getBookStatus(bookId);

  @override
  Future<LibraryStats> getStats() => datasource.getStats();

  @override
  Future<List<LibraryActivity>> loadRecentActivity({int limit = 20}) {
    return datasource.loadRecentActivity(limit: limit);
  }
}
