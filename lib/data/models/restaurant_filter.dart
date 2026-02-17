import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:hungry_path/core/constants/geo_bounds.dart';
import 'package:hungry_path/core/utils/cuisine_utils.dart';
import 'package:hungry_path/core/utils/distance_utils.dart';
import 'package:hungry_path/core/utils/time_utils.dart';
import 'package:hungry_path/data/models/restaurant.dart';

/// Immutable filter parameters for restaurant queries.
///
/// This class encapsulates all filter criteria that can be applied to
/// restaurant searches. It uses the factory function pattern for `copyWith`
/// to properly handle nullable fields.
///
/// ## Example
///
/// ```dart
/// // Create with defaults
/// final params = RestaurantFilterParams();
///
/// // Update specific fields
/// final updated = params.copyWith(
///   cuisine: () => 'Filipino',
///   openNow: true,
///   maxDistanceMeters: () => 2000,
/// );
/// ```
class RestaurantFilterParams {

  /// Creates filter parameters with optional criteria.
  const RestaurantFilterParams({
    this.query,
    this.cuisine,
    this.openNow = false,
    this.hiddenOnly = false,
    this.maxDistanceMeters,
    this.maxPriceLevel,
    this.selectedServices = const [],
    this.userLocation,
  });
  /// Text search query for restaurant name (case-insensitive).
  final String? query;

  /// Cuisine type filter (e.g., "Filipino", "Japanese").
  final String? cuisine;

  /// When true, only show currently open restaurants.
  final bool openNow;

  /// When true, only show hidden/local spots (non-chain eateries).
  final bool hiddenOnly;

  /// Maximum distance from user in meters (null = no limit).
  final int? maxDistanceMeters;

  /// Maximum price level 1-4 (null = no limit).
  final int? maxPriceLevel;

  /// Required services - restaurant must have all selected.
  final List<String> selectedServices;

  /// User's current GPS position for distance calculations.
  final Position? userLocation;

  /// Creates a copy with optionally modified fields.
  ///
  /// Uses factory functions for nullable fields to distinguish between
  /// "set to null" and "keep existing value":
  ///
  /// ```dart
  /// // Set cuisine to null explicitly
  /// params.copyWith(cuisine: () => null);
  ///
  /// // Keep existing cuisine value
  /// params.copyWith(openNow: true);
  /// ```
  RestaurantFilterParams copyWith({
    String? Function()? query,
    String? Function()? cuisine,
    bool? openNow,
    bool? hiddenOnly,
    int? Function()? maxDistanceMeters,
    int? Function()? maxPriceLevel,
    List<String>? selectedServices,
    Position? Function()? userLocation,
  }) => RestaurantFilterParams(
      query: query != null ? query() : this.query,
      cuisine: cuisine != null ? cuisine() : this.cuisine,
      openNow: openNow ?? this.openNow,
      hiddenOnly: hiddenOnly ?? this.hiddenOnly,
      maxDistanceMeters: maxDistanceMeters != null
          ? maxDistanceMeters()
          : this.maxDistanceMeters,
      maxPriceLevel: maxPriceLevel != null ? maxPriceLevel() : this.maxPriceLevel,
      selectedServices: selectedServices ?? this.selectedServices,
      userLocation: userLocation != null ? userLocation() : this.userLocation,
    );

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is RestaurantFilterParams &&
        other.query == query &&
        other.cuisine == cuisine &&
        other.openNow == openNow &&
        other.hiddenOnly == hiddenOnly &&
        other.maxDistanceMeters == maxDistanceMeters &&
        other.maxPriceLevel == maxPriceLevel &&
        listEquals(other.selectedServices, selectedServices) &&
        other.userLocation?.latitude == userLocation?.latitude &&
        other.userLocation?.longitude == userLocation?.longitude;
  }

  @override
  int get hashCode => Object.hash(
        query,
        cuisine,
        openNow,
        hiddenOnly,
        maxDistanceMeters,
        maxPriceLevel,
        Object.hashAll(selectedServices),
        userLocation?.latitude,
        userLocation?.longitude,
      );
}

/// Utility class for filtering and analyzing restaurant data.
///
/// Migrated from the original Android `RestaurantFilter.java`, this class
/// provides static methods for:
/// - Applying filter criteria to restaurant lists
/// - Checking open/closed status
/// - Identifying hidden/local spots vs chain restaurants
/// - Sorting by distance
/// - Extracting unique cuisines and services
///
/// ## Hidden Spot Detection
///
/// The `isHiddenSpot` algorithm uses a scoring system to identify local,
/// non-chain eateries that might be overlooked by mainstream apps:
/// - Non-chain names receive positive scores
/// - Local keywords (carinderia, lugaw, etc.) boost scores
/// - Budget-friendly pricing increases likelihood
/// - Mall/plaza locations decrease scores
class RestaurantFilter {
  RestaurantFilter._();

  /// Applies filter criteria to a restaurant list.
  ///
  /// All restaurants must be within Santa Maria, Bulacan bounds (GeoBounds).
  /// Filters combine with AND logic - all specified criteria must match.
  ///
  /// Equivalent to `RestaurantFilter.apply()` from the original Java code.
  static List<Restaurant> apply({
    required List<Restaurant> restaurants,
    String? query,
    String? cuisine,
    bool openNow = false,
    bool hiddenOnly = false,
    int? maxDistanceMeters,
    int? maxPriceLevel,
    List<String> selectedServices = const [],
    Position? userLocation,
  }) => restaurants.where((restaurant) {
      if (!GeoBounds.contains(restaurant.latitude, restaurant.longitude)) {
        return false;
      }

      // Name filter (case-insensitive search)
      if (query != null && query.isNotEmpty) {
        final normalizedQuery = query.trim().toLowerCase();
        if (!restaurant.name.toLowerCase().contains(normalizedQuery)) {
          return false;
        }
      }

      // Cuisine filter
      if (cuisine != null && cuisine != 'All') {
        if (!restaurant.cuisine.toLowerCase().contains(cuisine.toLowerCase())) {
          return false;
        }
      }

      // Open now filter
      if (openNow && !isOpenNow(restaurant)) {
        return false;
      }

      // Hidden spots filter
      if (hiddenOnly && !isHiddenSpot(restaurant)) {
        return false;
      }

      // Distance filter
      if (maxDistanceMeters != null && userLocation != null) {
        final distance = DistanceUtils.distanceFromPosition(
          userPosition: userLocation,
          targetLat: restaurant.latitude,
          targetLng: restaurant.longitude,
        );
        if (distance != null && distance > maxDistanceMeters) {
          return false;
        }
      }

      // Budget filter (price level)
      if (maxPriceLevel != null) {
        final priceLevel = restaurant.priceLevel;
        if (priceLevel == null || priceLevel > maxPriceLevel) {
          return false;
        }
      }

      // Services filter (must include all selected services)
      if (selectedServices.isNotEmpty) {
        final restaurantServices = restaurant.services
            .map((service) => service.toLowerCase())
            .toSet();
        final requiresAll = selectedServices.every(
          (service) => restaurantServices.contains(service.toLowerCase()),
        );
        if (!requiresAll) {
          return false;
        }
      }

      return true;
    }).toList();

  /// Checks if a restaurant is currently open.
  ///
  /// Uses both simple HH:mm times and OSM opening_hours format.
  /// Equivalent to `RestaurantFilter.isOpenNow()` from the original Java code.
  static bool isOpenNow(Restaurant restaurant) => TimeUtils.isOpenNow(
      openTime: restaurant.openTime,
      closeTime: restaurant.closeTime,
      openingHours: restaurant.openingHours,
    );

  /// Determines if a restaurant qualifies as a "hidden spot".
  ///
  /// Hidden spots are local, non-chain eateries that mainstream apps
  /// often overlook. Uses a scoring algorithm based on name, cuisine,
  /// address, and price level.
  static bool isHiddenSpot(Restaurant restaurant) => hiddenSpotScore(restaurant) >= _hiddenSpotThreshold;

  /// Calculates a hidden spot score for ranking.
  ///
  /// Higher scores indicate more "hidden/local" characteristics:
  /// - Non-chain names: +2.2 points
  /// - Chain names: -2.5 points
  /// - Local keywords in name: +1.6 points
  /// - Local cuisine types: +0.9 points
  /// - Local address keywords: +1.0 points
  /// - Budget pricing (level 1-2): +1.0 points
  static double hiddenSpotScore(Restaurant restaurant) {
    var score = 0.0;
    final isChain = isLikelyChain(restaurant.name);
    if (isChain) {
      score -= 2.5;
    } else {
      score += 2.2;
    }

    final name = restaurant.name.toLowerCase();
    if (_localNameKeywords.any(name.contains)) {
      score += 1.6;
    }
    if (_bigPlaceKeywords.any(name.contains)) {
      score -= 1.2;
    }

    final cuisine = restaurant.cuisine.toLowerCase();
    if (cuisine.isNotEmpty &&
        _localCuisineKeywords.any(cuisine.contains)) {
      score += 0.9;
    }
    if (cuisine.isEmpty || cuisine == 'unknown') {
      score -= 0.4;
    }

    final address = restaurant.address.toLowerCase();
    if (address.isNotEmpty &&
        _localAddressKeywords.any(address.contains)) {
      score += 1.0;
    }
    if (address.isEmpty) {
      score -= 0.6;
    }

    if (restaurant.phone.trim().isEmpty) {
      score -= 0.2;
    }

    final priceLevel = restaurant.priceLevel;
    if (priceLevel != null) {
      if (priceLevel <= 2) {
        score += 1.0;
      } else if (priceLevel == 3) {
        score += 0.4;
      } else if (priceLevel >= 4) {
        score -= 1.0;
      }
    }

    return score;
  }

  /// Checks if a restaurant name indicates a chain/franchise.
  ///
  /// Matches against known chain keywords like Jollibee, McDonald's,
  /// KFC, Chowking, etc.
  static bool isLikelyChain(String name) {
    final normalized = name.toLowerCase();
    return _chainKeywords.any(normalized.contains);
  }

  /// Sorts restaurants by distance from user's position.
  ///
  /// Returns the original list unchanged if [userLocation] is null.
  static List<Restaurant> sortByDistance(
    List<Restaurant> restaurants,
    Position? userLocation,
  ) {
    if (userLocation == null) return restaurants;

    final sorted = List<Restaurant>.from(restaurants);
    sorted.sort((a, b) {
      final distA = DistanceUtils.distanceFromPosition(
        userPosition: userLocation,
        targetLat: a.latitude,
        targetLng: a.longitude,
      );
      final distB = DistanceUtils.distanceFromPosition(
        userPosition: userLocation,
        targetLat: b.latitude,
        targetLng: b.longitude,
      );
      return (distA ?? double.infinity).compareTo(distB ?? double.infinity);
    });
    return sorted;
  }

  /// Extracts unique cuisine types from a restaurant list.
  ///
  /// Always includes "All" as the first option. Filters out empty
  /// and "unknown" values.
  static List<String> getUniqueCuisines(List<Restaurant> restaurants) {
    final cuisines = <String>{'All'};
    for (final restaurant in restaurants) {
      final canonical =
          CuisineUtils.canonicalize(restaurant.cuisine, fallback: '');
      if (canonical.isNotEmpty && canonical.toLowerCase() != 'unknown') {
        cuisines.add(canonical);
      }
    }
    return cuisines.toList();
  }

  /// Extracts unique service types from a restaurant list.
  ///
  /// Returns a sorted list of services like "Dine-in", "Takeout", "Delivery".
  static List<String> getUniqueServices(List<Restaurant> restaurants) {
    final services = <String>{};
    for (final restaurant in restaurants) {
      for (final service in restaurant.services) {
        if (service.trim().isEmpty) continue;
        services.add(service.trim());
      }
    }
    final list = services.toList();
    list.sort();
    return list;
  }

  static const List<String> _chainKeywords = [
    'jollibee',
    'mcdonald',
    'mcdo',
    'kfc',
    'chowking',
    'mang inasal',
    'greenwich',
    'pizza hut',
    'dominos',
    'burger king',
    'wendy',
    'shakey',
    'starbucks',
    'dunkin',
    'krispy kreme',
    'bonchon',
    'samgyupsal',
    "max's",
    'goldilocks',
    'red ribbon',
    'barcino',
  ];

  static const double _hiddenSpotThreshold = 3.3;

  static const List<String> _localNameKeywords = [
    'eatery',
    'carinderia',
    'turo',
    'tapsi',
    'lugaw',
    'pares',
    'ihaw',
    'inihaw',
    'sizzling',
    'lugawan',
    'panciteria',
    'kakanin',
    'pandesal',
    'bakery',
    'bakeshop',
    'sari',
    'karinderia',
    'tindahan',
    'sari-sari',
    'kubo',
    'bahay',
    'home',
    'kuya',
    'ate',
    'nanay',
    'tita',
    'tito',
    'mang',
    'aling',
    'manang',
  ];

  static const List<String> _localCuisineKeywords = [
    'filipino',
    'pinoy',
    'lutong',
    'silog',
    'tapsi',
    'lugaw',
    'pares',
    'ihaw',
    'kakanin',
    'pandesal',
  ];

  static const List<String> _bigPlaceKeywords = [
    'mall',
    'plaza',
    'center',
    'centre',
    'food court',
    'complex',
    'arcade',
    'terminal',
  ];

  static const List<String> _localAddressKeywords = [
    'barangay',
    'brgy',
    'purok',
    'sitio',
    'phase',
    'subdivision',
    'blk',
    'lot',
  ];
}
