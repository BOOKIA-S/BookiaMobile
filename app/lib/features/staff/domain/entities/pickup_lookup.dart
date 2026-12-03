import 'package:bookia_mobile/features/reservations/domain/entities/reservation.dart';

/// What the QR read at the counter points to (screen 16, "Escanear QR").
sealed class PickupLookup {
  const PickupLookup();
}

/// A reservation of the desk that can be handed over now.
final class PickupReady extends PickupLookup {
  const PickupReady(this.reservation);

  final Reservation reservation;
}

/// A reservation of the desk that is already delivered, cancelled or expired.
final class PickupUnavailable extends PickupLookup {
  const PickupUnavailable(this.reservation);

  final Reservation reservation;
}

/// A short code that matches more than one open reservation: the staff must
/// scan the QR or type the full code.
final class PickupAmbiguous extends PickupLookup {
  const PickupAmbiguous();
}

/// A code that is not a reservation of this desk.
final class PickupNotFound extends PickupLookup {
  const PickupNotFound();
}
