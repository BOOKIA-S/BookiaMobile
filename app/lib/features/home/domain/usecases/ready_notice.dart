import 'package:bookia_mobile/features/reservations/domain/entities/reservation.dart';
import 'package:bookia_mobile/features/reservations/domain/entities/reservation_status.dart';

/// Pending or confirmed reservations, the one expiring soonest first.
List<Reservation> activeReservations(List<Reservation> items) =>
    items.where((r) => r.status.isActive).toList()
      ..sort((a, b) => a.expiresAt.compareTo(b.expiresAt));

/// "Vence en 3 h", "Vence en 40 min", "Vence en 2 días" or "Venció".
String timeLeft(DateTime expiresAt, DateTime now) {
  final ms = expiresAt.difference(now).inMilliseconds;
  if (ms <= 0) return 'Venció';
  final minutes = (ms / 60000).round();
  if (minutes < 60) return 'Vence en ${minutes < 1 ? 1 : minutes} min';
  final hours = (minutes / 60).round();
  if (hours < 48) return 'Vence en $hours h';
  return 'Vence en ${(hours / 24).round()} días';
}

/// The line about the reader's reservations at the top of Inicio.
class ReadyNotice {
  const ReadyNotice({required this.ready, required this.text});

  /// True when one is confirmed and waiting in the store.
  final bool ready;
  final String text;
}

/// The next reservation ready to pick up, or how many still wait for the
/// store. Null when there are none.
ReadyNotice? readyNotice(List<Reservation> items, DateTime now) {
  final active = activeReservations(items);
  if (active.isEmpty) return null;
  final ready = active.where((r) => r.status is Confirmed).firstOrNull;
  if (ready != null) {
    final title = ready.book?.title ?? 'tu libro';
    final store = ready.store?.name;
    return ReadyNotice(
      ready: true,
      text:
          'Tu apartado de $title está listo'
          '${store == null ? '' : ' en $store'}. '
          '${timeLeft(ready.expiresAt, now)}.',
    );
  }
  if (active.length == 1) {
    final title = active.first.book?.title ?? 'tu libro';
    return ReadyNotice(
      ready: false,
      text: 'Tu apartado de $title espera que la librería lo confirme.',
    );
  }
  return ReadyNotice(
    ready: false,
    text:
        'Tienes ${active.length} apartados esperando que la librería '
        'los confirme.',
  );
}
