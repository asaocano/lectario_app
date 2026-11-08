import 'package:lectario_app/domain/entities/book_preview.dart';

abstract class LibraryDatasource {
  /// Agrega, mueve o quita el libro de la biblioteca del usuario:
  /// * Sin registro previo: lo agrega con [status].
  /// * Ya estaba con ese mismo [status]: lo elimina.
  /// * Estaba con otro estatus: lo cambia a [status].
  Future<void> toogleBook(BookPreview preview, int status);

  /// Libros del usuario con el [status] indicado (paginados).
  Future<List<BookPreview>> loadBooks({int limit = 10, int offset = 0, int status});
}
