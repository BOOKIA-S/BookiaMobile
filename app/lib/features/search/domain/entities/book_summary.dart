enum Availability { available, low, soldOut }

/// One row of the results list (screen 04).
class BookSummary {
  const BookSummary({
    required this.id,
    required this.title,
    required this.author,
    required this.publisher,
    required this.minPrice,
    required this.totalStock,
    required this.storeCount,
    this.storeIds = const [],
    this.genre,
    this.coverUrl,
  });

  final String id;
  final String title;
  final String author;
  final String publisher;

  /// Lowest price among offers with stock, or null if sold out everywhere.
  final double? minPrice;
  final int totalStock;

  /// Stores that have at least one copy.
  final int storeCount;

  /// Ids of those stores, for the distance order (PAT-09).
  final List<String> storeIds;

  final String? genre;

  /// `cover_url` saved in the API, or null.
  final String? coverUrl;

  /// Green when in stock, amber when 2 or fewer copies, grey when sold out.
  Availability get availability => totalStock <= 0
      ? Availability.soldOut
      : totalStock <= 2
      ? Availability.low
      : Availability.available;
}

/// One page of `GET /books`.
class BookPage {
  const BookPage({
    required this.items,
    required this.total,
    required this.page,
    this.savedAt,
  });

  final List<BookSummary> items;
  final int total;
  final int page;

  /// When the page comes from the phone because there is no connection
  /// (I2-10), the moment it was saved. Null for fresh API pages.
  final DateTime? savedAt;

  bool get isOffline => savedAt != null;
}
