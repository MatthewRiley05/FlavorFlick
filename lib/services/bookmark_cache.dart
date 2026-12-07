import 'dart:convert';

import 'package:flavor_flick/models/bookmark_model.dart';
import 'package:flavor_flick/services/pref_keys.dart';
import 'package:flavor_flick/services/prefs_helper.dart';

/// Persists parsed OpenRice bookmarks locally so the swipe deck works
/// without re-scraping on every app launch.
class BookmarkCache {
  BookmarkCache._();

  static Future<void> save(List<BookmarkHtml> bookmarks) async {
    final encoded = jsonEncode(bookmarks.map((b) => b.toJson()).toList());
    await PrefService.instance.setString(PrefKey.cachedBookmarks, encoded);
  }

  static List<BookmarkHtml> load() {
    final raw = PrefService.instance.getString(PrefKey.cachedBookmarks);
    if (raw == null || raw.isEmpty) return [];

    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(BookmarkHtml.fromJson)
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> clear() =>
      PrefService.instance.remove(PrefKey.cachedBookmarks);
}
