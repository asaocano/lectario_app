import 'package:lectario_app/core/network/api_client.dart';
import 'package:lectario_app/data/mappers/author_mapper.dart';
import 'package:lectario_app/data/mappers/book_preview_mapper.dart';
import 'package:lectario_app/domain/datasources/authors/authors_datasource.dart';
import 'package:lectario_app/domain/entities/author.dart';
import 'package:lectario_app/domain/entities/book_preview.dart';

class AuthorsDatasourceImpl implements AuthorsDatasource {
  final ApiClient apiClient;

  AuthorsDatasourceImpl({required this.apiClient});

  @override
  Future<Author> getAuthorById(int authorId) async {
    final response = await apiClient.get<Map<String, dynamic>>(
      'authors/$authorId',
    );

    return AuthorMapper.fromJson(response.data!);
  }

  @override
  Future<List<BookPreview>> getBooksByAuthor(
    int authorId, {
    bool random = false,
  }) async {
    final response = await apiClient.get<List<dynamic>>(
      'authors/$authorId/books',
      queryParams: random ? {'random': true} : null,
    );

    return BookPreviewMapper.fromJsonList(response.data);
  }
}
