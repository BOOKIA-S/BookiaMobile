import 'package:bookia_mobile/core/alerts/alerts_repository.dart';
import 'package:bookia_mobile/core/alerts/stock_alert.dart';
import 'package:bookia_mobile/core/error/failure.dart';
import 'package:bookia_mobile/core/network/api_client.dart';

class AlertsRepositoryImpl implements AlertsRepository {
  const AlertsRepositoryImpl(this._api);

  final ApiClient _api;

  @override
  Future<List<StockAlert>> list() async {
    final json = await _api.get<Map<String, dynamic>>('/alerts');
    return [
      for (final item in json['items'] as List? ?? const [])
        if (item case {'book_id': final String bookId})
          _fromJson(bookId, item as Map<String, dynamic>),
    ];
  }

  // Factory (PAT-05): the populated book is optional, the id is not.
  static StockAlert _fromJson(String bookId, Map<String, dynamic> item) {
    final book = item['book'] is Map<String, dynamic>
        ? item['book'] as Map<String, dynamic>
        : const <String, dynamic>{};
    return StockAlert(
      bookId: bookId,
      title: book['title'] as String? ?? 'Libro',
      author: book['author'] as String? ?? '',
      genre: book['genre'] as String?,
      createdAt: DateTime.tryParse(item['created_at'] as String? ?? ''),
    );
  }

  @override
  Future<void> add(String bookId) async {
    try {
      await _api.post<Map<String, dynamic>>(
        '/alerts',
        body: {'book_id': bookId},
      );
    } on ValidationFailure {
      // The only 400 a valid id can get is the limit of 200 alerts.
      throw const ValidationFailure(
        'Ya tienes muchos avisos. Quita alguno desde Perfil → Alertas.',
      );
    } on NotFoundFailure {
      throw const NotFoundFailure('Este libro ya no está en el catálogo.');
    }
  }

  @override
  Future<void> remove(String bookId) =>
      _api.delete<void>('/alerts/${Uri.encodeComponent(bookId)}');
}
