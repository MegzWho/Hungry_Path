import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import 'package:hungry_path/data/models/restaurant_filter.dart';

class FilterNotifier extends StateNotifier<RestaurantFilterParams> {
  FilterNotifier() : super(const RestaurantFilterParams());

  void setQuery(String? query) {
    state = state.copyWith(query: () => query);
  }

  void setCuisine(String? cuisine) {
    state = state.copyWith(cuisine: () => cuisine);
  }

  void setOpenNow(bool openNow) {
    state = state.copyWith(openNow: openNow);
  }

  void setHiddenOnly(bool hiddenOnly) {
    state = state.copyWith(hiddenOnly: hiddenOnly);
  }

  void setMaxDistance(int? meters) {
    state = state.copyWith(maxDistanceMeters: () => meters);
  }

  void setMaxPriceLevel(int? level) {
    state = state.copyWith(maxPriceLevel: () => level);
  }

  void toggleService(String service) {
    final updated = List<String>.from(state.selectedServices);
    if (updated.contains(service)) {
      updated.remove(service);
    } else {
      updated.add(service);
    }
    updated.sort();
    state = state.copyWith(selectedServices: updated);
  }

  void setUserLocation(Position? location) {
    state = state.copyWith(userLocation: () => location);
  }

  void reset() {
    state = const RestaurantFilterParams();
  }
}

final filterProvider =
    StateNotifierProvider<FilterNotifier, RestaurantFilterParams>((ref) => FilterNotifier());
