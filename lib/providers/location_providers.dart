import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:hungry_path/providers/service_providers.dart';
import 'package:hungry_path/services/location_service.dart';

/// Current location provider with keepAlive to avoid refetching on navigation
final currentLocationProvider = FutureProvider<Position?>((ref) async {
  // Keep alive - location doesn't change frequently
  ref.keepAlive();
  
  final locationService = ref.watch(locationServiceProvider);
  final lastKnown = await locationService.getLastKnownPosition();
  if (lastKnown != null) {
    return lastKnown;
  }
  return locationService.getCurrentPosition();
});

/// Permission status with keepAlive - rarely changes during session
final locationPermissionProvider =
    FutureProvider<LocationPermissionStatus>((ref) async {
  ref.keepAlive();
  final locationService = ref.watch(locationServiceProvider);
  return locationService.getPermissionStatus();
});
