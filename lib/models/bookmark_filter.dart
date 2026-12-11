import 'dart:math';

import 'package:flavor_flick/models/bookmark_model.dart';
import 'package:flutter/foundation.dart';

class BookmarkFilter {
  const BookmarkFilter({
    this.maxDistanceMeters,
    this.tags = const {},
    this.shuffle = false,
  });

  final double? maxDistanceMeters;
  final Set<String> tags;
  final bool shuffle;

  bool get isActive =>
      maxDistanceMeters != null || tags.isNotEmpty || shuffle;

  List<BookmarkHtml> apply(List<BookmarkHtml> source, {Random? random}) {
    final filtered = source.where((b) {
      if (maxDistanceMeters != null) {
        if (b.distance == null || b.distance!.meters > maxDistanceMeters!) {
          return false;
        }
      }
      if (tags.isNotEmpty && !b.tags.any(tags.contains)) {
        return false;
      }
      return true;
    }).toList();

    if (shuffle) {
      filtered.shuffle(random);
    }
    return filtered;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BookmarkFilter &&
          maxDistanceMeters == other.maxDistanceMeters &&
          setEquals(tags, other.tags) &&
          shuffle == other.shuffle;

  @override
  int get hashCode =>
      Object.hash(maxDistanceMeters, Object.hashAllUnordered(tags), shuffle);
}
