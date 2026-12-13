import 'package:flutter_test/flutter_test.dart';
import 'package:lectario_app/core/either/either.dart';
import 'package:lectario_app/core/errors/error_handler.dart';
import 'package:lectario_app/core/errors/failure.dart';
import 'package:lectario_app/core/exceptions/app_exception.dart';
import 'package:lectario_app/domain/entities/book_preview.dart';
import 'package:lectario_app/domain/entities/library_activity.dart';
import 'package:lectario_app/domain/entities/library_stats.dart';
import 'package:lectario_app/domain/repositories/library/library_repository.dart';
import 'package:lectario_app/presentation/providers/library/bookshelf_provider.dart';

BookPreview book(int id) => BookPreview(id: id, title: 'T$id', author: 'A', editions: 1);

class FakeLibrary implements LibraryRepository {
  /// Libros por estatus que "tiene" el servidor
  final Map<int, List<BookPreview>> server = {1: [], 2: [], 3: []};
  Object? toggleError;
  Object? loadError;
  int loadCalls = 0;

  @override
  Result<List<BookPreview>> loadBooks({int limit = 10, int offset = 0, int status = 1}) async {
    loadCalls++;
    if (loadError != null) return Left(Failure(loadError!));
    final all = server[status]!;
    return Right(all.skip(offset).take(limit).toList());
  }

  /// Estatus real de cada libro en el "servidor" (id -> estatus)
  final Map<int, int> statusById = {};

  @override
  Result<int?> toogleBook(BookPreview preview, int status) async {
    if (toggleError != null) return Left(Failure(toggleError!));
    // Misma lógica que la API: mismo estatus quita, otro estatus mueve
    if (statusById[preview.id] == status) {
      statusById.remove(preview.id);
      return const Right(null);
    }
    statusById[preview.id] = status;
    return Right(status);
  }

  @override
  Result<int?> getBookStatus(int bookId) async => Right(statusById[bookId]);

  @override
  Result<LibraryStats> getStats() async => const Right(LibraryStats());

  @override
  Result<List<LibraryActivity>> loadRecentActivity({int limit = 20}) async => const Right([]);
}

void main() {
  late FakeLibrary repo;
  late BookshelfNotifier notifier;
  late List<String> toasts;

  setUp(() {
    repo = FakeLibrary();
    toasts = [];
    notifier = BookshelfNotifier(
      repository: repo,
      errorHandler: ErrorHandler(showToast: (message, _) => toasts.add(message)),
    );
  });

  test('paginación: última página cuando vienen menos libros que el límite', () async {
    repo.server[1] = List.generate(25, (i) => book(i));

    await notifier.loadNextPage(1);
    expect(notifier.state.wantToRead.length, 20);
    expect(notifier.state.wantToReadLastPage, isFalse);

    await notifier.loadNextPage(1);
    expect(notifier.state.wantToRead.length, 25);
    expect(notifier.state.wantToReadLastPage, isTrue);

    final calls = repo.loadCalls;
    await notifier.loadNextPage(1); // ya es la última: no pide nada
    expect(repo.loadCalls, calls);
  });

  test('doble toque en "Cargar más" no duplica la petición', () async {
    repo.server[2] = List.generate(40, (i) => book(i));

    await Future.wait([notifier.loadNextPage(2), notifier.loadNextPage(2)]);

    expect(notifier.state.favorites.length, 20);
    expect(repo.loadCalls, 1);
  });

  test('toogleBook: agrega, mueve entre secciones y quita', () async {
    final b = book(100);

    await notifier.toogleBook(b, 2); // agrega a favoritos
    expect(notifier.state.favorites.map((e) => e.id), [100]);

    await notifier.toogleBook(b, 3); // lo mueve a leídos
    expect(notifier.state.favorites, isEmpty);
    expect(notifier.state.read.map((e) => e.id), [100]);

    await notifier.toogleBook(b, 3); // mismo estatus: lo quita
    expect(notifier.state.read, isEmpty);
    expect(notifier.state.revision, 3);
  });

  test('libro que ya está en el servidor pero no en las listas cargadas: la UI sigue a la API', () async {
    // el libro 100 ya es favorito en el servidor, pero la 1.ª página aún no lo trae
    repo.statusById[100] = 2;
    expect(notifier.state.favorites, isEmpty);

    // El usuario toca "Favorito": la API lo QUITA (mismo estatus)
    await notifier.toogleBook(book(100), 2);

    // La UI no debe mostrarlo como agregado a favoritos
    expect(notifier.state.favorites, isEmpty);
    expect(repo.statusById.containsKey(100), isFalse);
  });

  test('toogleBook inserta al inicio de la lista', () async {
    await notifier.toogleBook(book(1), 1);
    await notifier.toogleBook(book(2), 1);
    expect(notifier.state.wantToRead.map((e) => e.id), [2, 1]);
  });

  test('si la API falla, la pantalla NO cambia y se informa el error', () async {
    repo.toggleError = const NetworkException();

    await notifier.toogleBook(book(100), 1);

    expect(notifier.state.wantToRead, isEmpty);
    expect(notifier.state.revision, 0);
    expect(notifier.state.error, 'No hay conexión con el servidor');
    expect(toasts, ['No hay conexión con el servidor']);
  });

  test('error de carga: se informa y no marca la sección como terminada', () async {
    repo.loadError = const ServerException();

    await notifier.loadNextPage(1);

    expect(notifier.state.error, isNotEmpty);
    expect(notifier.state.wantToReadLastPage, isFalse);
    expect(notifier.state.wantToReadPage, 0);

    // se puede reintentar
    repo.loadError = null;
    repo.server[1] = [book(1)];
    await notifier.loadNextPage(1);
    expect(notifier.state.wantToRead.length, 1);
  });

  test('refresh reinicia las listas sin duplicar libros', () async {
    repo.server[1] = [book(1), book(2)];
    await notifier.loadInitialCatalogs();
    expect(notifier.state.wantToRead.length, 2);

    await notifier.refresh();

    expect(notifier.state.wantToRead.length, 2);
  });

  test('un notifier descartado (logout) no actualiza estado ni lanza', () async {
    repo.server[1] = [book(1)];
    final future = notifier.loadNextPage(1);
    notifier.dispose();

    await expectLater(future, completes);
  });
}
