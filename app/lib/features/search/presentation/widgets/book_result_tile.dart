import 'package:bookia_mobile/app/theme/app_colors.dart';
import 'package:bookia_mobile/app/theme/app_spacing.dart';
import 'package:bookia_mobile/core/utils/copies.dart';
import 'package:bookia_mobile/core/widgets/book_cover.dart';
import 'package:bookia_mobile/features/search/domain/entities/book_summary.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

final _mxn = NumberFormat.currency(locale: 'es_MX', symbol: r'$');

/// A result row: title, author, publisher, "desde $X", stores and copies.
class BookResultTile extends StatelessWidget {
  const BookResultTile({required this.book, this.onTap, super.key});

  final BookSummary book;

  /// Opens screen 07 for [book].
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final price = book.minPrice;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              BookCover(
                title: book.title,
                author: book.author,
                genre: book.genre,
                coverUrl: book.coverUrl,
                width: 56,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(book.title, style: text.titleMedium),
                    Text(
                      '${book.author} · ${book.publisher}',
                      style: text.bodySmall,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            price == null
                                ? 'Sin precio'
                                : 'desde ${_mxn.format(price)}',
                            style: text.titleSmall,
                          ),
                        ),
                        Flexible(child: AvailabilityBadge(book: book)),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class AvailabilityBadge extends StatelessWidget {
  const AvailabilityBadge({required this.book, super.key});

  final BookSummary book;

  @override
  Widget build(BuildContext context) {
    final (label, fg, bg) = switch (book.availability) {
      Availability.available => (
        '${formatCopies(book.totalStock)} en ${formatStores(book.storeCount)}',
        AppColors.success,
        AppColors.successContainer,
      ),
      Availability.low => (
        '${lastCopiesLabel(book.totalStock)} · ${formatStores(book.storeCount)}',
        AppColors.warning,
        AppColors.warningContainer,
      ),
      Availability.soldOut => (
        'Agotado',
        AppColors.textSecondary,
        AppColors.sand,
      ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(label, style: TextStyle(color: fg, fontSize: 12)),
    );
  }
}
