import 'dart:async';

import 'package:bookia_mobile/app/router.dart';
import 'package:bookia_mobile/app/theme/app_colors.dart';
import 'package:bookia_mobile/app/theme/app_spacing.dart';
import 'package:bookia_mobile/core/covers/stored_cover.dart';
import 'package:bookia_mobile/core/widgets/book_cover.dart';
import 'package:bookia_mobile/features/books/presentation/widgets/offer_tile.dart';
import 'package:bookia_mobile/features/home/domain/entities/showcase.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Big rotating showcase at the top of Inicio, as on the web: one book per
/// slide from the librero picks, newest, most reserved and school books.
/// It moves on its own every few seconds, stops after a touch or the pause
/// button, and never starts by itself when the phone asks for less motion.
class HeroCarousel extends StatefulWidget {
  const HeroCarousel({required this.slides, super.key});

  final List<HeroSlide> slides;

  static const interval = Duration(milliseconds: 6500);
  static const height = 300.0;

  @override
  State<HeroCarousel> createState() => _HeroCarouselState();
}

class _HeroCarouselState extends State<HeroCarousel> {
  final _pages = PageController();
  Timer? _timer;
  int _index = 0;
  bool? _playing;

  int get _total => widget.slides.length;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _playing ??= !MediaQuery.disableAnimationsOf(context);
    _schedule();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pages.dispose();
    super.dispose();
  }

  void _schedule() {
    _timer?.cancel();
    if (_playing != true || _total < 2) return;
    _timer = Timer.periodic(HeroCarousel.interval, (_) => _go(1));
  }

  void _go(int step) {
    if (!_pages.hasClients) return;
    final next = (_index + step + _total) % _total;
    unawaited(
      _pages.animateToPage(
        next,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeInOut,
      ),
    );
  }

  void _setPlaying(bool playing) {
    setState(() => _playing = playing);
    _schedule();
  }

  @override
  Widget build(BuildContext context) {
    if (_total == 0) return const SizedBox.shrink();
    return Semantics(
      container: true,
      label: 'Destacados de las librerías',
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.espresso,
          borderRadius: BorderRadius.circular(16),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            SizedBox(
              height: HeroCarousel.height,
              child: NotificationListener<ScrollStartNotification>(
                onNotification: (n) {
                  if (n.dragDetails != null && _playing == true) {
                    _setPlaying(false);
                  }
                  return false;
                },
                child: PageView.builder(
                  controller: _pages,
                  itemCount: _total,
                  onPageChanged: (i) => setState(() => _index = i),
                  itemBuilder: (_, i) => _Slide(slide: widget.slides[i]),
                ),
              ),
            ),
            if (_total > 1) _controls(context),
          ],
        ),
      ),
    );
  }

  Widget _controls(BuildContext context) {
    const color = Colors.white;
    return Container(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: Colors.white24)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
      child: Row(
        children: [
          const SizedBox(width: AppSpacing.sm),
          Text(
            '${_index + 1} / $_total',
            style: Theme.of(context).textTheme.labelLarge
                ?.copyWith(color: AppColors.gold),
          ),
          const Spacer(),
          IconButton(
            color: color,
            tooltip: 'Anterior',
            icon: const Icon(Icons.chevron_left),
            onPressed: () => _go(-1),
          ),
          IconButton(
            color: color,
            tooltip: _playing == true ? 'Pausar' : 'Reproducir',
            icon: Icon(_playing == true ? Icons.pause : Icons.play_arrow),
            onPressed: () => _setPlaying(_playing != true),
          ),
          IconButton(
            color: color,
            tooltip: 'Siguiente',
            icon: const Icon(Icons.chevron_right),
            onPressed: () => _go(1),
          ),
        ],
      ),
    );
  }
}

class _Slide extends StatelessWidget {
  const _Slide({required this.slide});

  final HeroSlide slide;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final book = slide.book;
    final price = slide.price;
    void open() => context.push<void>(AppRoutes.book(book.id));
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.md,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: open,
            child: BookCover(
              title: book.title,
              author: book.author,
              genre: book.genre,
              coverUrl: book.coverUrl,
              width: 96,
              size: CoverSize.large,
            ),
          ),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  slide.collection.label.toUpperCase(),
                  style: text.labelMedium?.copyWith(
                    color: AppColors.gold,
                    letterSpacing: 1,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  book.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: text.titleLarge?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    height: 1.15,
                  ),
                ),
                if (book.author.isNotEmpty)
                  Text(
                    book.author,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodyMedium?.copyWith(color: AppColors.sand),
                  ),
                if (slide.note case final note?) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    '“$note”',
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodyMedium?.copyWith(
                      color: Colors.white,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                  // On its own line so a long store name is never cut off.
                  if (slide.storeName case final store?)
                    Text(
                      '— $store',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodySmall?.copyWith(color: AppColors.sand),
                    ),
                ],
                const Spacer(),
                if (price != null)
                  Text(
                    slide.collection == ShowcaseCollection.picks
                        ? mxn.format(price)
                        : 'desde ${mxn.format(price)}',
                    style: text.titleMedium?.copyWith(color: Colors.white),
                  ),
                if (slide.stock > 0)
                  Text(
                    slide.stock == 1
                        ? '1 disponible'
                        : '${slide.stock} disponibles',
                    style: text.bodySmall?.copyWith(color: AppColors.sand),
                  ),
                const SizedBox(height: AppSpacing.sm),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.background,
                    foregroundColor: AppColors.primaryDark,
                  ),
                  onPressed: open,
                  child: const Text('Ver dónde lo tienen'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
