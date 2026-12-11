import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/distance_result.dart';

class RouteLookupResult {
  const RouteLookupResult({required this.distance, this.lat, this.lng});

  final DistanceResult distance;
  final double? lat;
  final double? lng;
}

class RoutesService {
  RoutesService(this._apiKey);
  final String _apiKey;

  Future<RouteLookupResult?> lookup({
    required double originLat,
    required double originLng,
    required String destinationAddress,
    double? destinationLat,
    double? destinationLng,
  }) async {
    const url = 'https://routes.googleapis.com/directions/v2:computeRoutes';

    final destination = destinationLat != null && destinationLng != null
        ? {
            'location': {
              'latLng': {'latitude': destinationLat, 'longitude': destinationLng},
            },
          }
        : {'address': destinationAddress};

    try {
      final res = await http.post(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
          'X-Goog-Api-Key': _apiKey,
          'X-Goog-FieldMask': 'routes.distanceMeters,routes.legs.endLocation',
        },
        body: jsonEncode({
          'origin': {
            'location': {
              'latLng': {'latitude': originLat, 'longitude': originLng},
            },
          },
          'destination': destination,
          'travelMode': 'WALK',
        }),
      );

      if (res.statusCode != 200) {
        debugPrint('HTTP error: statusCode=${res.statusCode}, body=${res.body}');
        return null;
      }

      final json = jsonDecode(res.body) as Map<String, dynamic>;
      final routes = json['routes'] as List<dynamic>?;
      if (routes == null || routes.isEmpty) return null;

      final route = routes.first as Map<String, dynamic>;
      final meters = (route['distanceMeters'] as num?)?.toDouble();
      if (meters == null) return null;

      double? lat;
      double? lng;
      final legs = route['legs'] as List<dynamic>?;
      if (legs != null && legs.isNotEmpty) {
        final endLatLng =
            ((legs.first as Map<String, dynamic>)['endLocation']
                    as Map<String, dynamic>?)?['latLng']
                as Map<String, dynamic>?;
        lat = (endLatLng?['latitude'] as num?)?.toDouble();
        lng = (endLatLng?['longitude'] as num?)?.toDouble();
      }

      return RouteLookupResult(
        distance: DistanceResult(meters),
        lat: lat,
        lng: lng,
      );
    } catch (e) {
      debugPrint('Error fetching distance: $e');
      return null;
    }
  }

  Future<DistanceResult?> distance({
    required double originLat,
    required double originLng,
    required String destinationAddress,
    double? destinationLat,
    double? destinationLng,
  }) async {
    final result = await lookup(
      originLat: originLat,
      originLng: originLng,
      destinationAddress: destinationAddress,
      destinationLat: destinationLat,
      destinationLng: destinationLng,
    );
    return result?.distance;
  }
}
