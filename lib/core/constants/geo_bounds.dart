class GeoBounds {
  GeoBounds._();

  static const double minLat = 14.74;
  static const double maxLat = 14.88;
  static const double minLng = 120.90;
  static const double maxLng = 121.02;

  static const double centerLat = 14.8152;
  static const double centerLng = 120.9567;

  static const int radiusMeters = 9000;

  static bool contains(double latitude, double longitude) => latitude >= minLat &&
        latitude <= maxLat &&
        longitude >= minLng &&
        longitude <= maxLng;
}
