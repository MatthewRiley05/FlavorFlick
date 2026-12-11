import 'package:flutter/widgets.dart';
import 'package:geolocator/geolocator.dart';

class LocationService {
  Future<bool> _ensurePermission() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      debugPrint('Location services are disabled.');
      return false;
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        debugPrint('Location permissions are denied');
        return false;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      debugPrint('Location permissions are permanently denied');
      return false;
    }

    return true;
  }

  /// Returns the cached OS location immediately if available and permitted.
  Future<Position?> lastKnown() async {
    try {
      if (!await _ensurePermission()) return null;
      return await Geolocator.getLastKnownPosition();
    } catch (e) {
      debugPrint('Error getting last known location: $e');
      return null;
    }
  }

  /// Fetches a current location with medium accuracy and a 4s timeout,
  /// falling back to the last known position if the fix times out.
  Future<Position?> current() async {
    try {
      if (!await _ensurePermission()) return null;
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 4),
        ),
      );
    } catch (e) {
      debugPrint('Current location failed ($e), falling back to lastKnown');
      try {
        return await Geolocator.getLastKnownPosition();
      } catch (_) {
        return null;
      }
    }
  }
}
