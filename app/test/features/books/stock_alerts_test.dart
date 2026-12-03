import 'package:bookia_mobile/app/router.dart';
import 'package:bookia_mobile/core/alerts/alerts_repository.dart';
import 'package:bookia_mobile/core/alerts/alerts_repository_impl.dart';
import 'package:bookia_mobile/core/alerts/stock_alert.dart';
import 'package:bookia_mobile/core/alerts/stock_alerts_controller.dart';
import 'package:bookia_mobile/core/di/providers.dart';
import 'package:bookia_mobile/core/error/failure.dart';
import 'package:bookia_mobile/core/network/api_client.dart';
import 'package:bookia_mobile/core/session/session_providers.dart';
import 'package:bookia_mobile/core/session/session_status.dart';
import 'package:bookia_mobile/features/books/domain/entities/book.dart';
import 'package:bookia_mobile/features/books/domain/repositories/book_repository.dart';
import 'package:bookia_mobile/features/books/presentation/pages/book_detail_page.dart';
import 'package:bookia_mobile/features/books/presentation/providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/fake_http_adapter.dart';

class _MockAlerts extends Mock implements AlertsRepository {}

class _MockBooks extends Mock implements BookRepository {}

class _MockApiClient extends Mock implements ApiClient {}

const reader = SignedInSession(name: 'Ana', role: 'reader');

const soldOut = Book(
  id: 'b1',
  title: 'Aura',
  author: 'Carlos Fuentes',
  genre: 'Novela',
  offers: [
    BookOffer(
      id: 'o1',
      price: 120,
      stock: 0,
      store: OfferStore(id: 's1', name: 'Sol'),
    ),
  ],
);

const waiting = StockAlert(bookId: 'b1', title: 'Aura', author: 'C. Fuentes');

void main() {
  group('AlertsRepositoryImpl', () {
    test('GET /alerts maps each alert with its book', () async {
      final adapter = FakeHttpAdapter(200, {
        'items': [
          {
            '_id': 'a1',
            'book_id': 'b1',
            'book': {'_id': 'b1', 'title': 'Aura', 'author': 'C. Fuentes'},
            'created_at': '2026-12-01T10:00:00.000Z',
          },
          {'_id': 'a2', 'book_id': 'b2', 'book': null},
          {'_id': 'a3'},
        ],
      });

      final alerts = await AlertsRepositoryImpl(fakeApiClient(adapter)).list();

      expect(alerts.map((a) => (a.bookId, a.title)), [
        ('b1', 'Aura'),
        ('b2', 'Libro'),
      ]);
      expect(alerts.first.createdAt, DateTime.utc(2026, 12, 1, 10));
    });

    test('POST /alerts sends the book and DELETE uses its id', () async {
      final api = _MockApiClient();
      when(
        () =>
            api.post<Map<String, dynamic>>('/alerts', body: {'book_id': 'b1'}),
      ).thenAnswer((_) async => {});
      when(() => api.delete<void>('/alerts/b1')).thenAnswer((_) async {});
      final repo = AlertsRepositoryImpl(api);

      await repo.add('b1');
      await repo.remove('b1');

      verify(
        () =>
            api.post<Map<String, dynamic>>('/alerts', body: {'book_id': 'b1'}),
      ).called(1);
      verify(() => api.delete<void>('/alerts/b1')).called(1);
    });

    test('the limit and a missing book are explained in Spanish', () async {
      final api = _MockApiClient();
      final repo = AlertsRepositoryImpl(api);
      when(
        () =>
            api.post<Map<String, dynamic>>('/alerts', body: any(named: 'body')),
      ).thenThrow(const ValidationFailure('Too many alerts'));
      await expectLater(
        repo.add('b1'),
        throwsA(
          isA<ValidationFailure>().having(
            (f) => f.message,
            'message',
            contains('Ya tienes muchos avisos'),
          ),
        ),
      );

      when(
        () =>
            api.post<Map<String, dynamic>>('/alerts', body: any(named: 'body')),
      ).thenThrow(const NotFoundFailure('Book not found'));
      await expectLater(repo.add('b1'), throwsA(isA<NotFoundFailure>()));
    });
  });

  group('StockAlertsController', () {
    late _MockAlerts alerts;
    setUp(() => alerts = _MockAlerts());

    ProviderContainer container(SessionStatus session) {
      final c = ProviderContainer(
        overrides: [alertsRepositoryProvider.overrideWithValue(alerts)],
      );
      addTearDown(c.dispose);
      c.read(currentSessionProvider.notifier).set(session);
      return c;
    }

    test(
      'visitors and staff have no alerts and the API is not called',
      () async {
        expect(
          await container(const GuestSession())
              .read(stockAlertsProvider.future),
          isEmpty,
        );
        expect(
          await container(const SignedInSession(name: 'K', role: 'store_owner'))
              .read(stockAlertsProvider.future),
          isEmpty,
        );
        verifyZeroInteractions(alerts);
      },
    );

    test('a failed add brings back the previous list', () async {
      when(alerts.list).thenAnswer((_) async => const []);
      when(() => alerts.add('b1'))
          .thenAnswer((_) => Future.error(const NetworkFailure()));
      final c = container(reader);
      await c.read(stockAlertsProvider.future);

      await expectLater(
        c.read(stockAlertsProvider.notifier).add(waiting),
        throwsA(isA<NetworkFailure>()),
      );
      expect(c.read(stockAlertsProvider).value, isEmpty);
    });
  });

  group('screen 07', () {
    late _MockAlerts alerts;
    late _MockBooks books;
    setUp(() {
      alerts = _MockAlerts();
      books = _MockBooks();
      when(() => books.getById('b1')).thenAnswer((_) async => soldOut);
      when(alerts.list).thenAnswer((_) async => const []);
      when(() => alerts.add('b1')).thenAnswer((_) async {});
      when(() => alerts.remove('b1')).thenAnswer((_) async {});
    });

    Future<GoRouter> pump(WidgetTester tester, SessionStatus session) async {
      final c = ProviderContainer(
        overrides: [
          bookRepositoryProvider.overrideWithValue(books),
          alertsRepositoryProvider.overrideWithValue(alerts),
        ],
      );
      addTearDown(c.dispose);
      c.read(currentSessionProvider.notifier).set(session);
      final router = GoRouter(
        initialLocation: AppRoutes.book('b1'),
        routes: [
          GoRoute(
            path: '/books/:id',
            builder: (_, s) => BookDetailPage(bookId: s.pathParameters['id']!),
          ),
          GoRoute(path: '/auth', builder: (_, _) => const Text('login')),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: c,
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();
      return router;
    }

    testWidgets('a reader asks to be told and can undo it', (tester) async {
      await pump(tester, reader);

      await tester.tap(find.text('Avísame cuando llegue'));
      await tester.pumpAndSettle();
      verify(() => alerts.add('b1')).called(1);
      expect(find.text('Listo: te avisaremos cuando llegue.'), findsOneWidget);
      expect(
        find.text('Te avisaremos en cuanto una librería lo tenga.'),
        findsOneWidget,
      );

      await tester.tap(find.text('Quitar aviso'));
      await tester.pumpAndSettle();
      verify(() => alerts.remove('b1')).called(1);
      expect(find.text('Avísame cuando llegue'), findsOneWidget);
    });

    testWidgets('a book in stock has no alert button', (tester) async {
      when(() => books.getById('b1')).thenAnswer(
        (_) async => const Book(
          id: 'b1',
          title: 'Aura',
          author: 'Carlos Fuentes',
          offers: [
            BookOffer(
              id: 'o1',
              price: 120,
              stock: 3,
              store: OfferStore(id: 's1', name: 'Sol'),
            ),
          ],
        ),
      );
      await pump(tester, reader);

      expect(find.text('Avísame cuando llegue'), findsNothing);
    });

    testWidgets('a visitor is sent to sign in', (tester) async {
      final router = await pump(tester, const GuestSession());

      await tester.tap(find.text('Avísame cuando llegue'));
      await tester.pumpAndSettle();

      expect(router.state.uri.path, '/auth');
      verifyNever(() => alerts.add(any()));
    });

    testWidgets('staff are told only readers get alerts', (tester) async {
      await pump(tester, const SignedInSession(name: 'K', role: 'admin'));

      await tester.tap(find.text('Avísame cuando llegue'));
      await tester.pumpAndSettle();

      expect(
        find.text('Solo las cuentas de lector reciben avisos.'),
        findsOneWidget,
      );
    });
  });
}
