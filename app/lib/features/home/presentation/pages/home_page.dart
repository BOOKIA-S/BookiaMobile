import 'package:bookia_mobile/app/router.dart';
import 'package:bookia_mobile/app/theme/app_colors.dart';
import 'package:bookia_mobile/app/theme/app_spacing.dart';
import 'package:bookia_mobile/features/home/presentation/controllers/showcase_controller.dart';
import 'package:bookia_mobile/features/home/presentation/widgets/genre_chips.dart';
import 'package:bookia_mobile/features/home/presentation/widgets/hero_carousel.dart';
import 'package:bookia_mobile/features/home/presentation/widgets/most_searched_carousel.dart';
import 'package:bookia_mobile/features/home/presentation/widgets/nearby_stores_section.dart';
import 'package:bookia_mobile/features/home/presentation/widgets/ready_notice_banner.dart';
import 'package:bookia_mobile/features/home/presentation/widgets/showcase_shelves.dart';
import 'package:bookia_mobile/features/search/presentation/search_query.dart';
import 'package:bookia_mobile/features/search/presentation/widgets/recent_searches_chips.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Screen 03 Inicio, laid out like the web: the question BOOKIA answers,
/// the search bar, the reader's reservation, the carousel of what the
/// stores recommend, genres, the librero shelf, the most reserved books,
/// the most searched and the nearby stores.
class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  void _search(BuildContext context, Map<String, String> query) => context.go(
    Uri(path: AppRoutes.search, queryParameters: query).toString(),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    // A showcase that fails or is empty just leaves its place out.
    final showcase = ref.watch(showcaseProvider);
    final data = showcase.value;
    return Scaffold(
      appBar: AppBar(title: const Text('Inicio')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          Text('¿Quién lo tiene en Huauchinango?', style: text.headlineSmall),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Precio y existencias de las librerías del centro, en un solo '
            'lugar.',
            style: text.bodyMedium,
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Título, autor o ISBN',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: IconButton(
                icon: const Icon(Icons.qr_code_scanner),
                tooltip: 'Escanear ISBN',
                onPressed: () => context.push<void>(AppRoutes.scan),
              ),
            ),
            onSubmitted: (q) {
              if (q.trim().isNotEmpty) _search(context, {'q': q.trim()});
            },
          ),
          RecentSearchesChips(
            onSelected: (s) => _search(
              context,
              searchQueryParams((q: s.q, filters: s.filters)),
            ),
          ),
          const ReadyNoticeBanner(),
          const SizedBox(height: AppSpacing.lg),
          if (showcase.isLoading && data == null)
            Container(
              height: HeroCarousel.height,
              decoration: BoxDecoration(
                color: AppColors.espresso.withValues(alpha: 0.85),
                borderRadius: BorderRadius.circular(16),
              ),
            )
          else if (data != null && data.slides.isNotEmpty)
            HeroCarousel(slides: data.slides),
          const SizedBox(height: AppSpacing.xl),
          Text('Géneros', style: text.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          GenreChips(onSelected: (g) => _search(context, {'genre': g})),
          if (data != null && data.shelf.items.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xl),
            PicksShelf(shelf: data.shelf),
          ],
          if (data != null && data.top.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xl),
            TopBooksRow(top: data.top),
          ],
          const SizedBox(height: AppSpacing.xl),
          Text('Más buscados', style: text.titleMedium),
          const SizedBox(height: AppSpacing.xs),
          const MostSearchedCarousel(),
          const SizedBox(height: AppSpacing.xl),
          Text('Librerías cerca de ti', style: text.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          const NearbyStoresSection(),
        ],
      ),
    );
  }
}
