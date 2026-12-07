import 'dart:math';

import 'package:flavor_flick/models/bookmark_model.dart';

class BookmarkFilter {
  const BookmarkFilter({
    this.maxDistanceMeters,
    this.price,
    this.tag,
    this.shuffle = false,
  });

  final double? maxDistanceMeters;
  final String? price;
  final String? tag;
  final bool shuffle;

  bool get isActive =>
      maxDistanceMeters != null || price != null || tag != null || shuffle;

  List<BookmarkHtml> apply(List<BookmarkHtml> source, {Random? random}) {
    final filtered = source.where((b) {
      if (maxDistanceMeters != null) {
        if (b.distance == null || b.distance!.meters > maxDistanceMeters!) {
          return false;
        }
      }
      if (price != null && b.price != price) {
        return false;
      }
      if (tag != null && !b.tags.contains(tag)) {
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
          price == other.price &&
          tag == other.tag &&
          shuffle == other.shuffle;

  @override
  int get hashCode => Object.hash(maxDistanceMeters, price, tag, shuffle);
}
