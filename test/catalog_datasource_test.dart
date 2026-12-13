import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lectario_app/config/constants/book_categories.dart';
import 'package:lectario_app/core/network/api_client.dart';
import 'package:lectario_app/data/datasources/authors/authors_datasource_impl.dart';
import 'package:lectario_app/data/datasources/books/books_datasource_impl.dart';
import 'package:lectario_app/domain/entities/book_preview.dart';

class FakeAdapter implements HttpClientAdapter {
  final requests = <RequestOptions>[];
  final Map<String, Object?> routes = {};

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    requests.add(options);
    return ResponseBody.fromString(
      jsonEncode(routes[options.uri.path]),
      routes.containsKey(options.uri.path) ? 200 : 404,
      headers: {Headers.contentTypeHeader: ['application/json']},
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late FakeAdapter adapter;
  late BooksDatasourceImpl books;
  late AuthorsDatasourceImpl authors;

  const preview = {'id': 7, 'title': 'El resplandor', 'author': 'Stephen King', 'authorId': 2, 'coverUrl': null, 'publishYear': null, 'editions': 98};

  setUp(() {
    adapter = FakeAdapter();
    final client = ApiClient(Dio()..httpClientAdapter = adapter, baseUrl: 'http://api.test/api/v1/');
    books = BooksDatasourceImpl(apiClient: client);
    authors = AuthorsDatasourceImpl(apiClient: client);
  });

  test('categoría: usa el identificador y la paginación', () async {
    adapter.routes['/api/v1/books/category/horror'] = [preview];

    final result = await books.getBooksByCategory(BookCategories.horror, 20, 40);

    expect(result.single.id, 7);
    expect(result.single.publishYear, isNull);
    expect(adapter.requests.single.queryParameters, {'limit': 20, 'offset': 40});
  });

  test('detalle: sinopsis, origen y categorías', () async {
    adapter.routes['/api/v1/books/7'] = {
      ...preview,
      'originalTitle': 'The Shining',
      'description': 'Sinopsis',
      'descriptionSource': 'google_books',
      'categories': ['Terror'],
    };

    final book = await books.getBookDetails(BookPreview(id: 7, title: 't', author: 'a', editions: 1));

    expect(book.preview.title, 'El resplandor');
    expect(book.categories, ['Terror']);
  });

  test('búsqueda vacía no llama a la API', () async {
    expect(await books.getBooksByQuery('  '), isEmpty);
    expect(adapter.requests, isEmpty);
  });

  test('autor con campos nulos', () async {
    adapter.routes['/api/v1/authors/2'] = {'id': 2, 'name': 'Stephen King', 'fullName': null, 'photoUrl': null};

    final author = await authors.getAuthorById(2);

    expect(author.fullName, '');
    expect(author.photoUrl, isNull);
  });
}
