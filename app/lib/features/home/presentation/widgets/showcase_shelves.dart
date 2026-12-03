import 'package:bookia_mobile/app/router.dart';
import 'package:bookia_mobile/app/theme/app_spacing.dart';
import 'package:bookia_mobile/core/widgets/book_cover.dart';
import 'package:bookia_mobile/core/widgets/brand.dart';
import 'package:bookia_mobile/features/books/presentation/widgets/offer_tile.dart';
import 'package:bookia_mobile/features/home/domain/entities/showcase.dart';
import 'package:bookia_mobile/features/search/domain/entities/book_summary.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// "Selección del librero" (or "Recomendados"): covers with the note of
/// the store that recommends each book. Nothing when it is empty.
class PicksShelf extends StatelessWidget {
  const PicksShelf({required this.shelf, super.key});

  final Shelf shelf;

  @override
  Widget build(BuildContext context) {
    if (shelf.items.isEmpty) return const SizedBox.shrink();
    return _Row(
      title: shelf.title,
      note: shelf.title == 'Recomendados'
          ? 'Lo que más se aparta en Huauchinango'
          : 'Libros que cada librería recomienda',
      height: 300,
      children: [
        for (final item in shelf.items)
          _CoverCard(
            book: item.book,
            lines: [
              if (item.note case final note?) '“$note”',
              ?item.storeName,
              if (item.price case final price?) mxn.format(price),
            ],
          ),
      ],
    );
  }
}

/// "Lo más apartado": the books reserved most this month, ranked.
class TopBooksRow extends StatelessWidget {
  const TopBooksRow({required this.top, super.key});

  final List<TopBook> top;

  @override
  Widget build(BuildContext context) {
    if (top.isEmpty) return const SizedBox.shrink();
    return _Row(
      title: 'Lo más apartado',
      note: 'Lo que más han apartado en Huauchinango este mes',
      height: 260,
      children: [
        for (final (i, t) in top.indexed)
          _CoverCard(
            book: t.book,
            rank: i + 1,
            lines: [
              t.book.author,
              if (t.book.minPrice case final price?)
                'desde ${mxn.format(price)}'
              else
                'Agotado',
            ],
          ),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.title,
    required this.note,
    required this.height,
    required this.children,
  });

  final String title;
  final String note;
  final double height;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionTitle(title),
        Text(note, style: text.bodySmall),
        const SizedBox(height: AppSpacing.sm),
        SizedBox(
          height: height,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: children.length,
            separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.md),
            itemBuilder: (_, i) => children[i],
          ),
        ),
      ],
    );
  }
}

class _CoverCard extends StatelessWidget {
  const _CoverCard({required this.book, required this.lines, this.rank});

  static const width = 120.0;

  final BookSummary book;
  final List<String> lines;
  final int? rank;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return SizedBox(
      width: width,
      child: InkWell(
        onTap: () => context.push<void>(AppRoutes.book(book.id)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                BookCover(
                  title: book.title,
                  author: book.author,
                  genre: book.genre,
                  coverUrl: book.coverUrl,
                  width: width,
                ),
                if (rank case final r?)
                  Positioned(
                    left: 6,
                    top: 6,
                    child: CircleAvatar(
                      radius: 13,
                      child: Text('$r', style: text.labelLarge),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              book.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: text.titleSmall,
            ),
            for (final line in lines)
              Text(
                line,
                maxLines: line.startsWith('“') ? 2 : 1,
                overflow: TextOverflow.ellipsis,
                style: text.bodySmall,
              ),
          ],
        ),
      ),
    );
  }
}
