import 'package:bookia_mobile/features/reservations/domain/entities/reservation.dart';
import 'package:bookia_mobile/features/reservations/domain/entities/reservation_status.dart';
import 'package:bookia_mobile/features/staff/domain/entities/pickup_lookup.dart';
import 'package:bookia_mobile/features/staff/domain/entities/staff_profile.dart';
import 'package:bookia_mobile/features/stores/domain/entities/store.dart';

/// Everything screen 16 shows: the account, its store and the reservations.
class StorePanel {
  const StorePanel({
    required this.profile,
    required this.reservations,
    this.store,
    this.offers,
  });

  final StaffProfile profile;

  /// Null for an admin, who is not tied to one store.
  final Store? store;

  /// Latest reservations of the desk (`GET /reservations/manage`, up to 200).
  final List<Reservation> reservations;

  /// Catalog of [store]; null when there is no store to read it from.
  final List<StoreOffer>? offers;

  /// Reservations waiting for the staff to confirm them.
  List<Reservation> get pending => [
    for (final r in reservations)
      if (r.status is Pending) r,
  ];

  /// Confirmed reservations waiting at the counter, the one that expires
  /// first on top (the staff hands them over with Entregar).
  List<Reservation> get readyToDeliver => [
    for (final r in reservations)
      if (r.status is Confirmed) r,
  ]..sort((a, b) => a.expiresAt.compareTo(b.expiresAt));

  /// Titles in the catalog, or null without a store.
  int? get catalogTitles => offers?.length;

  /// Offers with no copies left, or null without a store.
  int? get soldOutOffers =>
      offers?.where((o) => !o.isAvailable || o.stock <= 0).length;

  /// Amount set aside in the month of [now]: reservations created that
  /// month that were not cancelled or expired.
  double monthAmount(DateTime now) {
    var total = 0.0;
    for (final r in reservations) {
      final created = r.createdAt?.toLocal();
      final counts =
          r.status is Pending || r.status is Confirmed || r.status is Delivered;
      if (counts &&
          created != null &&
          created.year == now.year &&
          created.month == now.month) {
        total += r.total;
      }
    }
    return total;
  }

  /// Copies of [offerId] held by reservations still pending or confirmed.
  int reservedCopies(String offerId) {
    var total = 0;
    for (final r in reservations) {
      final held = r.status is Pending || r.status is Confirmed;
      if (held && r.offerId == offerId) total += r.quantity;
    }
    return total;
  }

  /// Looks the reservation of a scanned QR or a typed code up. The QR
  /// carries the full reservation `_id`; the reader can also read aloud the
  /// short code of the app (`BK-1A2B`) or the folio of the web (`9F1A2B`).
  /// Only pending or confirmed reservations can be handed over.
  PickupLookup lookupPickup(String scanned) {
    final code = scanned.trim().toLowerCase();
    for (final r in reservations) {
      if (r.id.toLowerCase() == code) return _pickup(r);
    }
    final tail = code.startsWith('bk-') ? code.substring(3) : code;
    if (tail.length < 4 || tail.length > 8) return const PickupNotFound();
    final matches = [
      for (final r in reservations)
        if (r.id.toLowerCase().endsWith(tail)) r,
    ];
    final open = [
      for (final r in matches)
        if (r.status is Pending || r.status is Confirmed) r,
    ];
    if (open.length > 1) return const PickupAmbiguous();
    if (open.length == 1) return PickupReady(open.single);
    if (matches.length == 1) return PickupUnavailable(matches.single);
    return const PickupNotFound();
  }

  static PickupLookup _pickup(Reservation r) =>
      r.status is Pending || r.status is Confirmed
      ? PickupReady(r)
      : PickupUnavailable(r);

  /// The offer of the catalog with [id], or null when it is not there.
  StoreOffer? offerById(String id) {
    for (final o in offers ?? const <StoreOffer>[]) {
      if (o.id == id) return o;
    }
    return null;
  }

  /// Same panel with [updated] in place of the offer of the same id.
  StorePanel withOffer(StoreOffer updated) => StorePanel(
    profile: profile,
    store: store,
    reservations: reservations,
    offers: [
      for (final o in offers ?? const <StoreOffer>[])
        o.id == updated.id ? updated : o,
    ],
  );

  /// Same panel with [updated] in place of the reservation of the same id.
  /// What the answer of the API does not carry (book, store, dates) is kept.
  StorePanel withReservation(Reservation updated) => StorePanel(
    profile: profile,
    store: store,
    offers: offers,
    reservations: [
      for (final r in reservations) r.id == updated.id ? _merge(r, updated) : r,
    ],
  );

  static Reservation _merge(Reservation old, Reservation updated) =>
      Reservation(
        id: old.id,
        userId: old.userId,
        offerId: old.offerId,
        storeId: old.storeId,
        bookId: old.bookId,
        price: updated.price,
        quantity: updated.quantity,
        status: updated.status,
        expiresAt: updated.expiresAt,
        createdAt: updated.createdAt ?? old.createdAt,
        updatedAt: updated.updatedAt ?? old.updatedAt,
        book: updated.book ?? old.book,
        store: updated.store ?? old.store,
        reader: updated.reader ?? old.reader,
      );
}
