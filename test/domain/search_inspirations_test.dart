import 'package:flutter_test/flutter_test.dart';
import 'package:inspiracion_sud/core/constants/category_constants.dart';
import 'package:inspiracion_sud/domain/entities/inspiration.dart';
import 'package:inspiracion_sud/domain/entities/inspiration_filter.dart';
import 'package:inspiracion_sud/domain/repositories/inspiration_repository.dart';
import 'package:inspiracion_sud/domain/usecases/search_inspirations.dart';

class _FakeRepository implements InspirationRepository {
  _FakeRepository(this.items);

  final List<Inspiration> items;

  @override
  Future<List<Inspiration>> fetchInspirations({String? overrideUrl}) async =>
      items;

  @override
  Future<List<Inspiration>> getCachedInspirations() async => items;

  @override
  Future<Inspiration> getFeaturedOfTheDay() async => items.first;

  @override
  Future<List<Inspiration>> search(InspirationFilter filter) async {
    return items.where((i) {
      if (filter.category != null && i.category != filter.category) {
        return false;
      }
      final query = filter.query?.toLowerCase();
      if (query != null && query.isNotEmpty) {
        if (!i.title.toLowerCase().contains(query) &&
            !i.message.toLowerCase().contains(query) &&
            !i.category.label.toLowerCase().contains(query)) {
          return false;
        }
      }
      return true;
    }).toList();
  }

  @override
  Future<Set<String>> getFavoriteIds() async => const {};

  @override
  Future<bool> toggleFavorite(String id) async => true;

  @override
  Future<List<Inspiration>> getFavorites() async => const [];

  @override
  List<Inspiration> getLatestByCategory() {
    final byCat = <String, Inspiration>{};
    for (final i in items) {
      final current = byCat[i.category.label];
      if (current == null ||
          i.publishedAt.isAfter(current.publishedAt)) {
        byCat[i.category.label] = i;
      }
    }
    return byCat.values.toList();
  }

  @override
  Future<void> clearCache() async {}
}

void main() {
  final inspirations = [
    Inspiration(
      id: '1',
      title: 'La fe en Cristo',
      message: 'Fe y confianza',
      imageUrl: 'https://example.com/1.webp',
      thumbnailUrl: 'https://example.com/1-thumb.webp',
      category: InspirationCategory.faith,
      publishedAt: DateTime(2025, 1, 1),
    ),
    Inspiration(
      id: '2',
      title: 'La familia eterna',
      message: 'El amor familiar',
      imageUrl: 'https://example.com/2.webp',
      thumbnailUrl: 'https://example.com/2-thumb.webp',
      category: InspirationCategory.family,
      publishedAt: DateTime(2025, 1, 2),
    ),
    Inspiration(
      id: '3',
      title: 'Esperanza en el Salvador',
      message: 'Cristo es nuestra esperanza',
      imageUrl: 'https://example.com/3.webp',
      thumbnailUrl: 'https://example.com/3-thumb.webp',
      category: InspirationCategory.hope,
      publishedAt: DateTime(2025, 1, 3),
    ),
  ];

  group('SearchInspirationsUseCase', () {
    test('filters by category', () async {
      final usecase = SearchInspirationsUseCase(_FakeRepository(inspirations));
      final result = await usecase(
        const InspirationFilter(category: InspirationCategory.faith),
      );
      expect(result, hasLength(1));
      expect(result.first.id, '1');
    });

    test('filters by query in title', () async {
      final usecase = SearchInspirationsUseCase(_FakeRepository(inspirations));
      final result = await usecase(const InspirationFilter(query: 'familia'));
      expect(result, hasLength(1));
      expect(result.first.id, '2');
    });

    test('combines category and query', () async {
      final usecase = SearchInspirationsUseCase(_FakeRepository(inspirations));
      final result = await usecase(
        const InspirationFilter(
          category: InspirationCategory.hope,
          query: 'cristo',
        ),
      );
      expect(result, hasLength(1));
      expect(result.first.id, '3');
    });

    test('returns empty when nothing matches', () async {
      final usecase = SearchInspirationsUseCase(_FakeRepository(inspirations));
      final result = await usecase(
        const InspirationFilter(query: 'inexistente'),
      );
      expect(result, isEmpty);
    });
  });
}