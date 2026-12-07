enum PrefKey { bookmarkLink, cachedBookmarks, searchType, themeMode }

extension PrefKeyX on PrefKey {
  String get raw => name;
}
