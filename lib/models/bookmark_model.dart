import 'package:flavor_flick/models/distance_result.dart';

class BookmarkHtml {
  BookmarkHtml({
    required this.imageUrl,
    required this.id,
    required this.name,
    required this.address,
    required this.tags,
    required this.price,
    required this.rating,
    this.distance,
  });

  final String imageUrl;
  final int id;
  final String name;
  final String address;
  final List<String> tags;
  final String price;
  final double rating;
  DistanceResult? distance;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'address': address,
    'tags': tags,
    'price': price,
    'rating': rating,
    'imageUrl': imageUrl,
    if (distance != null) 'distanceMeters': distance!.meters,
  };

  factory BookmarkHtml.fromJson(Map<String, dynamic> json) => BookmarkHtml(
    id: (json['id'] as num).toInt(),
    name: json['name'] as String? ?? '',
    address: (json['address'] as String? ?? '').replaceFirst(RegExp(r'^,\s*'), ''),
    tags: (json['tags'] as List<dynamic>? ?? const [])
        .map((e) => e.toString())
        .toList(),
    price: json['price'] as String? ?? '',
    rating: (json['rating'] as num?)?.toDouble() ?? 0,
    imageUrl: json['imageUrl'] as String? ?? '',
    distance: json['distanceMeters'] != null
        ? DistanceResult((json['distanceMeters'] as num).toDouble())
        : null,
  );
}
