import 'package:flutter/foundation.dart';

import 'package:hungry_path/data/local/hive_service.dart';

class FavoritesService {
  Future<void> addFavorite(int restaurantId) async {
    try {
      if (!HiveService.isInitialized) {
        debugPrint('[FavoritesService] Hive not initialized');
        return;
      }
      await HiveService.addFavorite(restaurantId);
      debugPrint('[FavoritesService] Added favorite: $restaurantId');
    } on Exception catch (e) {
      debugPrint('[FavoritesService] addFavorite failed: $e');
    }
  }

  Future<void> removeFavorite(int restaurantId) async {
    try {
      if (!HiveService.isInitialized) return;
      await HiveService.removeFavorite(restaurantId);
      debugPrint('[FavoritesService] Removed favorite: $restaurantId');
    } on Exception catch (e) {
      debugPrint('[FavoritesService] removeFavorite failed: $e');
    }
  }

  Future<void> toggleFavorite(int restaurantId) async {
    if (isFavorite(restaurantId)) {
      await removeFavorite(restaurantId);
    } else {
      await addFavorite(restaurantId);
    }
  }

  bool isFavorite(int restaurantId) {
    if (!HiveService.isInitialized) return false;
    return HiveService.isFavorite(restaurantId);
  }

  List<int> getAllFavoriteIds() {
    if (!HiveService.isInitialized) return [];
    return HiveService.getAllFavoriteIds();
  }

  int get favoriteCount => getAllFavoriteIds().length;
}
