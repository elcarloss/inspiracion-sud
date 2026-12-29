import 'package:flutter_test/flutter_test.dart';
import 'package:inspiracion_sud/core/constants/category_constants.dart';
import 'package:inspiracion_sud/domain/entities/inspiration.dart';

void main() {
  group('Inspiration entity', () {
    final inspiration = Inspiration(
      id: 'test-1',
      title: 'Fe en Jesucristo',
      message: 'La fe es confianza.',
      imageUrl: 'https://example.com/image.webp',
      thumbnailUrl: 'https://example.com/thumb.webp',
      category: InspirationCategory.faith,
      publishedAt: DateTime(2025, 1, 1),
      scriptureReference: 'Hebreos 11:1',
      author: 'Test Author',
    );

    test('props equality works correctly', () {
      final copy = Inspiration(
        id: inspiration.id,
        title: inspiration.title,
        message: inspiration.message,
        imageUrl: inspiration.imageUrl,
        thumbnailUrl: inspiration.thumbnailUrl,
        category: inspiration.category,
        publishedAt: inspiration.publishedAt,
        scriptureReference: inspiration.scriptureReference,
        author: inspiration.author,
      );
      expect(copy, equals(inspiration));
    });

    test('different IDs are not equal', () {
      final other = Inspiration(
        id: 'test-2',
        title: inspiration.title,
        message: inspiration.message,
        imageUrl: inspiration.imageUrl,
        thumbnailUrl: inspiration.thumbnailUrl,
        category: inspiration.category,
        publishedAt: inspiration.publishedAt,
      );
      expect(other, isNot(equals(inspiration)));
    });
  });

  group('InspirationCategory enum', () {
    test('fromId returns correct category', () {
      expect(InspirationCategory.fromId('fe'), InspirationCategory.faith);
      expect(InspirationCategory.fromId('familia'), InspirationCategory.family);
      expect(InspirationCategory.fromId('unknown'), InspirationCategory.faith);
    });

    test('all 8 categories are defined', () {
      expect(InspirationCategory.values.length, 8);
    });
  });
}