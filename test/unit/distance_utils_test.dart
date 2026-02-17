import 'package:flutter_test/flutter_test.dart';
import 'package:hungry_path/core/utils/distance_utils.dart';

void main() {
  group('DistanceUtils', () {
    group('calculateDistanceMeters', () {
      test('returns 0 for same coordinates', () {
        final distance = DistanceUtils.calculateDistanceMeters(
          startLat: 14.8167,
          startLng: 120.9570,
          endLat: 14.8167,
          endLng: 120.9570,
        );

        expect(distance, 0.0);
      });

      test('calculates distance between two points in Santa Maria', () {
        final distance = DistanceUtils.calculateDistanceMeters(
          startLat: 14.8167,
          startLng: 120.9570,
          endLat: 14.8200,
          endLng: 120.9600,
        );

        expect(distance, greaterThan(0));
        expect(distance, lessThan(1000));
      });

      test('calculates longer distances correctly', () {
        // Santa Maria to Manila (approx 24km)
        final distance = DistanceUtils.calculateDistanceMeters(
          startLat: 14.5995,
          startLng: 120.9842,
          endLat: 14.8167,
          endLng: 120.9570,
        );

        expect(distance, greaterThan(20000));
        expect(distance, lessThan(30000));
      });
    });

    group('formatDistance', () {
      test('formats meters for short distances', () {
        final formatted = DistanceUtils.formatDistance(500);

        expect(formatted, '500 m');
      });

      test('formats kilometers for long distances', () {
        final formatted = DistanceUtils.formatDistance(2500);

        expect(formatted, '2.5 km');
      });

      test('rounds kilometers to 1 decimal place', () {
        final formatted = DistanceUtils.formatDistance(3750);

        expect(formatted, '3.8 km');
      });

      test('handles exact kilometer values', () {
        final formatted = DistanceUtils.formatDistance(1000);

        expect(formatted, '1.0 km');
      });
    });

    group('formatDistanceOrUnavailable', () {
      test('handles null gracefully', () {
        final formatted = DistanceUtils.formatDistanceOrUnavailable(null);

        expect(formatted, 'Distance unavailable');
      });

      test('formats valid distance', () {
        final formatted = DistanceUtils.formatDistanceOrUnavailable(1500);

        expect(formatted, '1.5 km');
      });
    });

    group('distanceFilters', () {
      test('contains expected filter options', () {
        expect(DistanceUtils.distanceFilters['All'], isNull);
        expect(DistanceUtils.distanceFilters['1 km'], 1000);
        expect(DistanceUtils.distanceFilters['5 km'], 5000);
      });

      test('getDistanceMetersFromLabel returns correct values', () {
        expect(DistanceUtils.getDistanceMetersFromLabel('All'), isNull);
        expect(DistanceUtils.getDistanceMetersFromLabel('3 km'), 3000);
      });
    });
  });
}
