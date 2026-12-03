/// Sizes of an Open Library cover: S (thumbnails), M (lists), L (detail).
enum CoverSize { small, medium, large }

final _openLibrary = RegExp(
  r'^https://covers\.openlibrary\.org/b/id/(\d+)-[SML]\.jpg$',
);

/// Cover saved in the API (`book.cover_url`), same rule as the web
/// (`storedCover` in covers.js): only `https://` URLs are used; an Open
/// Library one is rewritten to the requested [size]; anything else, empty
/// or unsafe gives null and the app draws its own cover instead.
String? storedCoverUrl(Object? coverUrl, {CoverSize size = CoverSize.medium}) {
  final url = coverUrl is String ? coverUrl.trim() : '';
  if (!url.startsWith('https://')) return null;
  final match = _openLibrary.firstMatch(url);
  if (match == null) return url;
  final letter = switch (size) {
    CoverSize.small => 'S',
    CoverSize.medium => 'M',
    CoverSize.large => 'L',
  };
  // default=false makes Open Library answer 404 instead of a 1x1 pixel
  // when it has no image, so the drawn cover stays.
  return 'https://covers.openlibrary.org/b/id/${match.group(1)}-$letter.jpg'
      '?default=false';
}
