import 'package:bookia_mobile/core/error/failure.dart';
import 'package:bookia_mobile/core/network/api_client.dart';
import 'package:bookia_mobile/features/home/data/dto/book_filters_dto.dart';
import 'package:bookia_mobile/features/home/data/dto/showcase_dto.dart';
import 'package:bookia_mobile/features/home/domain/entities/showcase.dart';
import 'package:bookia_mobile/features/home/domain/repositories/home_repository.dart';

class HomeRepositoryImpl implements HomeRepository {
  const HomeRepositoryImpl(this._api);

  /// Genre of the "Para la escuela" collection, as on the web.
  static const schoolGenre = 'Texto escolar';

  final ApiClient _api;

  @override
  Future<List<String>> getGenres() async {
    final json = await _api.get<Map<String, dynamic>>('/books/filters');
    return BookFiltersDto.fromJson(json).genres;
  }

  @override
  Future<ShowcaseData> getShowcase() async {
    Failure? first;
    Future<Map<String, dynamic>> read(String path, Map<String, Object?> q) =>
        _api.get<Map<String, dynamic>>(path, query: q).catchError((Object e) {
          if (e is! Failure) throw e;
          first ??= e;
          return const <String, dynamic>{};
        });
    final bodies = await Future.wait([
      read('/books/picks', {'limit': 12}),
      read('/books', {'sort': 'newest', 'limit': 12}),
      read('/books/top', {'days': 30, 'limit': 10}),
      read('/books', {'genre': schoolGenre, 'limit': 12}),
      read('/books', {'limit': 20}),
    ]);
    final error = first;
    if (error != null && bodies.every((b) => b.isEmpty)) throw error;
    return ShowcaseData(
      picks: ShowcaseDto.picks(bodies[0]),
      newest: ShowcaseDto.books(bodies[1]),
      top: ShowcaseDto.top(bodies[2]),
      school: ShowcaseDto.books(bodies[3]),
      catalog: ShowcaseDto.books(bodies[4]),
    );
  }
}
