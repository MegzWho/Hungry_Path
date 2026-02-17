import 'package:url_launcher/url_launcher.dart';

/// Navigation service for external navigation.
/// Now map-agnostic to support OpenStreetMap and other providers.
class NavigationService {
  /// Open external map navigation to coordinates.
  /// This will open the default map app on the device.
  Future<bool> openMapNavigation({
    required double latitude,
    required double longitude,
    String? label,
  }) async {
    // 1. Try generic geo URI (works on Android for all map apps)
    final query = label != null ? Uri.encodeComponent(label) : '';
    final geoUri = Uri.parse(
      'geo:$latitude,$longitude${query.isNotEmpty ? '?q=$query' : ''}',
    );

    if (await canLaunchUrl(geoUri)) {
      return launchUrl(geoUri, mode: LaunchMode.externalApplication);
    }

    // 2. Fallback to Apple Maps for iOS
    final appleUri = Uri.parse(
      'http://maps.apple.com/?q=$latitude,$longitude',
    );
    if (await canLaunchUrl(appleUri)) {
      return launchUrl(appleUri, mode: LaunchMode.externalApplication);
    }

    // 3. Final fallback: Open in browser (OSM or Google)
    final webUri = Uri.parse(
      'https://www.openstreetmap.org/?mlat=$latitude&mlon=$longitude#map=17/$latitude/$longitude',
    );
    return launchUrl(webUri, mode: LaunchMode.externalApplication);
  }

  /// Open Google Maps navigation specifically
  Future<bool> openGoogleMapsNavigation({
    required double latitude,
    required double longitude,
  }) async {
    final googleNavUri = Uri.parse('google.navigation:q=$latitude,$longitude');
    if (await canLaunchUrl(googleNavUri)) {
      return launchUrl(googleNavUri, mode: LaunchMode.externalApplication);
    }
    return openMapNavigation(latitude: latitude, longitude: longitude);
  }

  /// Make a phone call
  Future<bool> makePhoneCall(String phoneNumber) async {
    final cleanNumber = phoneNumber.replaceAll(RegExp(r'[^\d+]'), '');
    final telUri = Uri.parse('tel:$cleanNumber');
    if (await canLaunchUrl(telUri)) {
      return launchUrl(telUri);
    }
    return false;
  }
}
