import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hungry_path/data/repositories/restaurant_repository.dart';
import 'package:hungry_path/domain/restaurant_recommendation_service.dart';
import 'package:hungry_path/services/location_service.dart';
import 'package:hungry_path/services/navigation_service.dart';
import 'package:hungry_path/services/session_service.dart';
import 'package:hungry_path/services/supabase_service.dart';
import 'package:hungry_path/services/user_preference_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final sessionServiceProvider = Provider<SessionService>((ref) => SessionService());

final locationServiceProvider = Provider<LocationService>((ref) => LocationService());

final navigationServiceProvider = Provider<NavigationService>((ref) => NavigationService());

final userPreferenceServiceProvider = Provider<UserPreferenceService>((ref) {
  final client = ref.watch(supabaseClientProvider);
  return UserPreferenceService(client: client);
});

final restaurantRepositoryProvider = Provider<RestaurantRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  return RestaurantRepository(client: client);
});

final restaurantRecommendationServiceProvider =
    Provider<RestaurantRecommendationService>((ref) => RestaurantRecommendationService());

final supabaseClientProvider = Provider<SupabaseClient?>((ref) {
  if (!SupabaseService.isInitialized) {
    return null;
  }
  return SupabaseService.client;
});
