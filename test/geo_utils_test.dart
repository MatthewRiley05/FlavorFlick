import 'package:flavor_flick/models/distance_result.dart';
import 'package:flavor_flick/services/geo_utils.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('haversineMeters computes reasonable distance in Hong Kong', () {
    // Central (22.2819, 114.1588) to Causeway Bay (22.2800, 114.1850) ~ 2.7 km
    final meters = haversineMeters(22.2819, 114.1588, 22.2800, 114.1850);
    expect(meters, greaterThan(2500));
    expect(meters, lessThan(2900));
  });

  test('DistanceResult formats exact and estimated distances', () {
    expect(const DistanceResult(350).pretty, '350 m');
    expect(const DistanceResult(1250).pretty, '1.3 km');
    expect(const DistanceResult(350, isEstimate: true).pretty, '~350 m');
    expect(const DistanceResult(1250, isEstimate: true).pretty, '~1.3 km');
  });
}
