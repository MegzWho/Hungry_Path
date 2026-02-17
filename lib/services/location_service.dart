import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart' as perm;

/// GPS location service for the HungryPath application.
///
/// This service is migrated from Android's `FusedLocationProviderClient` usage
/// and provides location permission management, position retrieval, and
/// distance calculations using the device's GPS capabilities.
///
/// ## Permissions
///
/// The service automatically handles location permission requests when
/// calling [getCurrentPosition]. For manual permission management, use
/// [hasPermission] and [requestPermission].
///
/// ## Usage
///
/// ```dart
/// final locationService = LocationService();
///
/// // Get current position (requests permission if needed)
/// final position = await locationService.getCurrentPosition();
/// if (position != null) {
///   print('Lat: ${position.latitude}, Lng: ${position.longitude}');
/// }
///
/// // Calculate distance to a restaurant
/// final distance = await locationService.distanceToTarget(
///   targetLat: restaurant.latitude,
///   targetLng: restaurant.longitude,
/// );
/// ```
class LocationService {
  /// Checks if location permission has been granted.
  ///
  /// Equivalent to `hasLocationPermission()` from the original Java code.
  Future<bool> hasPermission() async {
    final status = await perm.Permission.location.status;
    return status.isGranted;
  }

  /// Requests location permission from the user.
  ///
  /// Returns `true` if permission was granted, `false` otherwise.
  /// Equivalent to `requestLocationPermission()` from the original Java code.
  Future<bool> requestPermission() async {
    final status = await perm.Permission.location.request();
    return status.isGranted;
  }

  /// Checks if device location services (GPS) are enabled.
  Future<bool> isLocationServiceEnabled() async => Geolocator.isLocationServiceEnabled();

  /// Gets the device's current GPS position.
  ///
  /// Automatically requests permission if not already granted.
  /// Falls back to last known position if current position fails.
  /// Returns `null` if location is unavailable or permission denied.
  ///
  /// Equivalent to `locationClient.getLastLocation()` from the original Java code.
  Future<Position?> getCurrentPosition() async {
    // Check permission first
    if (!await hasPermission()) {
      final granted = await requestPermission();
      if (!granted) return null;
    }

    // Check if location services are enabled
    if (!await isLocationServiceEnabled()) {
      return null;
    }

    try {
      return await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 10),
      );
    } on Exception catch (error) {
      debugPrint('LocationService.getCurrentPosition failed: $error');
      // Try getting last known position as fallback
      try {
        return await Geolocator.getLastKnownPosition();
      } on Exception catch (fallbackError) {
        debugPrint('LocationService.getCurrentPosition fallback failed: $fallbackError');
        return null;
      }
    }
  }

  /// Gets the last known position (faster but may be stale).
  ///
  /// Use this when you need a quick position estimate without waiting
  /// for a fresh GPS fix. Returns `null` if no cached position exists.
  Future<Position?> getLastKnownPosition() async {
    if (!await hasPermission()) {
      return null;
    }

    try {
      return await Geolocator.getLastKnownPosition();
    } on Exception catch (error) {
      debugPrint('LocationService.getLastKnownPosition failed: $error');
      return null;
    }
  }

  /// Returns a stream of position updates.
  ///
  /// - [distanceFilter]: Minimum distance (meters) between updates (default: 10)
  /// - [timeLimit]: Optional timeout for position updates
  Stream<Position> getPositionStream({
    int distanceFilter = 10,
    Duration? timeLimit,
  }) => Geolocator.getPositionStream(
      locationSettings: LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: distanceFilter,
        timeLimit: timeLimit,
      ),
    );

  /// Calculates distance between two GPS coordinates in meters.
  double distanceBetween({
    required double startLat,
    required double startLng,
    required double endLat,
    required double endLng,
  }) => Geolocator.distanceBetween(startLat, startLng, endLat, endLng);

  /// Calculates distance from user's current position to a target.
  ///
  /// Returns `null` if current position is unavailable.
  Future<double?> distanceToTarget({
    required double targetLat,
    required double targetLng,
  }) async {
    final position = await getCurrentPosition();
    if (position == null) return null;

    return distanceBetween(
      startLat: position.latitude,
      startLng: position.longitude,
      endLat: targetLat,
      endLng: targetLng,
    );
  }

  /// Opens the device's location settings screen.
  Future<bool> openLocationSettings() async => Geolocator.openLocationSettings();

  /// Opens the app settings for manual permission management.
  Future<bool> openAppSettings() async => perm.openAppSettings();

  /// Gets detailed permission status for UI feedback.
  Future<LocationPermissionStatus> getPermissionStatus() async {
    final permission = await perm.Permission.location.status;
    final serviceEnabled = await isLocationServiceEnabled();

    if (!serviceEnabled) {
      return LocationPermissionStatus.serviceDisabled;
    }

    if (permission.isGranted) {
      return LocationPermissionStatus.granted;
    } else if (permission.isDenied) {
      return LocationPermissionStatus.denied;
    } else if (permission.isPermanentlyDenied) {
      return LocationPermissionStatus.permanentlyDenied;
    } else {
      return LocationPermissionStatus.unknown;
    }
  }
}

/// Represents the current state of location permissions.
///
/// Used by UI components to display appropriate messages and actions
/// when location access is limited or unavailable.
enum LocationPermissionStatus {
  /// Location permission granted and services enabled.
  granted,

  /// Permission denied but can be requested again.
  denied,

  /// Permission permanently denied - must use app settings.
  permanentlyDenied,

  /// Device GPS/location services are disabled.
  serviceDisabled,

  /// Unable to determine permission status.
  unknown,
}
