import 'package:lectario_app/domain/datasources/library/library_datasource.dart';
import 'package:lectario_app/domain/entities/book_preview.dart';
import 'package:lectario_app/domain/repositories/library/library_repository.dart';

class LibraryRepositoryImpl implements LibraryRepository {
  final LibraryDatasource datasource;

  LibraryRepositoryImpl({required this.datasource});

  @override
  Future<void> toogleBook(BookPreview preview, int status) {
    return datasource.toogleBook(preview, status);
  }

  @override
  Future<List<BookPreview>> loadBooks({int limit = 10, int offset = 0, int status = 1}) {
    return datasource.loadBooks(limit: limit, offset: offset, status: status);
  }
}
