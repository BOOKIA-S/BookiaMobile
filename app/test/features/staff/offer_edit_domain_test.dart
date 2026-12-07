import 'package:bookia_mobile/core/error/failure.dart';
import 'package:bookia_mobile/features/reservations/domain/entities/reservation.dart';
import 'package:bookia_mobile/features/reservations/domain/entities/reservation_status.dart';
import 'package:bookia_mobile/features/staff/domain/entities/pickup_lookup.dart';
import 'package:bookia_mobile/features/staff/domain/entities/staff_profile.dart';
import 'package:bookia_mobile/features/staff/domain/entities/store_panel.dart';
import 'package:bookia_mobile/features/staff/domain/repositories/staff_repository.dart';
import 'package:bookia_mobile/features/staff/domain/usecases/update_offer.dart';
import 'package:bookia_mobile/features/staff/presentation/offer_input.dart';
import 'package:bookia_mobile/features/stores/domain/entities/store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockStaffRepository extends Mock implements StaffRepository {}

Reservation reservation(
  String id, {
  String offerId = 'o1',
  int quantity = 1,
  ReservationStatus status = const Pending(),
}) => Reservation(
  id: id,
  offerId: offerId,
  price: 75,
  quantity: quantity,
  status: status,
  expiresAt: DateTime.utc(2026, 11, 30),
);

StoreOffer offer(String id, {int stock = 6}) => StoreOffer(
  id: id,
  bookId: 'b-$id',
  title: 'Libro $id',
  author: 'Autor',
  price: 75,
  stock: stock,
  isAvailable: stock > 0,
);

const owner = StaffProfile(
  name: 'Karol',
  role: 'store_owner',
  storeId: 's1',
  mustChangePassword: false,
);

void main() {
  group('StoreOffer.copyWith', () {
    test('changes only what it is given', () {
      final changed = offer('a').copyWith(price: 90, stock: 0);

      expect(changed.price, 90);
      expect(changed.stock, 0);
      expect(changed.id, 'a');
      expect(changed.title, 'Libro a');
      expect(changed.author, 'Autor');
      expect(changed.isAvailable, isTrue);
    });
  });

  group('StorePanel offers', () {
    final panel = StorePanel(
      profile: owner,
      reservations: [
        reservation('a', quantity: 2),
        reservation('b', status: const Confirmed()),
        reservation('c', quantity: 4, status: const Delivered()),
        reservation('d', quantity: 5, status: const Cancelled()),
        reservation('e', quantity: 3, offerId: 'o2'),
      ],
      offers: [offer('o1'), offer('o2')],
    );

    test('reservedCopies adds pending and confirmed copies of the offer', () {
      expect(panel.reservedCopies('o1'), 3);
      expect(panel.reservedCopies('o2'), 3);
      expect(panel.reservedCopies('other'), 0);
    });

    test('offerById finds the offer or gives null', () {
      expect(panel.offerById('o2')?.title, 'Libro o2');
      expect(panel.offerById('zzz'), isNull);
      expect(
        const StorePanel(profile: owner, reservations: []).offerById('o1'),
        isNull,
      );
    });

    test('withOffer replaces only the offer with the same id', () {
      final updated = panel.withOffer(offer('o2').copyWith(price: 99));

      expect(updated.offers!.map((o) => o.price), [75, 99]);
      expect(updated.reservations, same(panel.reservations));
      expect(updated.profile, same(panel.profile));
    });
  });

  group('StorePanel.lookupPickup', () {
    final panel = StorePanel(
      profile: owner,
      reservations: [
        reservation('r1'),
        reservation('r2', status: const Confirmed()),
        reservation('r3', status: const Delivered()),
        reservation('r4', status: const Cancelled()),
        reservation('r5', status: const Expired()),
      ],
    );

    test('a pending or confirmed reservation can be handed over', () {
      final pending = panel.lookupPickup('r1');
      final confirmed = panel.lookupPickup('r2');

      expect(pending, isA<PickupReady>());
      expect((pending as PickupReady).reservation.id, 'r1');
      expect(confirmed, isA<PickupReady>());
    });

    test('delivered, cancelled and expired reservations are unavailable', () {
      for (final id in ['r3', 'r4', 'r5']) {
        final result = panel.lookupPickup(id);

        expect(result, isA<PickupUnavailable>(), reason: id);
        expect((result as PickupUnavailable).reservation.id, id);
      }
    });

    test('a code that is not in the desk is not found', () {
      expect(panel.lookupPickup('zzz'), isA<PickupNotFound>());
      expect(panel.lookupPickup(''), isA<PickupNotFound>());
    });

    test('spaces around the code are ignored', () {
      expect(panel.lookupPickup('  r1\n'), isA<PickupReady>());
    });
  });

  group('UpdateOffer', () {
    late _MockStaffRepository staff;
    late UpdateOffer useCase;
    setUp(() {
      staff = _MockStaffRepository();
      useCase = UpdateOffer(staff);
      registerFallbackValue(offer('a'));
    });

    test('sends the new price and stock and returns what was saved', () async {
      final saved = offer('a').copyWith(price: 80.5, stock: 4);
      when(
        () => staff.updateOffer(
          any(),
          price: any(named: 'price'),
          stock: any(named: 'stock'),
        ),
      ).thenAnswer((_) async => saved);

      final result = await useCase(offer('a'), price: 80.5, stock: 4);

      expect(result, same(saved));
      verify(() => staff.updateOffer(any(), price: 80.5, stock: 4)).called(1);
    });

    test('a price below zero or not finite never reaches the API', () async {
      for (final price in [-1.0, double.nan, double.infinity]) {
        await expectLater(
          useCase(offer('a'), price: price, stock: 1),
          throwsA(isA<ValidationFailure>()),
        );
      }

      verifyNever(
        () => staff.updateOffer(
          any(),
          price: any(named: 'price'),
          stock: any(named: 'stock'),
        ),
      );
    });

    test('a stock below zero never reaches the API', () async {
      await expectLater(
        useCase(offer('a'), price: 10, stock: -1),
        throwsA(
          isA<ValidationFailure>().having(
            (f) => f.message,
            'message',
            contains('existencias'),
          ),
        ),
      );

      verifyNever(
        () => staff.updateOffer(
          any(),
          price: any(named: 'price'),
          stock: any(named: 'stock'),
        ),
      );
    });

    test('zero is a valid price and a valid stock', () async {
      when(
        () => staff.updateOffer(
          any(),
          price: any(named: 'price'),
          stock: any(named: 'stock'),
        ),
      ).thenAnswer((_) async => offer('a').copyWith(price: 0, stock: 0));

      final result = await useCase(offer('a'), price: 0, stock: 0);

      expect(result.price, 0);
      expect(result.stock, 0);
    });
  });

  group('parsePrice', () {
    test('accepts a dot or a comma and rounds to cents', () {
      expect(parsePrice('75'), 75);
      expect(parsePrice('75.5'), 75.5);
      expect(parsePrice('75,5'), 75.5);
      expect(parsePrice(' 10.999 '), 11);
      expect(parsePrice('0'), 0);
    });

    test('rejects what is not a price of 0 or more', () {
      for (final text in ['', 'abc', '-5', '1.2.3', ' ']) {
        expect(parsePrice(text), isNull, reason: '"$text"');
      }
    });
  });

  group('parseStock', () {
    test('accepts whole numbers of 0 or more', () {
      expect(parseStock('5'), 5);
      expect(parseStock(' 7 '), 7);
      expect(parseStock('0'), 0);
    });

    test('rejects empty, decimal, negative and text', () {
      for (final text in ['', 'x', '-1', '2.5']) {
        expect(parseStock(text), isNull, reason: '"$text"');
      }
    });
  });
}
