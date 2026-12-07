import 'package:bookia_mobile/features/home/domain/entities/showcase.dart';
import 'package:bookia_mobile/features/search/data/dto/book_summary_dto.dart';
import 'package:bookia_mobile/features/search/data/mappers/book_summary_mapper.dart';
import 'package:bookia_mobile/features/search/domain/entities/book_summary.dart';

/// Items of a `{items: [...]}` body; anything else is an empty list.
List<Map<String, dynamic>> _items(Map<String, dynamic> json) =>
    (json['items'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .toList();

/// Factory (PAT-05) and Adapter (PAT-07) of the showcase bodies. Items
/// without an id are skipped instead of breaking the whole home.
abstract final class ShowcaseDto {
  static List<BookSummary> books(Map<String, dynamic> json) => [
    for (final item in _items(json))
      if (item['_id'] is String) BookSummaryDto.fromJson(item).toEntity(),
  ];

  static List<LibrarianPick> picks(Map<String, dynamic> json) => [
    for (final item in _items(json))
      if (item
          case {
            '_id': final String id,
            'note': final String note,
            'store': {
              '_id': final String storeId,
              'name': final String storeName,
            },
            'book': final Map<String, dynamic> book,
          }
          when book['_id'] is String && note.trim().isNotEmpty)
        LibrarianPick(
          id: id,
          note: note.trim(),
          price: (item['price'] as num?)?.toDouble() ?? 0,
          stock: (item['stock'] as num?)?.toInt() ?? 0,
          storeId: storeId,
          storeName: storeName,
          book: BookSummaryDto.fromJson(book).toEntity(),
        ),
  ];

  static List<TopBook> top(Map<String, dynamic> json) => [
    for (final item in _items(json))
      if (item['_id'] is String)
        TopBook(
          book: BookSummaryDto.fromJson(item).toEntity(),
          reservedCount: (item['reserved_count'] as num?)?.toInt() ?? 0,
        ),
  ];
}
