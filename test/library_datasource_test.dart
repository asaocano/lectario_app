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
    id: 'OL1W', title: 'Libro', author: 'Autor', authorId: 'OL1A',
    editions: 0, coverUrl: null, publishYear: 0,
  );

  setUp(() {
    adapter = FakeAdapter();
    final dio = Dio()..httpClientAdapter = adapter;
    client = ApiClient(dio, baseUrl: base);
    library = LibraryDatasourceImpl(apiClient: client);
  });

  group('toogleBook', () {
    test('sin registro previo: POST con editions>=1 y publishYear nulo', () async {
      adapter.routes['GET /api/v1/library/book/OL1W'] = (status: 200, body: []);
      adapter.routes['POST /api/v1/library'] = (status: 201, body: {});

      final result = await library.toogleBook(book, 2);
      expect(result, 2);

      final post = adapter.requests.last;
      expect(post.method, 'POST');
      expect(post.data['statusId'], 2);
      expect(post.data['editions'], 1);
      expect(post.data['publishYear'], isNull);
    });

    test('mismo estatus: DELETE del registro', () async {
      adapter.routes['GET /api/v1/library/book/OL1W'] = (status: 200, body: [{'id': 7, 'bookId': 'OL1W', 'statusId': 2}]);
      adapter.routes['DELETE /api/v1/library/7'] = (status: 200, body: {});

      final result = await library.toogleBook(book, 2);
      expect(result, isNull); // quedó fuera de la biblioteca

      expect(adapter.requests.last.method, 'DELETE');
      expect(adapter.requests.last.uri.path, '/api/v1/library/7');
    });

    test('otro estatus: PUT con el nuevo estatus', () async {
      adapter.routes['GET /api/v1/library/book/OL1W'] = (status: 200, body: [{'id': 7, 'bookId': 'OL1W', 'statusId': 1}]);
      adapter.routes['PUT /api/v1/library/7/status'] = (status: 200, body: {});

      final result = await library.toogleBook(book, 3);
      expect(result, 3);

      final put = adapter.requests.last;
      expect(put.method, 'PUT');
      expect(put.data['statusId'], 3);
    });

    test('codifica ids con caracteres especiales', () async {
      adapter.routes['GET /api/v1/library/book/OL4W%2Fx%3Fy'] = (status: 200, body: []);
      adapter.routes['POST /api/v1/library'] = (status: 201, body: {});
      final weird = BookPreview(id: 'OL4W/x?y', title: 't', author: 'a', authorId: '', editions: 1);

      await library.toogleBook(weird, 1);

      expect(adapter.requests.first.uri.toString(), contains('OL4W%2Fx%3Fy'));
    });

    test('un 409 del API llega como ConflictException con su mensaje', () async {
      adapter.routes['GET /api/v1/library/book/OL1W'] = (status: 200, body: []);
      adapter.routes['POST /api/v1/library'] = (status: 409, body: {'error': 'El libro ya se encuentra en tu biblioteca'});

      expect(
        library.toogleBook(book, 1),
        throwsA(isA<ConflictException>().having((e) => e.message, 'message', contains('ya se encuentra'))),
      );
    });
  });

  test('getBookStatus: devuelve el estatus o null', () async {
    adapter.routes['GET /api/v1/library/book/OL1W'] = (status: 200, body: [{'id': 7, 'bookId': 'OL1W', 'statusId': 3}]);
    adapter.routes['GET /api/v1/library/book/OL2W'] = (status: 200, body: []);

    expect(await library.getBookStatus('OL1W'), 3);
    expect(await library.getBookStatus('OL2W'), isNull);
  });

  group('loadBooks / actividad / stats', () {
    test('mapea filas a BookPreview (authorId nulo -> vacío)', () async {
      adapter.routes['GET /api/v1/library'] = (status: 200, body: [
        {'bookId': 'OL2W', 'title': 'T', 'author': 'A', 'authorId': null, 'coverUrl': null, 'publishYear': null, 'editions': null},
      ]);

      final books = await library.loadBooks(status: 1, limit: 20, offset: 0);

      expect(books.single.id, 'OL2W');
      expect(books.single.authorId, '');
      expect(books.single.editions, 1);
      expect(adapter.requests.single.queryParameters, {'statusId': 1, 'limit': 20, 'offset': 0});
    });

    test('actividad: usa el nombre de estatus y parsea la fecha', () async {
      adapter.routes['GET /api/v1/library'] = (status: 200, body: [
        {
          'bookId': 'OL2W', 'title': 'T', 'author': 'A', 'statusId': 2,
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
