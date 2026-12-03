import 'package:bookia_mobile/core/network/api_client.dart';
import 'package:bookia_mobile/features/reservations/data/dto/reservation_dto.dart';
import 'package:bookia_mobile/features/reservations/data/mappers/reservation_mapper.dart';
import 'package:bookia_mobile/features/reservations/domain/entities/reservation.dart';
import 'package:bookia_mobile/features/reservations/domain/entities/reservation_status.dart';
import 'package:bookia_mobile/features/staff/data/datasources/staff_remote_data_source.dart';
import 'package:bookia_mobile/features/staff/data/dto/staff_profile_dto.dart';
import 'package:bookia_mobile/features/staff/data/mappers/staff_profile_mapper.dart';
import 'package:bookia_mobile/features/staff/data/repositories/staff_repository_impl.dart';
import 'package:bookia_mobile/features/staff/domain/entities/pickup_lookup.dart';
import 'package:bookia_mobile/features/staff/domain/entities/staff_profile.dart';
import 'package:bookia_mobile/features/staff/domain/entities/store_panel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockApiClient extends Mock implements ApiClient {}

Reservation _r(String id, [ReservationStatus status = const Confirmed()]) =>
    Reservation(
      id: id,
      offerId: 'o',
      price: 10,
      quantity: 1,
      status: status,
      expiresAt: DateTime.utc(2026, 12, 4),
    );

StorePanel _panel(List<Reservation> reservations) => StorePanel(
  profile: const StaffProfile(
    name: 'K',
    role: 'store_owner',
    mustChangePassword: false,
  ),
  reservations: reservations,
);

Map<String, Object?> _json(String id, {Object? bookId = 'b1'}) => {
  '_id': id,
  'offer_id': 'o1',
  'store_id': 's1',
  'book_id': bookId,
  'price': 75,
  'quantity': 1,
  'status': 'confirmada',
  'expires_at': '2026-12-04T18:00:00.000Z',
  'user': {'_id': 'u1', 'name': '', 'email': 'ana@bookia.mx'},
};

void main() {
  group('lookupPickup', () {
    final panel = _panel([
      _r('6b0db8d1288ca6a8725c1a2b'),
      _r('6b0db8d1288ca6a8725c9f00', const Delivered()),
      _r('6b0db8d1288ca6a8725d7e77'),
      _r('6b0db8d1288ca6a8725e7e77', const Pending()),
    ]);

    test('finds the full id of the QR', () {
      expect(
        panel.lookupPickup('6b0db8d1288ca6a8725c1a2b'),
        isA<PickupReady>(),
      );
    });

    test('accepts the short code of the app, in any case', () {
      final found = panel.lookupPickup(' bk-1a2b ');
      expect(found, isA<PickupReady>());
      expect((found as PickupReady).reservation.id, '6b0db8d1288ca6a8725c1a2b');
    });

    test('accepts the six-character folio of the web', () {
      expect(panel.lookupPickup('5C1A2B'), isA<PickupReady>());
    });

    test('a short code of a closed reservation is unavailable', () {
      expect(panel.lookupPickup('BK-9F00'), isA<PickupUnavailable>());
    });

    test('a short code shared by two open reservations is ambiguous', () {
      expect(panel.lookupPickup('BK-7E77'), isA<PickupAmbiguous>());
    });

    test('too short or unknown codes are not found', () {
      expect(panel.lookupPickup('2b'), isA<PickupNotFound>());
      expect(panel.lookupPickup('BK-0000'), isA<PickupNotFound>());
    });
  });

  test('readyToDeliver keeps only confirmed ones, soonest first', () {
    final later = Reservation(
      id: 'later',
      offerId: 'o',
      price: 1,
      quantity: 1,
      status: const Confirmed(),
      expiresAt: DateTime.utc(2026, 12, 9),
    );
    final panel = _panel([later, _r('soon'), _r('p', const Pending())]);
    expect(panel.readyToDeliver.map((r) => r.id), ['soon', 'later']);
  });

  group('reader of a reservation', () {
    test('the desk JSON carries who reserved', () {
      final r = ReservationDto.fromJson(_json('r1')).toEntity();
      expect(r.reader?.email, 'ana@bookia.mx');
      // No name: the e-mail stands in, like `name || email` on the web.
      expect(r.reader?.displayName, 'ana@bookia.mx');
    });

    test('the name is preferred when there is one', () {
      const reader = ReservationReader(name: ' Ana ', email: 'a@b.mx');
      expect(reader.displayName, 'Ana');
    });
  });

  group('staff profile', () {
    test('an account without name falls back to its e-mail', () {
      final profile = StaffProfileDto.fromJson({
        'user': {'email': 'admin@bookia.local', 'role': 'admin'},
      }).toEntity();
      expect(profile.name, '');
      expect(profile.displayName, 'admin@bookia.local');
    });
  });

  test('a reservation whose book was deleted is left out', () async {
    final api = _MockApiClient();
    when(() => api.get<Map<String, dynamic>>('/reservations/manage'))
        .thenAnswer(
          (_) async => {
            'items': [_json('r1'), _json('orphan', bookId: null)],
          },
        );
    final list = await StaffRepositoryImpl(StaffRemoteDataSource(api))
        .listReservations();
    expect(list.map((r) => r.id), ['r1']);
  });
}
