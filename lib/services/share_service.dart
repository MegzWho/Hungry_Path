import 'package:hungry_path/data/models/restaurant.dart';
import 'package:share_plus/share_plus.dart';

class ShareService {
  static const String appName = 'HungryPath';
  static const String baseDeepLink = 'https://hungrypath.app/restaurant/';

  Future<void> shareRestaurant(Restaurant restaurant) async {
    final text = _buildShareText(restaurant);
    await Share.share(text, subject: restaurant.name);
  }

  String _buildShareText(Restaurant restaurant) {
    final buffer = StringBuffer()
      ..writeln('Check out ${restaurant.name} on $appName!')
      ..writeln()
      ..writeln('${restaurant.cuisine} • ${restaurant.address}');

    if (restaurant.phone.isNotEmpty) {
      buffer.writeln('Phone: ${restaurant.phone}');
    }

    if (restaurant.openTime.isNotEmpty && restaurant.closeTime.isNotEmpty) {
      buffer.writeln('Hours: ${restaurant.openTime} - ${restaurant.closeTime}');
    }

    buffer
      ..writeln()
      ..writeln('View on map: https://www.google.com/maps/search/?api=1&query=${restaurant.latitude},${restaurant.longitude}');

    return buffer.toString();
  }

  String getDeepLink(int restaurantId) => '$baseDeepLink$restaurantId';

  String getGoogleMapsUrl(Restaurant restaurant) => 'https://www.google.com/maps/search/?api=1&query=${restaurant.latitude},${restaurant.longitude}';
}
