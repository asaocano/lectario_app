import 'package:lectario_app/domain/entities/book_preview.dart';

/// Un movimiento de la biblioteca: un libro que el usuario agregó a una sección.
class LibraryActivity {
  final BookPreview book;
  final String statusName;
  final int statusId;
  final DateTime createdAt;

  const LibraryActivity({
    required this.book,
    required this.statusName,
    required this.statusId,
    required this.createdAt,
  });
}
