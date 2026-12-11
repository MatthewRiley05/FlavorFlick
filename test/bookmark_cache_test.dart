import 'package:flavor_flick/models/bookmark_model.dart';
import 'package:flavor_flick/models/distance_result.dart';
import 'package:flavor_flick/services/bookmark_cache.dart';
import 'package:flavor_flick/services/prefs_helper.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('BookmarkCache saves and restores bookmarks with distances', () async {
    SharedPreferences.setMockInitialValues({});
    await PrefService.init();

    final items = [
      BookmarkHtml(
        id: 12345,
        name: 'Test Ramen',
        address: '123 Nathan Rd, Tsim Sha Tsui',
        tags: ['Japanese', 'Ramen'],
        price: r'$101-200',
        rating: 42,
        imageUrl: 'https://example.com/ramen.jpg',
        lat: 22.2988,
        lng: 114.1722,
        distance: const DistanceResult(850),
      ),
    ];

    await BookmarkCache.save(items);
    final loaded = BookmarkCache.load();

    expect(loaded, hasLength(1));
    expect(loaded.first.id, 12345);
    expect(loaded.first.name, 'Test Ramen');
    expect(loaded.first.tags, ['Japanese', 'Ramen']);
    expect(loaded.first.lat, 22.2988);
    expect(loaded.first.lng, 114.1722);
    expect(loaded.first.distance?.meters, 850);

    await BookmarkCache.clear();
    expect(BookmarkCache.load(), isEmpty);
  });
}
