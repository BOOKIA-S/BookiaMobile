import 'package:bookia_mobile/features/home/domain/entities/showcase.dart';
import 'package:bookia_mobile/features/home/domain/usecases/ready_notice.dart';
import 'package:bookia_mobile/features/home/domain/usecases/showcase_rules.dart';
import 'package:bookia_mobile/features/reservations/domain/entities/reservation.dart';
import 'package:bookia_mobile/features/reservations/domain/entities/reservation_status.dart';
import 'package:bookia_mobile/features/search/domain/entities/book_summary.dart';
import 'package:flutter_test/flutter_test.dart';

// Same cases as heroSlides.test.js and homeSections.test.js of the web.

BookSummary book(String id, {int stock = 3, double price = 100}) => BookSummary(
  id: id,
  title: 'Libro $id',
  author: 'Autor',
  publisher: '',
  minPrice: stock > 0 ? price : null,
  totalStock: stock,
  storeCount: stock > 0 ? 1 : 0,
);

LibrarianPick pick(String id, String store) => LibrarianPick(
  id: 'p$id',
  note: 'Nota $id',
  price: 99,
  stock: 2,
  storeId: store,
  storeName: 'Tienda $store',
  book: book(id),
);

HeroSlide slide(String id) =>
    HeroSlide(collection: ShowcaseCollection.stock, book: book(id));

Reservation reservation(String id, ReservationStatus status, String expires) =>
    Reservation(
      id: id,
      offerId: 'o$id',
      price: 100,
      quantity: 1,
      status: status,
      expiresAt: DateTime.parse(expires),
      book: ReservationBook(id: 'b$id', title: 'Libro $id', author: 'A'),
      store: const ReservationStore(id: 's1', name: 'Librería Azalea'),
    );

void main() {
  group('roundRobin', () {
    test('takes one item of each list in turn and skips books taken', () {
      final a = [slide('1'), slide('2')];
      final b = [slide('1'), slide('3')];

      expect(roundRobin([a, b]).map((s) => s.book.id), ['1', '3', '2']);
    });

    test('stops at the maximum', () {
      final many = [for (var i = 0; i < 20; i++) slide('$i')];

      expect(roundRobin([many]), hasLength(heroMax));
    });
  });

  group('heroSlides', () {
    test('walks through picks, newest, most reserved and school', () {
      final slides = heroSlides(
        ShowcaseData(
          picks: [pick('a', 's1'), pick('b', 's1'), pick('c', 's2')],
          newest: [book('n')],
          top: [TopBook(book: book('t'), reservedCount: 4)],
          school: [book('e')],
        ),
      );

      expect(slides.map((s) => s.collection), [
        ShowcaseCollection.picks,
        ShowcaseCollection.newest,
        ShowcaseCollection.top,
        ShowcaseCollection.school,
        ShowcaseCollection.picks,
        ShowcaseCollection.picks,
      ]);
      // Picks of different stores alternate.
      expect(slides[0].storeId, 's1');
      expect(slides[4].storeId, 's2');
      expect(
        (slides[0].note, slides[0].price, slides[0].stock),
        ('Nota a', 99.0, 2),
      );
    });

    test('leaves out newest and school books that are sold out', () {
      final slides = heroSlides(
        ShowcaseData(
          newest: [book('n', stock: 0), book('m')],
          school: [book('e', stock: 0)],
          top: [
            for (final id in ['t', 'u', 'v'])
              TopBook(book: book(id), reservedCount: 1),
          ],
        ),
      );

      expect(slides.map((s) => s.book.id), ['m', 't', 'u', 'v']);
      expect(slides[0].collection, ShowcaseCollection.newest);
      expect((slides[0].price, slides[0].stock), (100.0, 3));
    });

    test('falls back to books in stock when there are no showcases', () {
      final slides = heroSlides(
        ShowcaseData(catalog: [book('x'), book('y', stock: 0), book('z')]),
      );

      expect(slides.map((s) => (s.collection, s.book.id)), [
        (ShowcaseCollection.stock, 'x'),
        (ShowcaseCollection.stock, 'z'),
      ]);
    });

    test('is empty when there is nothing at all', () {
      expect(heroSlides(const ShowcaseData()), isEmpty);
    });
  });

  group('shelfItems', () {
    test('alternates stores and keeps at most 8 picks', () {
      final picks = [
        for (final id in ['1a', '2a', '3a', '4b', '5c', '6a', '7a', '8b'])
          pick(id, id.substring(id.length - 1)),
        pick('9b', 'b'),
        pick('10a', 'a'),
      ];

      final shelf = shelfItems(picks, const []);

      expect(shelf.title, 'Selección del librero');
      expect(shelf.items, hasLength(8));
      expect(shelf.items.take(3).map((i) => i.storeName), [
        'Tienda a',
        'Tienda b',
        'Tienda c',
      ]);
    });

    test('becomes "Recomendados" with the most reserved books', () {
      final top = [
        TopBook(book: book('1a'), reservedCount: 3),
        TopBook(book: book('x', price: 50), reservedCount: 1),
      ];

      final shelf = shelfItems([pick('1a', 'a')], top);

      expect(shelf.title, 'Recomendados');
      expect(shelf.items.map((i) => i.book.id), ['1a', 'x']);
      expect(shelf.items.last.price, 50);
    });

    test('is empty without picks or top books', () {
      expect(shelfItems(const [], const []).items, isEmpty);
    });
  });

  group('ready notice', () {
    final now = DateTime.parse('2026-12-02T12:00:00Z');

    test('orders active reservations by expiry', () {
      final items = [
        reservation('a', const Pending(), '2026-12-05T00:00:00Z'),
        reservation('b', const Delivered(), '2026-12-01T00:00:00Z'),
        reservation('c', const Confirmed(), '2026-12-03T00:00:00Z'),
      ];

      expect(activeReservations(items).map((r) => r.id), ['c', 'a']);
    });

    test('says how long a reservation has left', () {
      String left(String iso) => timeLeft(DateTime.parse(iso), now);

      expect(left('2026-12-02T12:30:00Z'), 'Vence en 30 min');
      expect(left('2026-12-02T12:00:20Z'), 'Vence en 1 min');
      expect(left('2026-12-03T05:00:00Z'), 'Vence en 17 h');
      expect(left('2026-12-06T12:00:00Z'), 'Vence en 4 días');
      expect(left('2026-12-01T12:00:00Z'), 'Venció');
    });

    test('a confirmed one is ready in its store', () {
      final notice = readyNotice([
        reservation('a', const Pending(), '2026-12-02T13:00:00Z'),
        reservation('c', const Confirmed(), '2026-12-03T05:00:00Z'),
      ], now);

      expect(notice?.ready, isTrue);
      expect(
        notice?.text,
        'Tu apartado de Libro c está listo en Librería Azalea. '
        'Vence en 17 h.',
      );
    });

    test('pending ones wait for the store, one or many', () {
      final one = readyNotice([
        reservation('a', const Pending(), '2026-12-05T00:00:00Z'),
      ], now);
      final two = readyNotice([
        reservation('a', const Pending(), '2026-12-05T00:00:00Z'),
        reservation('b', const Pending(), '2026-12-06T00:00:00Z'),
      ], now);

      expect(one?.ready, isFalse);
      expect(
        one?.text,
        'Tu apartado de Libro a espera que la librería lo confirme.',
      );
      expect(
        two?.text,
        'Tienes 2 apartados esperando que la librería los confirme.',
      );
    });

    test('nothing when there are no active reservations', () {
      expect(
        readyNotice([
          reservation('b', const Cancelled(), '2026-12-01T00:00:00Z'),
        ], now),
        isNull,
      );
    });
  });
}
