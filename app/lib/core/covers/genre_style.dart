/// Colors of the drawn book covers, one hue per genre with three tones; the
/// title picks the tone so a row of novels is not one flat wall. Same
/// palette as the web (genreStyle.js); every tone keeps 4.5:1 or more
/// against its text color (WCAG AA). Colors are 0xAARRGGBB integers so
/// this file needs no Flutter import.
abstract final class GenreStyle {
  static const cream = 0xFFFBF3EA;
  static const ink = 0xFF2B2118;

  static const _genres = <String, (int, int)>{
    'novela': (0xFFA8442A, cream),
    'cuento': (0xFF4F7A4A, cream),
    'ensayo': (0xFF2F4A63, cream),
    'clasico': (0xFF6E2A3A, cream),
    'texto escolar': (0xFF2F5D8A, cream),
    'infantil': (0xFFD9A066, ink),
    'juvenil': (0xFF5B3A6B, cream),
    'biografia': (0xFF6F3C1C, cream),
    'referencia': (0xFF4A4F55, cream),
    'poesia': (0xFF7A4A6B, cream),
    'historia': (0xFF5E5130, cream),
  };
  static const _fallback = (0xFF6F3C1C, cream);

  static const _accents = {
    'á': 'a',
    'é': 'e',
    'í': 'i',
    'ó': 'o',
    'ú': 'u',
    'ü': 'u',
    'ñ': 'n',
  };

  static String _normalize(String? text) => (text ?? '')
      .toLowerCase()
      .trim()
      .split('')
      .map((c) => _accents[c] ?? c)
      .join();

  /// Mixes [color] toward black by [amount] (0-1).
  static int shade(int color, double amount) {
    int channel(int shift) =>
        (((color >> shift) & 0xFF) * (1 - amount)).round();
    return 0xFF000000 | channel(16) << 16 | channel(8) << 8 | channel(0);
  }

  /// The three tones of [genre] and the text color that goes on them.
  static ({List<int> tones, int text}) tones(String? genre) {
    final (base, text) = _genres[_normalize(genre)] ?? _fallback;
    // Light backgrounds with dark text only get slightly darker.
    final steps = text == ink ? [0.0, 0.05, 0.1] : [0.0, 0.12, 0.22];
    return (tones: [for (final s in steps) shade(base, s)], text: text);
  }

  /// Background and text of one book: genre hue, tone chosen by the title.
  static ({int background, int text}) coverColors({
    required String title,
    String? genre,
  }) {
    final style = tones(genre);
    var hash = 0;
    for (final unit in title.codeUnits) {
      hash = (hash * 31 + unit) & 0xFFFFFFFF;
    }
    return (
      background: style.tones[hash % style.tones.length],
      text: style.text,
    );
  }

  /// Genres with their own hue (for tests and the genre chips).
  static Iterable<String> get knownGenres => _genres.keys;
}
