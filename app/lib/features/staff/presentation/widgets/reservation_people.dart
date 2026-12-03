import 'package:bookia_mobile/features/reservations/domain/entities/reservation.dart';

/// "Ana López · Librería Azalea": who set the copies aside and, for an admin
/// who sees every store, where. Empty when the API sent neither.
String reservationPeople(Reservation r, {required bool showStore}) => [
  if (r.reader case final reader? when reader.displayName.isNotEmpty)
    reader.displayName,
  if (showStore)
    if (r.store case final store? when store.name.isNotEmpty) store.name,
].join(' · ');
