import 'package:lectario_app/domain/entities/book_preview.dart';
import 'package:lectario_app/domain/entities/library_activity.dart';
import 'package:lectario_app/domain/entities/library_stats.dart';

abstract class LibraryDatasource {
  /// Agrega, mueve o quita el libro de la biblioteca del usuario:
  /// * Sin registro previo: lo agrega con [status].
  /// * Ya estaba con ese mismo [status]: lo elimina.
  /// * Estaba con otro estatus: lo cambia a [status].
  ///
  /// Devuelve el estatus en el que quedó el libro, o `null` si quedó fuera de
  /// la biblioteca. Es la fuente de verdad: la UI no debe deducirlo.
  Future<int?> toogleBook(BookPreview preview, int status);

  /// Estatus actual del libro en la biblioteca del usuario (`null` si no está).
  Future<int?> getBookStatus(String bookId);

  /// Libros del usuario con el [status] indicado (paginados).
  Future<List<BookPreview>> loadBooks({int limit = 10, int offset = 0, int status});

  /// Cantidad de libros del usuario en cada sección.
  Future<LibraryStats> getStats();

  /// Últimos libros que el usuario agregó a su biblioteca (más reciente primero).
  Future<List<LibraryActivity>> loadRecentActivity({int limit = 20});
}
