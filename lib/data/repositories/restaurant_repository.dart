import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:hungry_path/core/error/app_errors.dart';
import 'package:hungry_path/core/error/result.dart';
import 'package:hungry_path/core/utils/cuisine_utils.dart';
import 'package:hungry_path/data/local/restaurant_cache_repository.dart';
import 'package:hungry_path/data/models/restaurant.dart';
import 'package:hungry_path/data/models/restaurant_filter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Repository for restaurant data access and management.
///
/// This repository is migrated from the original Android `RestaurantRepository.java`
/// and provides centralized data access with filtering, caching, and CRUD operations.
/// It connects to Supabase as the primary data source with local Hive caching
/// for offline support.
///
/// ## Architecture
///
/// ```
/// UI Layer (Screens)
///     ↓
/// Providers (Riverpod)
///     ↓
/// RestaurantRepository ← You are here
///     ↓
/// Supabase / Hive Cache
/// ```
///
/// ## Usage
///
/// ```dart
/// final repository = RestaurantRepository(client: supabaseClient);
///
/// // Fetch all restaurants with Result pattern
/// final result = await repository.getAllRestaurantsResult();
/// result.fold(
///   onSuccess: (restaurants) => print('Got ${restaurants.length} restaurants'),
///   onFailure: (error) => print('Error: ${error.userMessage}'),
/// );
///
/// // Legacy method (returns empty list on error)
/// final restaurants = await repository.getAllRestaurants();
/// ```
class RestaurantRepository {
  /// Creates a [RestaurantRepository] with an optional Supabase client.
  ///
  /// If [client] is null, the repository operates in offline mode using
  /// only the local cache.
  RestaurantRepository({
    SupabaseClient? client,
    RestaurantCacheRepository? cacheRepository,
  })  : _client = client,
        _cache = cacheRepository ?? RestaurantCacheRepository();

  final SupabaseClient? _client;
  final RestaurantCacheRepository _cache;

  // ---------------------------------------------------------------------------
  // Result-based API (preferred)
  // ---------------------------------------------------------------------------

  /// Fetches all restaurants from the database with Result pattern.
  ///
  /// Returns [Success] with restaurants on success, or [Failure] with error.
  /// Falls back to cache if network fails but cache is available.
  Future<Result<List<Restaurant>>> getAllRestaurantsResult() async {
    // Check if cache is valid first
    if (_cache.isCacheValid()) {
      final cached = await _cache.getCachedRestaurants();
      if (cached.isNotEmpty) {
        debugPrint('[RestaurantRepository] Using valid cache (${cached.length} items)');
        // Refresh in background if we have a client
        if (_client != null) {
          _refreshCacheInBackground();
        }
        return Success(cached);
      }
    }

    if (_client == null) {
      final cached = await _cache.getCachedRestaurants();
      if (cached.isNotEmpty) {
        return Success(cached);
      }
      return const Failure(NetworkError(
        message: 'No network connection and no cached data available',
      ),);
    }

    return _fetchFromNetwork();
  }

  /// Fetches a single restaurant by its ID with Result pattern.
  Future<Result<Restaurant>> getRestaurantByIdResult(int id) async {
    // Try cache first
    final cached = await _cache.getCachedRestaurant(id);
    if (cached != null) {
      return Success(cached);
    }

    if (_client == null) {
      return const Failure(NotFoundError(
        message: 'Restaurant not found',
        resourceType: 'restaurant',
      ),);
    }

    try {
      final data = await _client
          .from('restaurants')
          .select()
          .eq('id', id)
          .maybeSingle();

      if (data == null) {
        return Failure(NotFoundError(
          message: 'Restaurant with ID $id not found',
          resourceType: 'restaurant',
        ),);
      }

      final restaurant = _mapRestaurant(data);
      await _cache.cacheRestaurant(restaurant);
      return Success(restaurant);
    } on PostgrestException catch (e, st) {
      return Failure(ServerError(
        message: e.message,
        statusCode: int.tryParse(e.code ?? ''),
        originalError: e,
        stackTrace: st,
      ),);
    } on Exception catch (e, st) {
      return Failure(UnknownError(
        message: 'Failed to fetch restaurant',
        originalError: e,
        stackTrace: st,
      ),);
    }
  }

  /// Fetches filtered restaurants with Result pattern.
  Future<Result<List<Restaurant>>> getFilteredRestaurantsResult({
    String? query,
    String? cuisine,
    bool openNow = false,
    bool hiddenOnly = false,
    int? maxDistanceMeters,
    int? maxPriceLevel,
    List<String> selectedServices = const [],
    Position? userLocation,
  }) async {
    // Try server-side nearby search if applicable
    if (_client != null && userLocation != null && maxDistanceMeters != null) {
      final serverResults = await _fetchNearbyRestaurants(
        userLocation: userLocation,
        radiusMeters: maxDistanceMeters,
        query: query,
        cuisine: cuisine,
      );
      if (serverResults != null) {
        return Success(RestaurantFilter.apply(
          restaurants: serverResults,
          query: query,
          cuisine: cuisine,
          openNow: openNow,
          hiddenOnly: hiddenOnly,
          maxDistanceMeters: maxDistanceMeters,
          maxPriceLevel: maxPriceLevel,
          selectedServices: selectedServices,
          userLocation: userLocation,
        ),);
      }
    }

    final result = await getAllRestaurantsResult();
    return result.map((restaurants) => RestaurantFilter.apply(
          restaurants: restaurants,
          query: query,
          cuisine: cuisine,
          openNow: openNow,
          hiddenOnly: hiddenOnly,
          maxDistanceMeters: maxDistanceMeters,
          maxPriceLevel: maxPriceLevel,
          selectedServices: selectedServices,
          userLocation: userLocation,
        ),);
  }

  // ---------------------------------------------------------------------------
  // Legacy API (backward compatible - returns empty list on error)
  // ---------------------------------------------------------------------------

  /// Fetches all restaurants from the database.
  ///
  /// Returns cached data if the network request fails or if no Supabase
  /// client is configured. Results are cached locally for offline access.
  Future<List<Restaurant>> getAllRestaurants() async {
    final result = await getAllRestaurantsResult();
    return result.getOrElse(() => []);
  }

  /// Fetches a single restaurant by its ID.
  ///
  /// Returns `null` if the restaurant is not found.
  Future<Restaurant?> getRestaurantById(int id) async {
    final result = await getRestaurantByIdResult(id);
    return result.valueOrNull;
  }

  /// Fetches restaurants matching the specified filter criteria.
  Future<List<Restaurant>> getFilteredRestaurants({
    String? query,
    String? cuisine,
    bool openNow = false,
    bool hiddenOnly = false,
    int? maxDistanceMeters,
    int? maxPriceLevel,
    List<String> selectedServices = const [],
    Position? userLocation,
  }) async {
    final result = await getFilteredRestaurantsResult(
      query: query,
      cuisine: cuisine,
      openNow: openNow,
      hiddenOnly: hiddenOnly,
      maxDistanceMeters: maxDistanceMeters,
      maxPriceLevel: maxPriceLevel,
      selectedServices: selectedServices,
      userLocation: userLocation,
    );
    return result.getOrElse(() => []);
  }

  /// Fetches filtered restaurants sorted by distance from user.
  Future<List<Restaurant>> getFilteredAndSortedRestaurants({
    String? query,
    String? cuisine,
    bool openNow = false,
    bool hiddenOnly = false,
    int? maxDistanceMeters,
    int? maxPriceLevel,
    List<String> selectedServices = const [],
    Position? userLocation,
    bool sortByDistance = true,
  }) async {
    var restaurants = await getFilteredRestaurants(
      query: query,
      cuisine: cuisine,
      openNow: openNow,
      hiddenOnly: hiddenOnly,
      maxDistanceMeters: maxDistanceMeters,
      maxPriceLevel: maxPriceLevel,
      selectedServices: selectedServices,
      userLocation: userLocation,
    );

    if (sortByDistance && userLocation != null) {
      restaurants = RestaurantFilter.sortByDistance(restaurants, userLocation);
    }

    return restaurants;
  }

  /// Returns a list of unique cuisine types for filter dropdowns.
  Future<List<String>> getUniqueCuisines() async {
    final all = await getAllRestaurants();
    return RestaurantFilter.getUniqueCuisines(all);
  }

  /// Returns a list of unique service types for filter chips.
  Future<List<String>> getUniqueServices() async {
    final all = await getAllRestaurants();
    return RestaurantFilter.getUniqueServices(all);
  }

  /// Searches restaurants by name using partial matching.
  Future<List<Restaurant>> searchByName(String query) async {
    final all = await getAllRestaurants();
    return RestaurantFilter.apply(restaurants: all, query: query);
  }

  /// Filters restaurants by cuisine type.
  Future<List<Restaurant>> getByCuisine(String cuisine) async {
    final all = await getAllRestaurants();
    return RestaurantFilter.apply(restaurants: all, cuisine: cuisine);
  }

  /// Returns the total count of restaurants in the database.
  Future<int> getRestaurantCount() async {
    final all = await getAllRestaurants();
    return all.length;
  }

  // ---------------------------------------------------------------------------
  // Write operations (admin only)
  // ---------------------------------------------------------------------------

  /// Inserts a new restaurant into the database.
  ///
  /// Returns the auto-generated ID of the inserted restaurant,
  /// or 0 if the operation fails or no client is configured.
  Future<int> insertRestaurant(Restaurant restaurant) async {
    if (_client == null) {
      return 0;
    }

    try {
      final data = await _client
          .from('restaurants')
          .insert({
            'name': restaurant.name,
            'address': restaurant.address,
            'latitude': restaurant.latitude,
            'longitude': restaurant.longitude,
            'cuisine': restaurant.cuisine,
            'phone': restaurant.phone,
            'open_time': restaurant.openTime,
            'close_time': restaurant.closeTime,
            'opening_hours': restaurant.openingHours,
            'services': restaurant.services,
            'price_level': restaurant.priceLevel,
          })
          .select('id')
          .single();

      final id = (data['id'] as num?)?.toInt() ?? 0;
      if (id > 0) {
        await _cache.cacheRestaurant(restaurant.copyWith(id: id));
      }
      return id;
    } on Exception catch (e) {
      debugPrint('[RestaurantRepository] insertRestaurant failed: $e');
      return 0;
    }
  }

  /// Updates an existing restaurant in the database.
  ///
  /// Returns 1 if successful, 0 if the operation fails.
  Future<int> updateRestaurant(Restaurant restaurant) async {
    if (_client == null) {
      return 0;
    }

    try {
      await _client.from('restaurants').update({
        'name': restaurant.name,
        'address': restaurant.address,
        'latitude': restaurant.latitude,
        'longitude': restaurant.longitude,
        'cuisine': restaurant.cuisine,
        'phone': restaurant.phone,
        'open_time': restaurant.openTime,
        'close_time': restaurant.closeTime,
        'opening_hours': restaurant.openingHours,
        'services': restaurant.services,
        'price_level': restaurant.priceLevel,
      }).eq('id', restaurant.id);

      await _cache.cacheRestaurant(restaurant);
      return 1;
    } on Exception catch (e) {
      debugPrint('[RestaurantRepository] updateRestaurant failed: $e');
      return 0;
    }
  }

  /// Deletes a restaurant from the database by ID.
  ///
  /// Returns 1 if successful, 0 if the operation fails.
  Future<int> deleteRestaurant(int id) async {
    if (_client == null) {
      return 0;
    }

    try {
      await _client.from('restaurants').delete().eq('id', id);
      return 1;
    } on Exception catch (e) {
      debugPrint('[RestaurantRepository] deleteRestaurant failed: $e');
      return 0;
    }
  }

  // ---------------------------------------------------------------------------
  // Cache management
  // ---------------------------------------------------------------------------

  /// Clears the local cache.
  Future<void> clearCache() => _cache.clearCache();

  /// Returns the number of cached restaurants.
  int getCacheCount() => _cache.getCacheCount();

  /// Returns the last cache update time.
  DateTime? getCacheLastUpdated() => _cache.getLastUpdated();

  /// Forces a cache refresh from the network.
  Future<Result<List<Restaurant>>> refreshCache() async {
    if (_client == null) {
      return const Failure(NetworkError(
        message: 'No network connection available',
      ),);
    }
    return _fetchFromNetwork();
  }

  // ---------------------------------------------------------------------------
  // Private methods
  // ---------------------------------------------------------------------------

  Future<Result<List<Restaurant>>> _fetchFromNetwork() async {
    try {
      final data = await _client!
          .from('restaurants')
          .select()
          .order('name', ascending: true);

      final rows = (data as List<dynamic>).cast<Map<String, dynamic>>();
      final restaurants = rows.map(_mapRestaurant).toList();

      // Save to cache
      await _cache.cacheRestaurants(restaurants);
      debugPrint('[RestaurantRepository] Fetched ${restaurants.length} from network');

      return Success(restaurants);
    } on PostgrestException catch (e, st) {
      debugPrint('[RestaurantRepository] Network fetch failed: ${e.message}');

      // Fall back to cache
      final cached = await _cache.getCachedRestaurants();
      if (cached.isNotEmpty) {
        debugPrint('[RestaurantRepository] Falling back to cache (${cached.length} items)');
        return Success(cached);
      }

      return Failure(ServerError(
        message: e.message,
        statusCode: int.tryParse(e.code ?? ''),
        originalError: e,
        stackTrace: st,
      ),);
    } on Exception catch (e, st) {
      debugPrint('[RestaurantRepository] Network fetch failed: $e');

      // Fall back to cache
      final cached = await _cache.getCachedRestaurants();
      if (cached.isNotEmpty) {
        debugPrint('[RestaurantRepository] Falling back to cache (${cached.length} items)');
        return Success(cached);
      }

      return Failure(UnknownError(
        message: 'Failed to fetch restaurants',
        originalError: e,
        stackTrace: st,
      ),);
    }
  }

  void _refreshCacheInBackground() {
    // Fire and forget - update cache in background
    Future.microtask(() async {
      try {
        final data = await _client!
            .from('restaurants')
            .select()
            .order('name', ascending: true);

        final rows = (data as List<dynamic>).cast<Map<String, dynamic>>();
        final restaurants = rows.map(_mapRestaurant).toList();
        await _cache.cacheRestaurants(restaurants);
        debugPrint('[RestaurantRepository] Background cache refresh complete');
      } on Exception catch (e) {
        debugPrint('[RestaurantRepository] Background refresh failed: $e');
      }
    });
  }

  Future<List<Restaurant>?> _fetchNearbyRestaurants({
    required Position userLocation,
    required int radiusMeters,
    String? query,
    String? cuisine,
  }) async {
    if (_client == null) return null;
    final trimmedQuery = query?.trim();
    final cuisineFilter = (cuisine == null || cuisine == 'All') ? null : cuisine;

    try {
      final data = await _client.rpc<List<dynamic>>(
        'fetch_restaurants_nearby',
        params: {
          'p_lat': userLocation.latitude,
          'p_lng': userLocation.longitude,
          'p_radius_m': radiusMeters,
          'p_limit': 200,
          'p_offset': 0,
          'p_query': trimmedQuery?.isEmpty ?? true ? null : trimmedQuery,
          'p_cuisine': cuisineFilter,
        },
      );
      final rows = data.cast<Map<String, dynamic>>();
      final restaurants = rows.map(_mapRestaurant).toList();

      // Update cache with nearby results
      await _cache.cacheRestaurants(restaurants);

      return restaurants;
    } on Exception catch (e) {
      debugPrint('[RestaurantRepository] Nearby search failed: $e');
      return null;
    }
  }

  Restaurant _mapRestaurant(Map<String, dynamic> row) => Restaurant(
        id: (row['id'] as num?)?.toInt() ?? 0,
        name: row['name'] as String? ?? '',
        address: row['address'] as String? ?? '',
        latitude: (row['latitude'] as num?)?.toDouble() ?? 0,
        longitude: (row['longitude'] as num?)?.toDouble() ?? 0,
        cuisine: CuisineUtils.canonicalize(row['cuisine'] as String? ?? ''),
        phone: row['phone'] as String? ?? '',
        openTime: row['open_time'] as String? ?? '',
        closeTime: row['close_time'] as String? ?? '',
        openingHours: row['opening_hours'] as String?,
        services: (row['services'] as List<dynamic>? ?? [])
            .map((value) => value.toString())
            .toList(),
        priceLevel: (row['price_level'] as num?)?.toInt(),
      );
}
