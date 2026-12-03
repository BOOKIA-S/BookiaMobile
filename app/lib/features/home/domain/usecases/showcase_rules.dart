import 'package:bookia_mobile/features/home/domain/entities/showcase.dart';
import 'package:bookia_mobile/features/search/domain/entities/book_summary.dart';

/// Rules of the showcases of Inicio, the same as heroSlides.js and
/// homeSections.js of the web.

/// Most slides the carousel shows.
const heroMax = 8;
const shelfMax = 8;
const shelfMinPicks = 3;

/// Picks of all stores, one store at a time, so five picks of one store
/// never come in a row.
List<LibrarianPick> interleaveByStore(List<LibrarianPick> picks) {
  final queues = <String, List<LibrarianPick>>{};
  for (final pick in picks) {
    (queues[pick.storeId] ??= []).add(pick);
  }
  final result = <LibrarianPick>[];
  while (result.length < picks.length) {
    for (final queue in queues.values) {
      if (queue.isNotEmpty) result.add(queue.removeAt(0));
    }
  }
  return result;
}

/// Takes one slide from each list in turn until [max], skipping books
/// already taken.
List<HeroSlide> roundRobin(List<List<HeroSlide>> lists, {int max = heroMax}) {
  final queues = [
    for (final list in lists) [...list],
  ];
  final seen = <String>{};
  final result = <HeroSlide>[];
  while (result.length < max && queues.any((q) => q.isNotEmpty)) {
    for (final queue in queues) {
      if (result.length >= max) break;
      while (queue.isNotEmpty) {
        final slide = queue.removeAt(0);
        if (!seen.add(slide.book.id)) continue;
        result.add(slide);
        break;
      }
    }
  }
  return result;
}

List<HeroSlide> Function(List<BookSummary>) _from(ShowcaseCollection c) =>
    (books) => [
      for (final b in books)
        HeroSlide(
          collection: c,
          book: b,
          price: b.minPrice,
          stock: b.totalStock,
        ),
    ];

List<BookSummary> _withStock(List<BookSummary> books) =>
    books.where((b) => b.totalStock > 0).toList();

/// The slides of the carousel: picks, newest, most reserved and school in
/// turns; with fewer than three, topped up with books in stock.
List<HeroSlide> heroSlides(ShowcaseData data) {
  final picks = [
    for (final p in interleaveByStore(data.picks))
      HeroSlide(
        collection: ShowcaseCollection.picks,
        book: p.book,
        note: p.note,
        storeName: p.storeName,
        storeId: p.storeId,
        price: p.price,
        stock: p.stock,
      ),
  ];
  final slides = roundRobin([
    picks,
    _from(ShowcaseCollection.newest)(_withStock(data.newest)),
    _from(ShowcaseCollection.top)([for (final t in data.top) t.book]),
    _from(ShowcaseCollection.school)(_withStock(data.school)),
  ]);
  if (slides.length >= 3) return slides;
  return roundRobin([
    slides,
    _from(ShowcaseCollection.stock)(_withStock(data.catalog)),
  ]);
}

/// What the shelf shows: the librero picks, topped up with the most
/// reserved books when the stores have fewer than three picks.
Shelf shelfItems(List<LibrarianPick> picks, List<TopBook> top) {
  final items = [
    for (final p in interleaveByStore(picks).take(shelfMax))
      ShelfItem(
        key: p.id,
        book: p.book,
        note: p.note,
        storeName: p.storeName,
        price: p.price,
      ),
  ];
  final fromPicks = items.length >= shelfMinPicks;
  if (!fromPicks) {
    final seen = {for (final i in items) i.book.id};
    for (final t in top) {
      if (items.length >= shelfMax) break;
      if (seen.contains(t.book.id)) continue;
      items.add(
        ShelfItem(
          key: 'top-${t.book.id}',
          book: t.book,
          price: t.book.minPrice,
        ),
      );
    }
  }
  return Shelf(
    items: items,
    title: fromPicks ? 'Selección del librero' : 'Recomendados',
  );
}
