import 'package:bookia_mobile/features/search/domain/entities/book_summary.dart';

/// Collections the big carousel of Inicio walks through, as on the web.
enum ShowcaseCollection {
  picks('Selección del librero'),
  newest('Recién llegados'),
  top('Lo más apartado'),
  school('Para la escuela'),
  stock('Hoy en Huauchinango');

  const ShowcaseCollection(this.label);

  final String label;
}

/// An offer a store recommends with its own note (`GET /books/picks`).
class LibrarianPick {
  const LibrarianPick({
    required this.id,
    required this.note,
    required this.price,
    required this.stock,
    required this.storeId,
    required this.storeName,
    required this.book,
  });

  final String id;
  final String note;
  final double price;
  final int stock;
  final String storeId;
  final String storeName;
  final BookSummary book;
}

/// A book of `GET /books/top` with the copies reserved this month.
class TopBook {
  const TopBook({required this.book, required this.reservedCount});

  final BookSummary book;
  final int reservedCount;
}

/// Everything the showcases of Inicio are made from. A list that could not
/// be loaded is empty, so one failing call never hides the others.
class ShowcaseData {
  const ShowcaseData({
    this.picks = const [],
    this.newest = const [],
    this.top = const [],
    this.school = const [],
    this.catalog = const [],
  });

  final List<LibrarianPick> picks;
  final List<BookSummary> newest;
  final List<TopBook> top;
  final List<BookSummary> school;

  /// First page of the catalog, the fallback when there are no showcases.
  final List<BookSummary> catalog;
}

/// One slide of the carousel.
class HeroSlide {
  const HeroSlide({
    required this.collection,
    required this.book,
    this.note,
    this.storeName,
    this.storeId,
    this.price,
    this.stock = 0,
  });

  final ShowcaseCollection collection;
  final BookSummary book;
  final String? note;
  final String? storeName;
  final String? storeId;

  /// The pick's own price, or the lowest price of the book.
  final double? price;
  final int stock;
}

/// One book of the "Selección del librero" shelf.
class ShelfItem {
  const ShelfItem({
    required this.key,
    required this.book,
    this.note,
    this.storeName,
    this.price,
  });

  final String key;
  final BookSummary book;
  final String? note;
  final String? storeName;
  final double? price;
}

/// The shelf and its title: "Selección del librero" with three or more
/// picks, "Recomendados" when it is topped up with the most reserved books.
class Shelf {
  const Shelf({required this.items, required this.title});

  final List<ShelfItem> items;
  final String title;
}
