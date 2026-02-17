import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:hungry_path/data/models/restaurant.dart';
import 'package:hungry_path/providers/restaurant_providers.dart';
import 'package:hungry_path/services/favorites_service.dart';

final favoritesServiceProvider = Provider<FavoritesService>((ref) => FavoritesService());

final favoriteIdsProvider = StateNotifierProvider<FavoriteIdsNotifier, Set<int>>((ref) {
  final service = ref.watch(favoritesServiceProvider);
  return FavoriteIdsNotifier(service);
});

class FavoriteIdsNotifier extends StateNotifier<Set<int>> {
  FavoriteIdsNotifier(this._service) : super({}) {
    _loadFavorites();
  }

  final FavoritesService _service;

  void _loadFavorites() {
    state = _service.getAllFavoriteIds().toSet();
  }

  Future<void> toggleFavorite(int restaurantId) async {
    await _service.toggleFavorite(restaurantId);
    if (state.contains(restaurantId)) {
      state = {...state}..remove(restaurantId);
    } else {
      state = {...state, restaurantId};
    }
  }

  Future<void> addFavorite(int restaurantId) async {
    await _service.addFavorite(restaurantId);
    state = {...state, restaurantId};
  }

  Future<void> removeFavorite(int restaurantId) async {
    await _service.removeFavorite(restaurantId);
    state = {...state}..remove(restaurantId);
  }

  bool isFavorite(int restaurantId) => state.contains(restaurantId);
}

final isFavoriteProvider = Provider.family<bool, int>((ref, restaurantId) {
  final favoriteIds = ref.watch(favoriteIdsProvider);
  return favoriteIds.contains(restaurantId);
});

final favoriteRestaurantsProvider = Provider<List<Restaurant>>((ref) {
  final favoriteIds = ref.watch(favoriteIdsProvider);
  final allRestaurantsAsync = ref.watch(allRestaurantsProvider);

  return allRestaurantsAsync.when(
    data: (restaurants) =>
        restaurants.where((r) => favoriteIds.contains(r.id)).toList(),
    loading: () => [],
    error: (_, __) => [],
  );
});

final favoriteCountProvider = Provider<int>((ref) => ref.watch(favoriteIdsProvider).length);
