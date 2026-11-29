import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lectario_app/core/exceptions/app_exception.dart';
import 'package:lectario_app/core/network/api_client.dart';
import 'package:lectario_app/data/datasources/library/library_datasource_impl.dart';
import 'package:lectario_app/domain/entities/book_preview.dart';

/// Adaptador de Dio falso: registra las peticiones y responde con lo configurado.
class FakeAdapter implements HttpClientAdapter {
  final requests = <RequestOptions>[];
  final Map<String, ({int status, Object? body})> routes = {};

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    requests.add(options);
    final route = routes['${options.method} ${options.uri.path}'];
    if (route == null) {
      return ResponseBody.fromString('{"error":"sin ruta"}', 404, headers: {Headers.contentTypeHeader: ['application/json']});
    }
    return ResponseBody.fromString(jsonEncode(route.body), route.status, headers: {Headers.contentTypeHeader: ['application/json']});
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  const base = 'http://api.test/api/v1/';
  late FakeAdapter adapter;
  late LibraryDatasourceImpl library;
  late ApiClient client;

  final book = BookPreview(
    id: 1, title: 'Libro', author: 'Autor', authorId: 2, editions: 1,
  );

  setUp(() {
    adapter = FakeAdapter();
    final dio = Dio()..httpClientAdapter = adapter;
    client = ApiClient(dio, baseUrl: base);
    library = LibraryDatasourceImpl(apiClient: client);
  });

  group('toogleBook', () {
    test('sin registro previo: POST solo con el libro y el estatus', () async {
      adapter.routes['GET /api/v1/library/book/1'] = (status: 200, body: []);
      adapter.routes['POST /api/v1/library'] = (status: 201, body: {});

      final result = await library.toogleBook(book, 2);
      expect(result, 2);

      final post = adapter.requests.last;
      expect(post.method, 'POST');
      expect(post.data, {'bookId': 1, 'statusId': 2});
    });

    test('mismo estatus: DELETE del registro', () async {
      adapter.routes['GET /api/v1/library/book/1'] = (status: 200, body: [{'id': 7, 'bookId': 1, 'statusId': 2}]);
      adapter.routes['DELETE /api/v1/library/7'] = (status: 200, body: {});

      final result = await library.toogleBook(book, 2);
      expect(result, isNull); // quedó fuera de la biblioteca

      expect(adapter.requests.last.method, 'DELETE');
      expect(adapter.requests.last.uri.path, '/api/v1/library/7');
    });

    test('otro estatus: PUT con el nuevo estatus', () async {
      adapter.routes['GET /api/v1/library/book/1'] = (status: 200, body: [{'id': 7, 'bookId': 1, 'statusId': 1}]);
      adapter.routes['PUT /api/v1/library/7/status'] = (status: 200, body: {});

      final result = await library.toogleBook(book, 3);
      expect(result, 3);

      final put = adapter.requests.last;
      expect(put.method, 'PUT');
      expect(put.data['statusId'], 3);
    });

    test('un 409 del API llega como ConflictException con su mensaje', () async {
      adapter.routes['GET /api/v1/library/book/1'] = (status: 200, body: []);
      adapter.routes['POST /api/v1/library'] = (status: 409, body: {'error': 'El libro ya se encuentra en tu biblioteca'});

      expect(
        library.toogleBook(book, 1),
        throwsA(isA<ConflictException>().having((e) => e.message, 'message', contains('ya se encuentra'))),
      );
    });
  });

  test('getBookStatus: devuelve el estatus o null', () async {
    adapter.routes['GET /api/v1/library/book/1'] = (status: 200, body: [{'id': 7, 'bookId': 1, 'statusId': 3}]);
    adapter.routes['GET /api/v1/library/book/2'] = (status: 200, body: []);

    expect(await library.getBookStatus(1), 3);
    expect(await library.getBookStatus(2), isNull);
  });

  group('loadBooks / actividad / stats', () {
    test('mapea el libro anidado de cada fila (sin autor ni portada)', () async {
      adapter.routes['GET /api/v1/library'] = (status: 200, body: [
        {'bookId': 2, 'book': {'id': 2, 'title': 'T', 'author': 'A', 'authorId': null, 'coverUrl': null, 'publishYear': null, 'editions': null}},
      ]);

      final books = await library.loadBooks(status: 1, limit: 20, offset: 0);

      expect(books.single.id, 2);
      expect(books.single.authorId, isNull);
      expect(books.single.editions, 1);
      expect(adapter.requests.single.queryParameters, {'statusId': 1, 'limit': 20, 'offset': 0});
    });

    test('actividad: usa el nombre de estatus y parsea la fecha', () async {
      adapter.routes['GET /api/v1/library'] = (status: 200, body: [
        {
          'bookId': 2, 'statusId': 2,
          'book': {'id': 2, 'title': 'T', 'author': 'A'},
          'createdAt': '2026-11-08T19:52:28.069Z',
          'status': {'id': 2, 'name': 'Favoritos', 'slug': 'favorites'},
        },
      ]);

      final activity = await library.loadRecentActivity(limit: 20);

      expect(activity.single.statusName, 'Favoritos');
      expect(activity.single.createdAt.toUtc().year, 2026);
    });

    test('stats: ausentes cuentan como 0', () async {
      adapter.routes['GET /api/v1/library/stats'] = (status: 200, body: {'favorites': 3});

      final stats = await library.getStats();

      expect((stats.favorites, stats.read, stats.wantToRead), (3, 0, 0));
    });
  });

  group('ApiClient', () {
    test('POST: los errores HTTP se convierten en AppException (antes faltaba await)', () async {
      adapter.routes['POST /api/v1/x'] = (status: 401, body: {'error': 'no'});
      expect(client.post('x'), throwsA(isA<UnauthorizedException>()));
    });

    test('400 con validaciones usa el primer msg', () async {
      adapter.routes['POST /api/v1/x'] = (status: 400, body: {'errors': [{'msg': 'Primero'}, {'msg': 'Segundo'}]});
      expect(
        client.post('x'),
        throwsA(isA<BadRequestException>().having((e) => e.message, 'message', 'Primero')),
      );
    });

    test('429 se mapea a TooManyRequestsException', () async {
      adapter.routes['GET /api/v1/x'] = (status: 429, body: {'error': 'Espera'});
      expect(client.get('x'), throwsA(isA<TooManyRequestsException>()));
    });
  });
}
