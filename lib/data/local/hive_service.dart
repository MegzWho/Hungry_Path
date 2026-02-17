import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'package:hungry_path/data/models/restaurant.dart';

class HiveService {
  static const String _restaurantBoxName = 'restaurants';
  static const String _favoritesBoxName = 'favorites';
  static const String _settingsBoxName = 'settings';
  static const String _cacheMetaBoxName = 'cache_meta';

  static bool _isInitialized = false;
  static bool get isInitialized => _isInitialized;

  static Future<void> init() async {
    if (_isInitialized) return;

    try {
      await Hive.initFlutter();

      await Hive.openBox<Map<dynamic, dynamic>>(_restaurantBoxName);
      await Hive.openBox<int>(_favoritesBoxName);
      await Hive.openBox<dynamic>(_settingsBoxName);
      await Hive.openBox<dynamic>(_cacheMetaBoxName);

      _isInitialized = true;
      debugPrint('[Hive] Initialized successfully');
    } on Exception catch (e) {
      debugPrint('[Hive] Initialization failed: $e');
      rethrow;
    }
  }

  static Box<Map<dynamic, dynamic>> get restaurantBox => Hive.box<Map<dynamic, dynamic>>(_restaurantBoxName);
  static Box<int> get favoritesBox => Hive.box<int>(_favoritesBoxName);
  static Box<dynamic> get settingsBox => Hive.box<dynamic>(_settingsBoxName);
  static Box<dynamic> get cacheMetaBox => Hive.box<dynamic>(_cacheMetaBoxName);

  static Future<void> close() async {
    await Hive.close();
    _isInitialized = false;
  }

  static Future<void> clearAll() async {
    await restaurantBox.clear();
    await favoritesBox.clear();
    await settingsBox.clear();
    await cacheMetaBox.clear();
  }

  static Future<void> saveRestaurant(Restaurant restaurant) async {
    await restaurantBox.put(restaurant.id.toString(), restaurant.toMap());
  }

  static Future<void> saveRestaurants(List<Restaurant> restaurants) async {
    final entries = {
      for (final r in restaurants) r.id.toString(): r.toMap(),
    };
    await restaurantBox.putAll(entries);
    await cacheMetaBox.put('restaurants_updated_at', DateTime.now().toIso8601String());
  }

  static Restaurant? getRestaurant(int id) {
    final rawData = restaurantBox.get(id.toString());
    if (rawData == null) return null;

    // Safely cast dynamic Map to Map<String, dynamic>
    final Map<String, dynamic> map = Map<String, dynamic>.from(rawData);
    return Restaurant.fromMap(map);
  }

  static List<Restaurant> getAllRestaurants() {
    return restaurantBox.values.map((rawData) {
      final Map<String, dynamic> map = Map<String, dynamic>.from(rawData);
      return Restaurant.fromMap(map);
    }).toList();
  }

  static DateTime? getRestaurantsUpdatedAt() {
    final timestamp = cacheMetaBox.get('restaurants_updated_at') as String?;
    if (timestamp == null) return null;
    return DateTime.tryParse(timestamp);
  }

  static bool isRestaurantCacheValid({Duration maxAge = const Duration(hours: 1)}) {
    final updatedAt = getRestaurantsUpdatedAt();
    if (updatedAt == null) return false;
    return DateTime.now().difference(updatedAt) < maxAge;
  }

  static Future<void> addFavorite(int restaurantId) async {
    await favoritesBox.put(restaurantId.toString(), restaurantId);
  }

  static Future<void> removeFavorite(int restaurantId) async {
    await favoritesBox.delete(restaurantId.toString());
  }

  static bool isFavorite(int restaurantId) => favoritesBox.containsKey(restaurantId.toString());

  static List<int> getAllFavoriteIds() => favoritesBox.values.toList();

  static Future<void> setSetting(String key, dynamic value) async {
    await settingsBox.put(key, value);
  }

  static T? getSetting<T>(String key, {T? defaultValue}) => settingsBox.get(key, defaultValue: defaultValue) as T?;
}
