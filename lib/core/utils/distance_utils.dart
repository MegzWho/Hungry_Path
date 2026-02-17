import 'package:geolocator/geolocator.dart';

/// Distance calculation utilities migrated from RestaurantFilter.java
class DistanceUtils {
  DistanceUtils._();

  /// Calculate distance between two coordinates in meters
  static double calculateDistanceMeters({
    required double startLat,
    required double startLng,
    required double endLat,
    required double endLng,
  }) => Geolocator.distanceBetween(startLat, startLng, endLat, endLng);

  /// Calculate distance from user position to a point
  static double? distanceFromPosition({
    required Position? userPosition,
    required double targetLat,
    required double targetLng,
  }) {
    if (userPosition == null) return null;
    return calculateDistanceMeters(
      startLat: userPosition.latitude,
      startLng: userPosition.longitude,
      endLat: targetLat,
      endLng: targetLng,
    );
  }

  /// Format distance in meters to human-readable string
  /// Matches RestaurantFilter.formatDistanceMeters() from Java
  static String formatDistance(double meters) {
    if (meters < 1000) {
      return '${meters.round()} m';
    }
    return '${(meters / 1000).toStringAsFixed(1)} km';
  }

  /// Format distance or return unavailable message
  static String formatDistanceOrUnavailable(double? meters) {
    if (meters == null) {
      return 'Distance unavailable';
    }
    return formatDistance(meters);
  }

  /// Distance filter options matching Android spinner values
  static const Map<String, int?> distanceFilters = {
    'All': null,
    '1 km': 1000,
    '3 km': 3000,
    '5 km': 5000,
    '10 km': 10000,
  };

  /// Get distance filter value from label
  static int? getDistanceMetersFromLabel(String label) => distanceFilters[label];
}
