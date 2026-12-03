/// A sold-out book the reader asked to be told about (`GET /alerts`).
/// The API removes it and sends a push when the book has copies again.
class StockAlert {
  const StockAlert({
    required this.bookId,
    required this.title,
    this.author = '',
    this.genre,
    this.createdAt,
  });

  final String bookId;
  final String title;
  final String author;
  final String? genre;
  final DateTime? createdAt;
}
