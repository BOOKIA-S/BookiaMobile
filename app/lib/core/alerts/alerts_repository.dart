import 'package:bookia_mobile/core/alerts/stock_alert.dart';

/// Repository (PAT-01) of the reader's stock alerts ("Avísame cuando
/// llegue"). Shared by the book detail and the profile (ARQ-04). Throws a
/// Failure.
abstract interface class AlertsRepository {
  /// `GET /alerts`: most recent first.
  Future<List<StockAlert>> list();

  /// `POST /alerts {book_id}`: idempotent, the API answers 200 when the
  /// alert already existed.
  Future<void> add(String bookId);

  /// `DELETE /alerts/:bookId`: also fine when there was none.
  Future<void> remove(String bookId);
}
