import 'package:lectario_app/domain/entities/book_preview.dart';

class Book {
  final BookPreview preview;
  final String? originalTitle;
  final String? description;
  final List<String> categories;

  Book({
    required this.preview,
    this.originalTitle,
    this.description,
    this.categories = const [],
  });
}
