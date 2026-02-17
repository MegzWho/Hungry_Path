import 'package:dio/dio.dart';

import 'package:hungry_path/core/constants/geo_bounds.dart';
import 'package:hungry_path/core/utils/cuisine_utils.dart';

class PlacePrediction {

  const PlacePrediction({
    required this.placeId,
    required this.description,
    this.latitude,
    this.longitude,
    this.name,
  });
  final String placeId;
  final String description;
  final double? latitude;
  final double? longitude;
  final String? name;
}

class PlaceDetails {

  const PlaceDetails({
    required this.latitude,
    required this.longitude,
    required this.name,
  });
  final double latitude;
  final double longitude;
  final String name;
}

class OsmPlaceDetails {

  const OsmPlaceDetails({
    required this.name,
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.cuisine,
    required this.phone,
    required this.openingHours,
  });
  final String? name;
  final String? address;
  final double? latitude;
  final double? longitude;
  final String? cuisine;
  final String? phone;
  final String? openingHours;
}

class NearbyPlace {

  const NearbyPlace({
    required this.placeId,
    required this.name,
    required this.vicinity,
    required this.latitude,
    required this.longitude,
    required this.category,
    required this.cuisine,
    required this.phone,
    required this.openingHours,
  });
  final String placeId;
  final String name;
  final String? vicinity;
  final double latitude;
  final double longitude;
  final String? category;
  final String? cuisine;
  final String? phone;
  final String? openingHours;
}

class PlacesApi {
  PlacesApi({Dio? dio})
      : _dio = dio ??
            Dio(
              BaseOptions(
                headers: const {
                  'User-Agent': 'HungryPath/1.0 (contact: admin@hungrypath.local)',
                  'Accept-Language': 'en',
                },
              ),
            );

  final Dio _dio;

  static const List<String> _overpassEndpoints = [
    'https://overpass-api.de/api/interpreter',
    'https://overpass.kumi.systems/api/interpreter',
    'https://overpass.nchc.org.tw/api/interpreter',
    'https://overpass.openstreetmap.fr/api/interpreter',
  ];

  static const List<String> defaultAmenityTypes = [
    'restaurant',
    'fast_food',
    'cafe',
    'food_court',
    'ice_cream',
  ];
  static const List<String> defaultShopTypes = [
    'bakery',
  ];

  Future<List<PlacePrediction>> autocomplete(
    String input, {
    double? minLat,
    double? maxLat,
    double? minLng,
    double? maxLng,
    bool strictBounds = false,
  }) async {
    final response = await _dio.get<List<dynamic>>(
      'https://nominatim.openstreetmap.org/search',
      queryParameters: {
        'q': input,
        'format': 'jsonv2',
        'addressdetails': 1,
        'namedetails': 1,
        'limit': 6,
        'countrycodes': 'ph',
        if (minLat != null && maxLat != null && minLng != null && maxLng != null)
          'viewbox': '$minLng,$maxLat,$maxLng,$minLat',
        if (strictBounds) 'bounded': 1,
      },
    );

    final data = response.data ?? [];
    return data
        .cast<Map<String, dynamic>>()
        .map((item) {
          final lat = double.tryParse(item['lat']?.toString() ?? '');
          final lng = double.tryParse(item['lon']?.toString() ?? '');
          final nameDetails = item['namedetails'] as Map<String, dynamic>? ?? {};
          final name = nameDetails['name'] as String? ??
              (item['display_name'] as String? ?? '').split(',').first;
          return PlacePrediction(
            placeId: item['place_id']?.toString() ?? '',
            description: item['display_name'] as String? ?? 'Unknown place',
            latitude: lat,
            longitude: lng,
            name: name,
          );
        })
        .where((item) => item.placeId.isNotEmpty)
        .toList();
  }

  Future<PlaceDetails?> details(String placeId) async {
    final response = await _dio.get<List<dynamic>>(
      'https://nominatim.openstreetmap.org/lookup',
      queryParameters: {
        'format': 'jsonv2',
        'place_ids': placeId,
      },
    );

    final data = response.data ?? [];
    if (data.isEmpty) return null;
    final result = data.first as Map<String, dynamic>;
    final lat = double.tryParse(result['lat']?.toString() ?? '');
    final lng = double.tryParse(result['lon']?.toString() ?? '');
    if (lat == null || lng == null) return null;

    return PlaceDetails(
      latitude: lat,
      longitude: lng,
      name: result['display_name'] as String? ?? 'Search result',
    );
  }

  Future<OsmPlaceDetails?> fetchOsmDetails(String placeId) async {
    final query = _buildOsmDetailQuery(placeId);
    if (query == null) return null;
    final data = await _requestOverpass(query);
    final elements = (data['elements'] as List<dynamic>? ?? [])
        .cast<Map<String, dynamic>>();
    if (elements.isEmpty) return null;

    final item = elements.first;
    final tags = item['tags'] as Map<String, dynamic>? ?? {};
    final lat = (item['lat'] as num?)?.toDouble() ??
        (item['center']?['lat'] as num?)?.toDouble();
    final lng = (item['lon'] as num?)?.toDouble() ??
        (item['center']?['lon'] as num?)?.toDouble();
    final name = tags['name'] as String?;
    final address = _formatAddress(tags);
    final category = tags['amenity'] as String? ?? tags['shop'] as String?;
    final cuisine = CuisineUtils.resolve(tags['cuisine'] as String?, category);
    final phone = tags['phone'] as String? ?? tags['contact:phone'] as String?;
    final openingHours = tags['opening_hours'] as String?;

    return OsmPlaceDetails(
      name: name,
      address: address,
      latitude: lat,
      longitude: lng,
      cuisine: cuisine,
      phone: phone,
      openingHours: openingHours,
    );
  }

  Future<List<NearbyPlace>> nearbySearch({
    required double latitude,
    required double longitude,
    required int radiusMeters,
    List<String> amenityTypes = defaultAmenityTypes,
    List<String> shopTypes = defaultShopTypes,
  }) async {
    final query = _buildOverpassQuery(
      latitude: latitude,
      longitude: longitude,
      radiusMeters: radiusMeters,
      amenityTypes: amenityTypes,
      shopTypes: shopTypes,
    );
    final data = await _requestOverpass(query);
    final elements = (data['elements'] as List<dynamic>? ?? [])
        .cast<Map<String, dynamic>>();

    return elements.map((item) {
      final tags = item['tags'] as Map<String, dynamic>? ?? {};
      final lat = (item['lat'] as num?)?.toDouble() ??
          (item['center']?['lat'] as num?)?.toDouble() ??
          0;
      final lng = (item['lon'] as num?)?.toDouble() ??
          (item['center']?['lon'] as num?)?.toDouble() ??
          0;
      final name = tags['name'] as String? ?? 'Unknown place';
      final vicinity = _formatAddress(tags);
      final placeId = '${item['type'] ?? 'osm'}_${item['id'] ?? ''}';
      final category = tags['amenity'] as String? ?? tags['shop'] as String?;
      final cuisine = CuisineUtils.resolve(tags['cuisine'] as String?, category);
      final phone = tags['phone'] as String? ?? tags['contact:phone'] as String?;
      final openingHours = tags['opening_hours'] as String?;
      return NearbyPlace(
        placeId: placeId,
        name: name,
        vicinity: vicinity,
        latitude: lat,
        longitude: lng,
        category: category,
        cuisine: cuisine,
        phone: phone,
        openingHours: openingHours,
      );
    }).where((place) {
      if (place.latitude == 0 && place.longitude == 0) {
        return false;
      }
      return GeoBounds.contains(place.latitude, place.longitude);
    }).toList();
  }

  Future<Map<String, dynamic>> _requestOverpass(String query) async {
    DioException? lastError;
    for (final endpoint in _overpassEndpoints) {
      try {
        final response = await _dio.post<Map<String, dynamic>>(
          endpoint,
          data: {'data': query},
          options: Options(
            contentType: Headers.formUrlEncodedContentType,
            sendTimeout: const Duration(seconds: 10),
            receiveTimeout: const Duration(seconds: 25),
            validateStatus: (status) =>
                status != null && status >= 200 && status < 300,
          ),
        );
        final payload = response.data;
        if (payload != null && payload.isNotEmpty) {
          return payload;
        }
      } on DioException catch (error) {
        lastError = error;
      }
    }

    if (lastError != null) {
      throw lastError;
    }

    throw StateError('Overpass request failed.');
  }

  String _buildOverpassQuery({
    required double latitude,
    required double longitude,
    required int radiusMeters,
    required List<String> amenityTypes,
    required List<String> shopTypes,
  }) {
    final buffer = StringBuffer();
    buffer.writeln('[out:json][timeout:25];');
    buffer.writeln('(');
    for (final type in amenityTypes) {
      buffer.writeln(
        '  node["amenity"="$type"](around:$radiusMeters,$latitude,$longitude);',
      );
      buffer.writeln(
        '  way["amenity"="$type"](around:$radiusMeters,$latitude,$longitude);',
      );
      buffer.writeln(
        '  relation["amenity"="$type"](around:$radiusMeters,$latitude,$longitude);',
      );
    }
    for (final type in shopTypes) {
      buffer.writeln(
        '  node["shop"="$type"](around:$radiusMeters,$latitude,$longitude);',
      );
      buffer.writeln(
        '  way["shop"="$type"](around:$radiusMeters,$latitude,$longitude);',
      );
      buffer.writeln(
        '  relation["shop"="$type"](around:$radiusMeters,$latitude,$longitude);',
      );
    }
    buffer.writeln(');');
    buffer.writeln('out center tags;');
    return buffer.toString();
  }

  String? _buildOsmDetailQuery(String placeId) {
    final parts = placeId.split('_');
    if (parts.length != 2) return null;
    final type = parts.first;
    final id = parts.last;
    if (id.isEmpty) return null;

    String? element;
    if (type == 'node') {
      element = 'node($id)';
    } else if (type == 'way') {
      element = 'way($id)';
    } else if (type == 'relation') {
      element = 'relation($id)';
    }
    if (element == null) return null;

    return '[out:json][timeout:25];$element;out center tags;';
  }

  String? _formatAddress(Map<String, dynamic> tags) {
    final parts = <String>[];
    final house = tags['addr:housenumber'] as String?;
    final road = tags['addr:street'] as String?;
    final barangay = tags['addr:suburb'] as String? ??
        tags['addr:neighbourhood'] as String?;
    final city = tags['addr:city'] as String?;
    final province = tags['addr:province'] as String?;

    if (house != null && house.isNotEmpty) parts.add(house);
    if (road != null && road.isNotEmpty) parts.add(road);
    if (barangay != null && barangay.isNotEmpty) parts.add(barangay);
    if (city != null && city.isNotEmpty) parts.add(city);
    if (province != null && province.isNotEmpty) parts.add(province);

    if (parts.isEmpty) return null;
    return parts.join(', ');
  }
}
