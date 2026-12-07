import 'package:bookia_mobile/app/router.dart';
import 'package:bookia_mobile/core/error/failure.dart';
import 'package:bookia_mobile/core/network/api_client.dart';
import 'package:bookia_mobile/core/session/session_providers.dart';
import 'package:bookia_mobile/core/session/session_status.dart';
import 'package:bookia_mobile/features/home/data/repositories/home_repository_impl.dart';
import 'package:bookia_mobile/features/home/domain/entities/showcase.dart';
import 'package:bookia_mobile/features/home/presentation/providers.dart';
import 'package:bookia_mobile/features/home/presentation/widgets/hero_carousel.dart';
import 'package:bookia_mobile/features/reservations/domain/entities/reservation.dart';
import 'package:bookia_mobile/features/reservations/domain/entities/reservation_status.dart';
import 'package:bookia_mobile/features/reservations/presentation/providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/fakes.dart';
import 'showcase_rules_test.dart' show book, pick;

class _MockApiClient extends Mock implements ApiClient {}

Map<String, Object?> bookJson(String id, {int stock = 3}) => {
  '_id': id,
  'title': 'Libro $id',
  'author': 'Autor',
  'genre': 'Novela',
  'cover_url': 'https://covers.openlibrary.org/b/id/1-L.jpg',
  'min_price': stock > 0 ? 120 : null,
  'total_stock': stock,
};

void main() {
  group('HomeRepositoryImpl.getShowcase', () {
    late _MockApiClient api;
    setUp(() => api = _MockApiClient());

    void answer(String path, Object body, {Map<String, Object?>? query}) =>
        when(
          () => api.get<Map<String, dynamic>>(
            path,
            query: query ?? any(named: 'query'),
          ),
        ).thenAnswer((_) async => body as Map<String, dynamic>);

    test('reads picks, newest, top, school and catalog', () async {
      answer('/books', {
        'items': [bookJson('n')],
      });
      answer('/books/picks', {
        'items': [
          {
            '_id': 'p1',
            'note': ' Un clásico. ',
            'price': 99,
            'stock': 2,
            'store': {'_id': 's1', 'name': 'Librería Azalea'},
            'book': bookJson('a'),
          },
          {
            '_id': 'p2',
            'note': '',
            'store': <String, Object?>{},
            'book': bookJson('b'),
          },
          'garbage',
        ],
      });
      answer('/books/top', {
        'items': [
          {...bookJson('t'), 'reserved_count': 7},
        ],
        'days': 30,
      });

      final data = await HomeRepositoryImpl(api).getShowcase();

      expect(data.picks, hasLength(1));
      final first = data.picks.single;
      expect(
        (first.note, first.price, first.storeName),
        ('Un clásico.', 99.0, 'Librería Azalea'),
      );
      expect(first.book.coverUrl, contains('openlibrary'));
      expect(data.top.single.reservedCount, 7);
      expect(data.newest.single.id, 'n');
      verify(
        () => api.get<Map<String, dynamic>>(
          '/books',
          query: {'genre': 'Texto escolar', 'limit': 12},
        ),
      ).called(1);
      verify(
        () => api.get<Map<String, dynamic>>(
          '/books',
          query: {'sort': 'newest', 'limit': 12},
        ),
      ).called(1);
    });

    test('a failing list is left empty and the rest still load', () async {
      answer('/books', {
        'items': [bookJson('n')],
      });
      when(
        () => api.get<Map<String, dynamic>>(
          '/books/picks',
          query: any(named: 'query'),
        ),
      ).thenAnswer((_) => Future.error(const NotFoundFailure()));
      answer('/books/top', {'items': <Object>[]});

      final data = await HomeRepositoryImpl(api).getShowcase();

      expect(data.picks, isEmpty);
      expect(data.catalog.single.id, 'n');
    });

    test('when every call fails the first Failure is thrown', () {
      when(
        () => api.get<Map<String, dynamic>>(any(), query: any(named: 'query')),
      ).thenAnswer((_) => Future.error(const NetworkFailure()));

      expect(
        HomeRepositoryImpl(api).getShowcase(),
        throwsA(isA<NetworkFailure>()),
      );
    });
  });

  group('Inicio', () {
    late MockHomeRepository home;
    late MockReservationRepository reservations;

    setUp(() {
      home = MockHomeRepository();
      when(home.getGenres).thenAnswer((_) async => ['Novela']);
      reservations = MockReservationRepository();
      when(reservations.listMine).thenAnswer((_) async => const []);
    });

    Future<ProviderContainer> pump(
      WidgetTester tester, {
      SessionStatus? session,
    }) async {
      // offlineOverrides() starts with home and has reservations 4th: both
      // are replaced by the ones of this test.
      final base = offlineOverrides().toList()
        ..removeAt(3)
        ..removeAt(0);
      final container = ProviderContainer(
        overrides: [
          ...base,
          homeRepositoryProvider.overrideWithValue(home),
          reservationRepositoryProvider.overrideWithValue(reservations),
        ],
      );
      addTearDown(container.dispose);
      if (session != null) {
        container.read(currentSessionProvider.notifier).set(session);
      }
      final router = createRouter();
      addTearDown(router.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();
      return container;
    }

    testWidgets('the carousel shows a pick with its note and moves', (
      tester,
    ) async {
      when(home.getShowcase).thenAnswer(
        (_) async =>
            ShowcaseData(picks: [pick('a', 's1')], newest: [book('n')]),
      );
      await pump(tester);

      expect(find.text('¿Quién lo tiene en Huauchinango?'), findsOneWidget);
      expect(find.text('SELECCIÓN DEL LIBRERO'), findsOneWidget);
      expect(find.text('Libro a'), findsWidgets);
      expect(find.text('“Nota a”'), findsOneWidget);
      expect(find.text('— Tienda s1'), findsOneWidget);
      expect(find.text('1 / 2'), findsOneWidget);

      await tester.ensureVisible(find.byTooltip('Siguiente'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Siguiente'));
      await tester.pumpAndSettle();
      expect(find.text('2 / 2'), findsOneWidget);
      expect(find.text('RECIÉN LLEGADOS'), findsOneWidget);
      expect(find.text(r'desde $100.00'), findsOneWidget);

      await tester.tap(find.byTooltip('Pausar'));
      await tester.pump();
      expect(find.byTooltip('Reproducir'), findsOneWidget);
    });

    testWidgets('it moves on its own every few seconds', (tester) async {
      when(
        home.getShowcase,
      ).thenAnswer((_) async => ShowcaseData(newest: [book('n'), book('m')]));
      await pump(tester);
      expect(find.text('1 / 2'), findsOneWidget);

      await tester.pump(HeroCarousel.interval);
      await tester.pumpAndSettle();

      expect(find.text('2 / 2'), findsOneWidget);
    });

    testWidgets('the shelf and the most reserved row are shown', (
      tester,
    ) async {
      when(home.getShowcase).thenAnswer(
        (_) async => ShowcaseData(
          picks: [pick('a', 's1'), pick('b', 's2'), pick('c', 's1')],
          top: [TopBook(book: book('t'), reservedCount: 5)],
        ),
      );
      await pump(tester);

      await tester.scrollUntilVisible(
        find.text('Lo más apartado'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Selección del librero'), findsOneWidget);
      expect(find.text('“Nota b”'), findsOneWidget);
      expect(find.text('Lo más apartado'), findsOneWidget);
    });

    testWidgets('no showcases leave no empty space', (tester) async {
      await pump(tester);

      expect(find.byType(HeroCarousel), findsNothing);
      expect(find.text('Selección del librero'), findsNothing);
      expect(find.text('Lo más apartado'), findsNothing);
      expect(find.text('Géneros'), findsOneWidget);
    });

    testWidgets('a reader sees the reservation ready to pick up', (
      tester,
    ) async {
      when(reservations.listMine).thenAnswer(
        (_) async => [
          Reservation(
            id: 'r1',
            offerId: 'o1',
            price: 100,
            quantity: 1,
            status: const Confirmed(),
            expiresAt: DateTime.now().add(const Duration(hours: 5)),
            book: const ReservationBook(
              id: 'b1',
              title: 'Pedro Páramo',
              author: 'Juan Rulfo',
            ),
            store: const ReservationStore(id: 's1', name: 'Librería Azalea'),
          ),
        ],
      );
      await pump(
        tester,
        session: const SignedInSession(name: 'Ana', role: 'reader'),
      );

      expect(
        find.text(
          'Tu apartado de Pedro Páramo está listo en Librería Azalea. '
          'Vence en 5 h.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('guests never ask for reservations', (tester) async {
      await pump(tester);

      verifyNever(reservations.listMine);
      expect(find.textContaining('Tu apartado'), findsNothing);
    });
  });
}
