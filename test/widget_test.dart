import 'package:flutter_test/flutter_test.dart';

import 'package:inspiracion_sud/core/constants/category_constants.dart';
import 'package:inspiracion_sud/domain/entities/inspiration.dart';

void main() {
  testWidgets('Inspiration model compiles correctly', (tester) async {
    final inspiration = Inspiration(
      id: '1',
      title: 'Test',
      message: 'Test message',
      imageUrl: 'https://example.com/img.webp',
      thumbnailUrl: 'https://example.com/thumb.webp',
      category: InspirationCategory.faith,
      publishedAt: DateTime(2025, 1, 1),
    );

    expect(inspiration.id, '1');
    expect(inspiration.category, InspirationCategory.faith);
  });
}