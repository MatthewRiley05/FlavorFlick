enum PrefKey { cachedBookmarks, routeLimit, searchType, themeMode }

extension PrefKeyX on PrefKey {
  String get raw => name;
}
