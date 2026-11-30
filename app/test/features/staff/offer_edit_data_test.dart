import 'package:bookia_mobile/core/error/failure.dart';
import 'package:bookia_mobile/core/network/api_client.dart';
import 'package:bookia_mobile/features/reservations/domain/entities/reservation_status.dart';
import 'package:bookia_mobile/features/staff/data/datasources/staff_remote_data_source.dart';
import 'package:bookia_mobile/features/staff/data/repositories/staff_repository_impl.dart';
import 'package:bookia_mobile/features/stores/domain/entities/store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockApiClient extends Mock implements ApiClient {}

const _offer = StoreOffer(
  id: 'o1',
  bookId: 'b1',
  title: 'Pedro Páramo',
  author: 'Juan Rulfo',
  price: 75,
  stock: 6,
  isAvailable: true,
);

void main() {
  late _MockApiClient api;
  late StaffRepositoryImpl repo;
  setUp(() {
    api = _MockApiClient();
    repo = StaffRepositoryImpl(StaffRemoteDataSource(api));
  });

  void answerPut(Map<String, Object?> body) => when(
    () => api.put<Map<String, dynamic>>('/offers/o1', body: any(named: 'body')),
  ).thenAnswer((_) async => body);

  group('updateOffer', () {
    test('PUT /offers/:id sends price and stock and keeps the book', () async {
      answerPut({'_id': 'o1', 'price': 80.5, 'stock': 4, 'is_available': true});

      final saved = await repo.updateOffer(_offer, price: 80.5, stock: 4);

      expect(saved.price, 80.5);
      expect(saved.stock, 4);
      expect(saved.isAvailable, isTrue);
      expect(saved.id, 'o1');
      expect(saved.title, 'Pedro Páramo');
      expect(saved.author, 'Juan Rulfo');
      verify(
        () => api.put<Map<String, dynamic>>(
          '/offers/o1',
          body: {'price': 80.5, 'stock': 4},
        ),
      ).called(1);
    });

    test('with no copies left the offer is not available', () async {
      answerPut({'price': 75, 'stock': 0, 'is_available': false});

      final saved = await repo.updateOffer(_offer, price: 75, stock: 0);

      expect(saved.stock, 0);
      expect(saved.isAvailable, isFalse);
    });

    test('a missing is_available is derived from the stock', () async {
      answerPut({'price': 75, 'stock': 3});

      final saved = await repo.updateOffer(_offer, price: 75, stock: 3);

      expect(saved.isAvailable, isTrue);
    });

    test('a body without a usable price or stock is a ServerFailure', () async {
      for (final body in <Map<String, Object?>>[
        {'message': 'oops'},
        {'price': 'free', 'stock': 1},
        {'price': 75, 'stock': 2.5},
      ]) {
        answerPut(body);

        await expectLater(
          repo.updateOffer(_offer, price: 75, stock: 1),
          throwsA(isA<ServerFailure>()),
        );
      }
    });

    test('the offer errors are translated to Spanish', () async {
      final cases = <Failure, Matcher>{
        const NotFoundFailure('Offer not found'): isA<NotFoundFailure>().having(
          (f) => f.message,
          'message',
          contains('oferta ya no'),
        ),
        const ForbiddenFailure('Forbidden'): isA<ForbiddenFailure>().having(
          (f) => f.message,
          'message',
          contains('tu tienda'),
        ),
        const ValidationFailure('Invalid'): isA<ValidationFailure>().having(
          (f) => f.message,
          'message',
          contains('Revisa'),
        ),
        const ConflictFailure('Duplicate'): isA<ConflictFailure>().having(
          (f) => f.message,
          'message',
          contains('No pudimos guardar'),
        ),
        const NetworkFailure(): isA<NetworkFailure>(),
      };
      for (final entry in cases.entries) {
        when(
          () => api.put<Map<String, dynamic>>(
            '/offers/o1',
            body: any(named: 'body'),
          ),
        ).thenThrow(entry.key);

        await expectLater(
          repo.updateOffer(_offer, price: 75, stock: 1),
          throwsA(entry.value),
        );
      }
    });
  });

  group('deliver', () {
    test('PATCH /reservations/:id/status sends entregada', () async {
      when(
        () => api.patch<Map<String, dynamic>>(
          '/reservations/r1/status',
          body: {'status': 'entregada'},
        ),
      ).thenAnswer(
        (_) async => {
          '_id': 'r1',
          'offer_id': 'o1',
          'user_id': 'u1',
          'store_id': 's1',
          'book_id': 'b1',
          'price': 75,
          'quantity': 2,
          'status': 'entregada',
          'expires_at': '2026-11-20T18:00:00.000Z',
        },
      );

      final reservation = await repo.deliver('r1');

      expect(reservation.status, isA<Delivered>());
      expect(reservation.quantity, 2);
    });

    test('a reservation that cannot be delivered gets the desk message', () {
      when(
        () => api.patch<Map<String, dynamic>>(
          '/reservations/r1/status',
          body: any(named: 'body'),
        ),
      ).thenThrow(const ConflictFailure('Reservation cannot change'));

      expect(
        repo.deliver('r1'),
        throwsA(
          isA<ConflictFailure>().having(
            (f) => f.message,
            'message',
            contains('cambió de estado'),
          ),
        ),
      );
    });
  });
}
