import 'package:bookia_mobile/core/alerts/alerts_repository.dart';
import 'package:bookia_mobile/core/alerts/stock_alert.dart';
import 'package:bookia_mobile/core/di/providers.dart';
import 'package:bookia_mobile/core/session/session_providers.dart';
import 'package:bookia_mobile/core/session/session_status.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// ViewModel (PAT-02) of the stock alerts, shared by the button of screen
/// 07 and the list of the profile. Visitors and staff have none, so the API
/// is not called for them.
class StockAlertsController extends AsyncNotifier<List<StockAlert>> {
  @override
  Future<List<StockAlert>> build() async {
    final session = ref.watch(currentSessionProvider);
    if (session is! SignedInSession || session.role != 'reader') return [];
    return ref.watch(alertsRepositoryProvider).list();
  }

  bool has(String bookId) =>
      state.value?.any((a) => a.bookId == bookId) ?? false;

  /// Asks to be told when [book] has copies again. Shown right away; on a
  /// Failure the list goes back and the Failure is rethrown.
  Future<void> add(StockAlert book) => _change(
    (list) => [book, ...list.where((a) => a.bookId != book.bookId)],
    (repo) => repo.add(book.bookId),
  );

  /// Removes the alert of [bookId], with the same rollback as [add].
  Future<void> remove(String bookId) => _change(
    (list) => list.where((a) => a.bookId != bookId).toList(),
    (repo) => repo.remove(bookId),
  );

  Future<void> _change(
    List<StockAlert> Function(List<StockAlert>) edit,
    Future<void> Function(AlertsRepository) call,
  ) async {
    final before = state.value ?? const <StockAlert>[];
    state = AsyncData(edit(before));
    try {
      await call(ref.read(alertsRepositoryProvider));
    } on Object {
      if (ref.mounted) state = AsyncData(before);
      rethrow;
    }
  }
}

final stockAlertsProvider =
    AsyncNotifierProvider<StockAlertsController, List<StockAlert>>(
      StockAlertsController.new,
      retry: (_, _) => null,
    );
