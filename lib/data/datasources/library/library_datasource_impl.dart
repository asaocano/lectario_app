import 'package:lectario_app/core/network/api_client.dart';
import 'package:lectario_app/domain/datasources/library/library_datasource.dart';
import 'package:lectario_app/domain/entities/book_preview.dart';
import 'package:lectario_app/domain/entities/library_activity.dart';
import 'package:lectario_app/domain/entities/library_stats.dart';

/// Biblioteca del usuario almacenada en la BD remota, a través de la API.
/// El token JWT lo agrega automáticamente el interceptor de Dio.
class LibraryDatasourceImpl implements LibraryDatasource {
  final ApiClient apiClient;

  LibraryDatasourceImpl({required this.apiClient});

  @override
  Future<int?> toogleBook(BookPreview preview, int status) async {
    // La API identifica los registros por su id, no por el id del libro
    final current = await _entries(preview.id);

    if (current.isEmpty) {
      await apiClient.post(
        'library',
        body: {
          'bookId': preview.id,
          'title': preview.title,
          'author': preview.author,
          'authorId': preview.authorId,
          'coverUrl': preview.coverUrl,
          // La API exige un año válido (o nulo) y al menos 1 edición
          'publishYear': (preview.publishYear ?? 0) > 0
              ? preview.publishYear
              : null,
          'editions': preview.editions < 1 ? 1 : preview.editions,
          'statusId': status,
        },
      );
      return status;
    }

    final entry = current.first;
    final entryId = entry['id'];

    if (entry['statusId'] == status) {
      await apiClient.delete('library/$entryId');
      return null;
    }

    await apiClient.put('library/$entryId/status', body: {'statusId': status});
    return status;
  }

  @override
  Future<int?> getBookStatus(String bookId) async {
    final current = await _entries(bookId);
    return current.isEmpty ? null : current.first['statusId'] as int;
  }

  Future<List<Map<String, dynamic>>> _entries(String bookId) async {
    final response = await apiClient.get<List<dynamic>>(
      'library/book/${Uri.encodeComponent(bookId)}',
    );
    return (response.data ?? []).cast<Map<String, dynamic>>();
  }

  @override
  Future<List<BookPreview>> loadBooks({
    int limit = 10,
    int offset = 0,
    int status = 1,
  }) async {
    final response = await apiClient.get<List<dynamic>>(
      'library',
      queryParams: {'statusId': status, 'limit': limit, 'offset': offset},
    );

    return (response.data ?? [])
        .cast<Map<String, dynamic>>()
        .map(_rowToBook)
        .toList();
  }

  @override
  Future<LibraryStats> getStats() async {
    final response = await apiClient.get<Map<String, dynamic>>('library/stats');
    final data = response.data ?? {};

    return LibraryStats(
      wantToRead: (data['want_to_read'] as num?)?.toInt() ?? 0,
      favorites: (data['favorites'] as num?)?.toInt() ?? 0,
      read: (data['read'] as num?)?.toInt() ?? 0,
    );
  }

  @override
  Future<List<LibraryActivity>> loadRecentActivity({int limit = 20}) async {
    // Sin filtro de estatus: la API devuelve todo ordenado por fecha de alta
    final response = await apiClient.get<List<dynamic>>(
      'library',
      queryParams: {'limit': limit, 'offset': 0},
    );

    return (response.data ?? []).cast<Map<String, dynamic>>().map((row) {
      final status = row['status'] as Map<String, dynamic>?;
      return LibraryActivity(
        book: _rowToBook(row),
        statusId: row['statusId'] as int,
        statusName: status?['name'] as String? ?? '',
        createdAt: DateTime.parse(row['createdAt'] as String).toLocal(),
      );
    }).toList();
  }

  BookPreview _rowToBook(Map<String, dynamic> row) {
    return BookPreview(
      id: row['bookId'] as String,
      title: row['title'] as String,
      author: row['author'] as String,
      authorId: row['authorId'] as String? ?? '',
      coverUrl: row['coverUrl'] as String?,
      publishYear: row['publishYear'] as int?,
      editions: row['editions'] as int? ?? 1,
    );
  }
}
