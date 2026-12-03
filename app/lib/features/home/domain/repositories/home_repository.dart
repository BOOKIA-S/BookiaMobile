import 'package:bookia_mobile/features/home/domain/entities/showcase.dart';

/// Data the home screen (03) needs. Implemented in data/ (PAT-01).
abstract interface class HomeRepository {
  /// Genre names from `GET /books/filters`. Throws a Failure on error.
  Future<List<String>> getGenres();

  /// Librero picks, newest, most reserved, school books and the first page
  /// of the catalog, read at the same time. A list whose call fails comes
  /// back empty; only when every call fails is the first Failure thrown.
  Future<ShowcaseData> getShowcase();
}
