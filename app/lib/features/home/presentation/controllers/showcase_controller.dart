import 'package:bookia_mobile/features/home/domain/entities/showcase.dart';
import 'package:bookia_mobile/features/home/domain/usecases/showcase_rules.dart';
import 'package:bookia_mobile/features/home/presentation/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What the showcases of Inicio draw: carousel slides, the librero shelf
/// and the most reserved books.
class HomeShowcase {
  const HomeShowcase({
    required this.slides,
    required this.shelf,
    required this.top,
  });

  factory HomeShowcase.from(ShowcaseData data) => HomeShowcase(
    slides: heroSlides(data),
    shelf: shelfItems(data.picks, data.top),
    top: data.top,
  );

  final List<HeroSlide> slides;
  final Shelf shelf;
  final List<TopBook> top;
}

/// ViewModel (PAT-02) of the showcases of screen 03.
class ShowcaseController extends AsyncNotifier<HomeShowcase> {
  @override
  Future<HomeShowcase> build() async =>
      HomeShowcase.from(await ref.watch(homeRepositoryProvider).getShowcase());
}

final showcaseProvider =
    AsyncNotifierProvider.autoDispose<ShowcaseController, HomeShowcase>(
      ShowcaseController.new,
    );
