import 'package:lectario_app/core/network/api_client.dart';
import 'package:lectario_app/data/mappers/book_mapper.dart';
import 'package:lectario_app/data/mappers/book_preview_mapper.dart';
import 'package:lectario_app/domain/datasources/books/books_datasource.dart';
import 'package:lectario_app/domain/entities/book.dart';
import 'package:lectario_app/domain/entities/book_category.dart';
import 'package:lectario_app/domain/entities/book_preview.dart';

/// Catálogo de libros de la API de Lectario, que reúne las fuentes externas
/// y guarda los resultados en su propia base de datos.
///
/// Los errores llegan como `AppException` desde [ApiClient].
class BooksDatasourceImpl extends BooksDatasource {
  final ApiClient apiClient;

  BooksDatasourceImpl({required this.apiClient});

  @override
  Future<List<BookPreview>> getBooksByCategory(
    BookCategory category,
    int limit,
    int offset,
  ) async {
    final response = await apiClient.get<List<dynamic>>(
      'books/category/${category.apiValue}',
      queryParams: {'limit': limit, 'offset': offset},
    );

    return BookPreviewMapper.fromJsonList(response.data);
  }

  @override
  Future<Book> getBookDetails(BookPreview preview) async {
    final response = await apiClient.get<Map<String, dynamic>>(
      'books/${preview.id}',
    );

    return BookMapper.fromJson(response.data!);
  }

  @override
  Future<List<BookPreview>> getBooksByQuery(String query) async {
    // Si la búsqueda viene vacía, evitamos hacer una petición innecesaria a la red
    if (query.trim().isEmpty) return [];

    // La API distingue por sí sola entre texto e ISBN
    final response = await apiClient.get<List<dynamic>>(
      'books/search',
      queryParams: {'q': query.trim()},
    );

    return BookPreviewMapper.fromJsonList(response.data);
  }
}
