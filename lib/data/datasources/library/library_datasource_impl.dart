import 'package:lectario_app/core/network/api_client.dart';
import 'package:lectario_app/domain/datasources/library/library_datasource.dart';
import 'package:lectario_app/domain/entities/book_preview.dart';

/// Biblioteca del usuario almacenada en la BD remota, a través de la API.
/// El token JWT lo agrega automáticamente el interceptor de Dio.
class LibraryDatasourceImpl implements LibraryDatasource {
  final ApiClient apiClient;

  LibraryDatasourceImpl({required this.apiClient});

  @override
  Future<void> toogleBook(BookPreview preview, int status) async {
    // La API identifica los registros por su id, no por el id del libro
    final entries = await apiClient.get<List<dynamic>>(
      'library/book/${Uri.encodeComponent(preview.id)}',
    );
    final current = (entries.data ?? []).cast<Map<String, dynamic>>();

    if (current.isEmpty) {
      await apiClient.post(
        'library',
        body: {
          'bookId': preview.id,
          'title': preview.title,
          'author': preview.author,
          'authorId': preview.authorId,
          'coverUrl': preview.coverUrl,
          'publishYear': preview.publishYear,
          'editions': preview.editions,
          'statusId': status,
        },
      );
      return;
    }

    final entry = current.first;
    final entryId = entry['id'];

    if (entry['statusId'] == status) {
      await apiClient.delete('library/$entryId');
    } else {
      await apiClient.put('library/$entryId/status', body: {'statusId': status});
    }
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

    return (response.data ?? []).cast<Map<String, dynamic>>().map((row) {
      return BookPreview(
        id: row['bookId'] as String,
        title: row['title'] as String,
        author: row['author'] as String,
        authorId: row['authorId'] as String? ?? '',
        coverUrl: row['coverUrl'] as String?,
        publishYear: row['publishYear'] as int?,
        editions: row['editions'] as int? ?? 1,
      );
    }).toList();
  }
}
