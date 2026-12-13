import 'package:lectario_app/domain/entities/book_category.dart';

abstract final class BookCategories {
  const BookCategories._();

  static const scienceFiction = BookCategory(
    id: 'science-fiction',
    title: 'Ciencia ficción',
    apiValue: 'science_fiction',
  );

  static const fantasy = BookCategory(
    id: 'fantasy',
    title: 'Fantasía',
    apiValue: 'fantasy',
  );

  static const mystery = BookCategory(
    id: 'mystery',
    title: 'Misterio',
    apiValue: 'mystery',
  );

  static const horror = BookCategory(
    id: 'horror',
    title: 'Terror',
    apiValue: 'horror',
  );

  static const romance = BookCategory(
    id: 'romance',
    title: 'Romance',
    apiValue: 'romance',
  );

  static final List<BookCategory> values = [
    scienceFiction,
    fantasy,
    mystery,
    horror,
    romance,
  ];

  static BookCategory? fromId(String id) {
    try {
      return values.firstWhere((category) => category.id == id);
    } catch (_) {
      return null;
    }
  }
}
