import 'dart:math';

import 'package:flavor_flick/models/bookmark_filter.dart';
import 'package:flavor_flick/models/bookmark_model.dart';
import 'package:flavor_flick/models/distance_result.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final sample = [
    BookmarkHtml(
      id: 1,
      name: 'Near Cheap Ramen',
      address: 'Central',
      tags: ['Japanese', 'Ramen'],
      price: r'HK$51-100',
      rating: 100,
      imageUrl: '',
      distance: const DistanceResult(400),
    ),
    BookmarkHtml(
      id: 2,
      name: 'Far Fancy Steak',
      address: 'Causeway Bay',
      tags: ['Western', 'Steak'],
      price: r'HK$401-800',
      rating: 200,
      imageUrl: '',
      distance: const DistanceResult(3200),
    ),
  ];

  test('BookmarkFilter filters by max distance, price, and tag', () {
    const filter = BookmarkFilter(
      maxDistanceMeters: 1000,
      price: r'HK$51-100',
      tag: 'Ramen',
    );

    final result = filter.apply(sample);
    expect(result.map((b) => b.id), [1]);
  });

  test('BookmarkFilter shuffles without mutating source list', () {
    const filter = BookmarkFilter(shuffle: true);
    final result = filter.apply(sample, random: Random(1));

    expect(result, hasLength(2));
    expect(sample.map((b) => b.id), [1, 2]);
  });
}
