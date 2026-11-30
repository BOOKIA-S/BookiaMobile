import 'package:bookia_mobile/app/router.dart';
import 'package:bookia_mobile/app/theme/app_spacing.dart';
import 'package:bookia_mobile/features/reservations/presentation/formatters.dart';
import 'package:bookia_mobile/features/stores/domain/entities/store.dart';
import 'package:bookia_mobile/features/stores/presentation/widgets/store_offer_tile.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// "Catálogo" of screen 16: the offers of the store, each one opens
/// screen 17 to edit its price and stock.
class CatalogSection extends StatelessWidget {
  const CatalogSection({required this.offers, super.key});

  final List<StoreOffer> offers;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Catálogo (${offers.length})', style: text.titleMedium),
        const SizedBox(height: AppSpacing.sm),
        if (offers.isEmpty)
          const Text('Tu librería aún no tiene libros en el catálogo.')
        else
          for (final offer in offers)
            Card(
              margin: const EdgeInsets.only(bottom: AppSpacing.md),
              child: ListTile(
                title: Text(offer.title),
                subtitle: Text('${offer.author} · ${mxn.format(offer.price)}'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    StockBadge(offer: offer),
                    const SizedBox(width: AppSpacing.sm),
                    const Icon(Icons.edit_outlined),
                  ],
                ),
                onTap: () => context.push(AppRoutes.staffOffer(offer.id)),
              ),
            ),
      ],
    );
  }
}
