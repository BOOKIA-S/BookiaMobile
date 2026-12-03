import 'package:bookia_mobile/core/covers/genre_style.dart';
import 'package:bookia_mobile/core/covers/stored_cover.dart';
import 'package:flutter/material.dart';

/// Book cover in a fixed 2:3 frame, like the web BookCover: a cover drawn
/// from the book data (genre color, title, author) is always there, and the
/// real image saved in the API fades in over it once it has loaded. Without
/// a network or an image, the drawn cover stays.
class BookCover extends StatelessWidget {
  const BookCover({
    required this.title,
    required this.width,
    this.author = '',
    this.genre,
    this.coverUrl,
    this.size = CoverSize.medium,
    super.key,
  });

  final String title;
  final String author;
  final String? genre;

  /// `cover_url` of the API, as it came.
  final String? coverUrl;
  final double width;
  final CoverSize size;

  @override
  Widget build(BuildContext context) {
    final url = storedCoverUrl(coverUrl, size: size);
    return Semantics(
      image: true,
      label: 'Portada de $title',
      child: ExcludeSemantics(
        child: SizedBox(
          width: width,
          height: width * 1.5,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: Stack(
              fit: StackFit.expand,
              children: [
                DrawnCover(title: title, author: author, genre: genre),
                if (url != null)
                  Image.network(
                    url,
                    fit: BoxFit.cover,
                    alignment: Alignment.topCenter,
                    cacheWidth: (width * 3).round(),
                    frameBuilder: (_, child, frame, sync) => AnimatedOpacity(
                      opacity: sync || frame != null ? 1 : 0,
                      duration: const Duration(milliseconds: 300),
                      child: child,
                    ),
                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                  ),
                // Hairline so covers of different printings sit together.
                const DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border.fromBorderSide(
                      BorderSide(color: Color(0x14000000)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The cover drawn from the data: spine shadow, genre, title and author.
class DrawnCover extends StatelessWidget {
  const DrawnCover({
    required this.title,
    required this.author,
    this.genre,
    super.key,
  });

  final String title;
  final String author;
  final String? genre;

  @override
  Widget build(BuildContext context) {
    final colors = GenreStyle.coverColors(title: title, genre: genre);
    final fg = Color(colors.text);
    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth;
        return DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Color.alphaBlend(
                  const Color(0x38000000),
                  Color(colors.background),
                ),
                Color(colors.background),
              ],
              stops: const [0, 0.07],
            ),
          ),
          child: Padding(
            padding: EdgeInsets.all(w * 0.08),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(height: 3, color: fg.withValues(alpha: 0.6)),
                if (genre != null && w >= 72) ...[
                  SizedBox(height: w * 0.03),
                  _Label(
                    genre!.toUpperCase(),
                    maxLines: 1,
                    style: TextStyle(
                      color: fg.withValues(alpha: 0.85),
                      fontSize: (w * 0.065).clamp(8, 12),
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.2,
                    ),
                  ),
                ],
                SizedBox(height: w * 0.07),
                _Label(
                  title,
                  maxLines: 4,
                  style: TextStyle(
                    color: fg,
                    fontFamily: 'serif',
                    fontSize: (w * 0.105).clamp(10, 26),
                    fontWeight: FontWeight.w600,
                    height: 1.12,
                  ),
                ),
                const Spacer(),
                _Label(
                  author,
                  maxLines: 1,
                  style: TextStyle(
                    color: fg.withValues(alpha: 0.9),
                    fontSize: (w * 0.07).clamp(8, 14),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Text painted on the drawn cover. It is decoration (the page shows the
/// title and author as real text), so it is a plain RichText that screen
/// readers and text finders skip.
class _Label extends StatelessWidget {
  const _Label(this.text, {required this.maxLines, required this.style});

  final String text;
  final int maxLines;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => RichText(
    maxLines: maxLines,
    overflow: TextOverflow.ellipsis,
    textScaler: MediaQuery.textScalerOf(context),
    text: TextSpan(text: text, style: style),
  );
}
