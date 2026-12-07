import 'package:bookia_mobile/core/widgets/book_cover.dart';
import 'package:bookia_mobile/features/books/data/dto/book_dto.dart';
import 'package:bookia_mobile/features/books/data/mappers/book_mapper.dart';
import 'package:bookia_mobile/features/search/data/dto/book_summary_dto.dart';
import 'package:bookia_mobile/features/search/data/mappers/book_summary_mapper.dart';
import 'package:bookia_mobile/features/stores/data/dto/store_detail_dto.dart';
import 'package:bookia_mobile/features/stores/data/mappers/store_detail_mapper.dart';
import 'package:bookia_mobile/features/stores/domain/entities/store.dart';
import 'package:bookia_mobile/features/stores/presentation/widgets/store_offer_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _bookJson({Object? cover}) => {
  '_id': 'b1',
  'title': 'Aura',
  'author': 'Carlos Fuentes',
  'genre': 'Novela',
  'cover_url': cover,
  'offers': [
    {
      '_id': 'o1',
      'price': 139,
      'stock': 5,
      'store': {'_id': 's1', 'name': 'Librería Azalea'},
    },
  ],
};

Future<void> _pump(WidgetTester tester, Widget child) => tester.pumpWidget(
  MaterialApp(
    home: Scaffold(body: Center(child: child)),
  ),
);

void main() {
  group('book data', () {
    test('the book keeps its cover; an empty one becomes null', () {
      final book = BookDto.fromJson(
        _bookJson(cover: 'https://covers.openlibrary.org/b/id/1-L.jpg'),
      ).toEntity();
      expect(book.coverUrl, 'https://covers.openlibrary.org/b/id/1-L.jpg');
      expect(
        BookDto.fromJson(_bookJson(cover: '')).toEntity().coverUrl,
        isNull,
      );
    });

    test('the store catalog keeps the librarian note (GET /stores/:id)', () {
      StoreOffer offer(Object? note) => StoreOfferDto.fromJson({
        '_id': 'o1',
        'price': 139,
        'stock': 5,
        'is_available': true,
        'featured_note': note,
        'book': {'_id': 'b1', 'title': 'Aura', 'author': 'Carlos Fuentes'},
      }).toEntity();

      expect(
        offer(' Una novela corta para leer de una sentada. ').featuredNote,
        'Una novela corta para leer de una sentada.',
      );
      expect(offer('').featuredNote, isNull);
      expect(offer(null).featuredNote, isNull);
      expect(
        offer('Nota').copyWith(stock: 2).featuredNote,
        'Nota',
        reason: 'editing the stock keeps the note',
      );
    });

    test('a search result carries cover and genre', () {
      final summary = BookSummaryDto.fromJson(
        _bookJson(cover: 'https://img.example.com/aura.jpg'),
      ).toEntity();
      expect(summary.coverUrl, 'https://img.example.com/aura.jpg');
      expect(summary.genre, 'Novela');
    });
  });

  group('BookCover', () {
    testWidgets('draws a cover and loads the saved image over it', (
      tester,
    ) async {
      await _pump(
        tester,
        const BookCover(
          title: 'Aura',
          author: 'Carlos Fuentes',
          genre: 'Novela',
          coverUrl: 'https://covers.openlibrary.org/b/id/1-L.jpg',
          width: 90,
        ),
      );
      expect(find.byType(DrawnCover), findsOneWidget);
      final image = tester.widget<Image>(find.byType(Image));
      expect(
        (image.image as ResizeImage).imageProvider,
        isA<NetworkImage>().having(
          (i) => i.url,
          'url',
          'https://covers.openlibrary.org/b/id/1-M.jpg?default=false',
        ),
      );
      expect(tester.getSize(find.byType(BookCover)), const Size(90, 135));
      expect(find.bySemanticsLabel('Portada de Aura'), findsOneWidget);
    });

    testWidgets('without a safe URL only the drawn cover is shown', (
      tester,
    ) async {
      await _pump(
        tester,
        const BookCover(
          title: 'Aura',
          coverUrl: 'http://insecure.example.com/a.jpg',
          width: 60,
        ),
      );
      expect(find.byType(DrawnCover), findsOneWidget);
      expect(find.byType(Image), findsNothing);
    });
  });

  testWidgets('a store offer shows the note of the librarian', (tester) async {
    await _pump(
      tester,
      const StoreOfferTile(
        offer: StoreOffer(
          id: 'o1',
          bookId: 'b1',
          title: 'Aura',
          author: 'Carlos Fuentes',
          price: 139,
          stock: 5,
          isAvailable: true,
          featuredNote: 'Para leer de una sentada.',
        ),
      ),
    );
    expect(
      find.text('Nota del librero: “Para leer de una sentada.”'),
      findsOneWidget,
    );
  });
}
