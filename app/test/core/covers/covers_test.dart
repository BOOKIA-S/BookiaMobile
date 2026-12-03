import 'dart:math' as math;

import 'package:bookia_mobile/core/covers/genre_style.dart';
import 'package:bookia_mobile/core/covers/stored_cover.dart';
import 'package:flutter_test/flutter_test.dart';

double _luminance(int color) {
  double channel(int shift) {
    final c = ((color >> shift) & 0xFF) / 255;
    return c <= 0.03928
        ? c / 12.92
        : math.pow((c + 0.055) / 1.055, 2.4).toDouble();
  }

  return 0.2126 * channel(16) + 0.7152 * channel(8) + 0.0722 * channel(0);
}

double _contrast(int a, int b) {
  final la = _luminance(a);
  final lb = _luminance(b);
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  group('storedCoverUrl', () {
    const openLibrary = 'https://covers.openlibrary.org/b/id/4918600-L.jpg';

    test('reads an Open Library cover and picks the size', () {
      expect(
        storedCoverUrl(openLibrary),
        'https://covers.openlibrary.org/b/id/4918600-M.jpg?default=false',
      );
      expect(
        storedCoverUrl(openLibrary, size: CoverSize.large),
        'https://covers.openlibrary.org/b/id/4918600-L.jpg?default=false',
      );
    });

    test('keeps other https URLs and ignores empty or unsafe values', () {
      expect(
        storedCoverUrl(' https://img.example.com/aura.jpg '),
        'https://img.example.com/aura.jpg',
      );
      expect(storedCoverUrl(''), isNull);
      expect(storedCoverUrl(null), isNull);
      expect(storedCoverUrl('http://img.example.com/aura.jpg'), isNull);
      expect(storedCoverUrl('javascript:alert(1)'), isNull);
      expect(storedCoverUrl(42), isNull);
    });
  });

  group('GenreStyle', () {
    test('keeps every tone at 4.5:1 or more with its text (WCAG AA)', () {
      for (final genre in [...GenreStyle.knownGenres, 'Desconocido']) {
        final style = GenreStyle.tones(genre);
        for (final tone in style.tones) {
          expect(
            _contrast(tone, style.text),
            greaterThanOrEqualTo(4.5),
            reason: genre,
          );
        }
      }
    });

    test('matches genres without accents or case and falls back', () {
      expect(
        GenreStyle.tones('Clásico').tones,
        GenreStyle.tones('clasico').tones,
      );
      expect(GenreStyle.tones('TEXTO ESCOLAR').tones.first, 0xFF2F5D8A);
      expect(GenreStyle.tones('').tones.first, 0xFF6F3C1C);
      expect(GenreStyle.tones(null).tones.first, 0xFF6F3C1C);
    });

    test('is stable for a title and varies across titles of a genre', () {
      final aura = GenreStyle.coverColors(title: 'Aura', genre: 'Novela');
      expect(GenreStyle.coverColors(title: 'Aura', genre: 'Novela'), aura);
      final tones = {
        for (final title in [
          'Aura',
          'Rayuela',
          'Pedro Páramo',
          'Balún Canán',
          'Cien años de soledad',
        ])
          GenreStyle.coverColors(title: title, genre: 'Novela').background,
      };
      expect(tones.length, greaterThan(1));
    });

    test('shades toward black', () {
      expect(GenreStyle.shade(0xFFFFFFFF, 0.5), 0xFF808080);
      expect(GenreStyle.shade(0xFFA8442A, 0), 0xFFA8442A);
    });
  });
}
