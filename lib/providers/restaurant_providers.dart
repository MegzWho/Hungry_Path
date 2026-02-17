import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hungry_path/core/analytics/performance_event.dart';
import 'package:hungry_path/core/analytics/performance_tracker.dart';
import 'package:hungry_path/data/models/restaurant.dart';
import 'package:hungry_path/providers/filter_providers.dart';
import 'package:hungry_path/providers/location_providers.dart';
import 'package:hungry_path/providers/service_providers.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final restaurantRealtimeProvider = StreamProvider<void>((ref) {
  final client = ref.watch(supabaseClientProvider);
  if (client == null) {
    return const Stream<void>.empty();
  }

  final controller = StreamController<void>();
  final channel = client.channel('public:restaurants').onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: 'restaurants',
        callback: (_) {
          if (!controller.isClosed) {
            controller.add(null);
          }
        },
      );

  channel.subscribe();
  ref.onDispose(() async {
    await channel.unsubscribe();
    await controller.close();
  });

  return controller.stream;
});

/// All restaurants provider with keepAlive to prevent refetching
final allRestaurantsProvider = FutureProvider<List<Restaurant>>((ref) async {
  // Keep alive to avoid refetching on navigation
  ref.keepAlive();
  
  final repository = ref.watch(restaurantRepositoryProvider);
  return PerformanceTracker.instance.measure(
    PerformanceEventType.restaurantFetch,
    repository.getAllRestaurants,
    metadata: {'source': 'allRestaurantsProvider'},
  );
});

final restaurantByIdProvider =
    FutureProvider.family<Restaurant?, int>((ref, id) async {
  final repository = ref.watch(restaurantRepositoryProvider);
  return repository.getRestaurantById(id);
});

/// Cuisine list with keepAlive - rarely changes
final cuisineListProvider = FutureProvider<List<String>>((ref) async {
  ref.keepAlive();
  final repository = ref.watch(restaurantRepositoryProvider);
  return repository.getUniqueCuisines();
});

/// Services list with keepAlive - rarely changes
final servicesListProvider = FutureProvider<List<String>>((ref) async {
  ref.keepAlive();
  final repository = ref.watch(restaurantRepositoryProvider);
  return repository.getUniqueServices();
});

final filteredRestaurantsProvider =
    FutureProvider<List<Restaurant>>((ref) async {
  final repository = ref.watch(restaurantRepositoryProvider);
  final filters = ref.watch(filterProvider);
  final location = ref.watch(currentLocationProvider).valueOrNull;

  return PerformanceTracker.instance.measure(
    PerformanceEventType.filterApply,
    () => repository.getFilteredAndSortedRestaurants(
      query: filters.query,
      cuisine: filters.cuisine,
      openNow: filters.openNow,
      hiddenOnly: filters.hiddenOnly,
      maxDistanceMeters: filters.maxDistanceMeters,
      maxPriceLevel: filters.maxPriceLevel,
      selectedServices: filters.selectedServices,
      userLocation: location ?? filters.userLocation,
    ),
    metadata: {
      'has_query': filters.query?.isNotEmpty ?? false,
      'cuisine': filters.cuisine ?? 'All',
      'open_now': filters.openNow,
      'hidden_only': filters.hiddenOnly,
      'has_distance': filters.maxDistanceMeters != null,
    },
  );
});

/// Selector for restaurant count only - avoids rebuilds when list changes
final restaurantCountProvider = Provider<int>((ref) {
  final restaurants = ref.watch(filteredRestaurantsProvider);
  return restaurants.valueOrNull?.length ?? 0;
});

/// Selector for cuisine type only from a restaurant
final restaurantCuisineProvider = Provider.family<String?, int>((ref, id) {
  final restaurant = ref.watch(restaurantByIdProvider(id));
  return restaurant.valueOrNull?.cuisine;
});
