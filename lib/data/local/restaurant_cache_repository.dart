import 'package:flutter/foundation.dart';

import 'package:hungry_path/data/local/hive_service.dart';
import 'package:hungry_path/data/models/restaurant.dart';

class RestaurantCacheRepository {
  static const Duration defaultMaxAge = Duration(hours: 1);

  Future<List<Restaurant>> getCachedRestaurants() async {
    try {
      if (!HiveService.isInitialized) {
        debugPrint('[RestaurantCacheRepository] Hive not initialized');
        return [];
      }
      return HiveService.getAllRestaurants();
    } on Exception catch (e) {
      debugPrint('[RestaurantCacheRepository] getCachedRestaurants failed: $e');
      return [];
    }
  }

  Future<Restaurant?> getCachedRestaurant(int id) async {
    try {
      if (!HiveService.isInitialized) return null;
      return HiveService.getRestaurant(id);
    } on Exception catch (e) {
      debugPrint('[RestaurantCacheRepository] getCachedRestaurant failed: $e');
      return null;
    }
  }

  Future<void> cacheRestaurants(List<Restaurant> restaurants) async {
    try {
      if (!HiveService.isInitialized) return;
      await HiveService.saveRestaurants(restaurants);
      debugPrint('[RestaurantCacheRepository] Cached ${restaurants.length} restaurants');
    } on Exception catch (e) {
      debugPrint('[RestaurantCacheRepository] cacheRestaurants failed: $e');
    }
  }

  Future<void> cacheRestaurant(Restaurant restaurant) async {
    try {
      if (!HiveService.isInitialized) return;
      await HiveService.saveRestaurant(restaurant);
    } on Exception catch (e) {
      debugPrint('[RestaurantCacheRepository] cacheRestaurant failed: $e');
    }
  }

  bool isCacheValid({Duration maxAge = defaultMaxAge}) {
    if (!HiveService.isInitialized) return false;
    return HiveService.isRestaurantCacheValid(maxAge: maxAge);
  }

  DateTime? getLastUpdated() {
    if (!HiveService.isInitialized) return null;
    return HiveService.getRestaurantsUpdatedAt();
  }

  Future<void> clearCache() async {
    try {
      if (!HiveService.isInitialized) return;
      await HiveService.restaurantBox.clear();
      debugPrint('[RestaurantCacheRepository] Cache cleared');
    } on Exception catch (e) {
      debugPrint('[RestaurantCacheRepository] clearCache failed: $e');
    }
  }

  int getCacheCount() {
    if (!HiveService.isInitialized) return 0;
    return HiveService.restaurantBox.length;
  }
}
