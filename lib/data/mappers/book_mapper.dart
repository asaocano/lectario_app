import 'package:lectario_app/data/mappers/book_preview_mapper.dart';
import 'package:lectario_app/domain/entities/book.dart';

class BookMapper {
  static Book fromJson(Map<String, dynamic> json) => Book(
    preview: BookPreviewMapper.fromJson(json),
    originalTitle: json['originalTitle'] as String?,
    description: json['description'] as String?,
    categories: List<String>.from(json['categories'] ?? const []),
  );
}
