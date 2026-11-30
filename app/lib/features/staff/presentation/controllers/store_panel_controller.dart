import 'package:bookia_mobile/features/reservations/domain/entities/reservation.dart';
import 'package:bookia_mobile/features/staff/domain/entities/store_panel.dart';
import 'package:bookia_mobile/features/staff/presentation/providers.dart';
import 'package:bookia_mobile/features/stores/domain/entities/store.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// ViewModel (PAT-02) of screens 16 and 17: loads the panel and applies the
/// confirm, reject, deliver and offer edit actions. They throw a Failure when the API
/// refuses; the panel keeps its last data.
class StorePanelController extends AsyncNotifier<StorePanel> {
  @override
  Future<StorePanel> build() => ref.read(loadStorePanelProvider).call();

  Future<void> confirm(String reservationId) =>
      _apply(ref.read(staffRepositoryProvider).confirm(reservationId));

  Future<void> reject(String reservationId) =>
      _apply(ref.read(staffRepositoryProvider).reject(reservationId));

  Future<void> deliver(String reservationId) =>
      _apply(ref.read(staffRepositoryProvider).deliver(reservationId));

  Future<void> updateOffer(
    StoreOffer offer, {
    required double price,
    required int stock,
  }) async {
    final saved = await ref
        .read(updateOfferProvider)
        .call(offer, price: price, stock: stock);
    final current = state.value;
    if (current != null) state = AsyncData(current.withOffer(saved));
  }

  Future<void> _apply(Future<Reservation> request) async {
    final updated = await request;
    final current = state.value;
    if (current != null) state = AsyncData(current.withReservation(updated));
  }
}

final storePanelProvider =
    AsyncNotifierProvider.autoDispose<StorePanelController, StorePanel>(
      StorePanelController.new,
      // A pending password change is not a transient error: retrying would
      // loop forever instead of showing the profile link.
      retry: (_, _) => null,
    );
