import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:hungry_path/core/constants/geo_bounds.dart';
import 'package:hungry_path/core/utils/cuisine_utils.dart';
import 'package:hungry_path/data/models/restaurant.dart';
import 'package:hungry_path/data/models/restaurant_filter.dart';
import 'package:hungry_path/data/models/user_profile.dart';
import 'package:hungry_path/features/restaurants/models/restaurant_list_state.dart';
import 'package:hungry_path/providers/auth_providers.dart';
import 'package:hungry_path/providers/filter_providers.dart';
import 'package:hungry_path/providers/location_providers.dart';
import 'package:hungry_path/providers/restaurant_providers.dart';
import 'package:hungry_path/providers/service_providers.dart';
import 'package:hungry_path/services/places_service.dart';

/// Callback for showing taste preferences dialog.
typedef TastePreferencesCallback = Future<List<String>?> Function(
  List<String> options,
);

class RestaurantListController extends StateNotifier<RestaurantListState> {
  RestaurantListController({
    required this.ref,
    this.enableNearbyFetcher = false,
    this.onShowTastePreferences,
  }) : super(const RestaurantListState()) {
    _initialize();
  }

  final Ref ref;
  final bool enableNearbyFetcher;
  final TastePreferencesCallback? onShowTastePreferences;

  Timer? _nearbyRefreshTimer;
  Timer? _filterPreferenceTimer;
  ProviderSubscription<SessionState>? _sessionSubscription;
  ProviderSubscription<AsyncValue<UserProfile?>>? _profileSubscription;
  ProviderSubscription<RestaurantFilterParams>? _filterSubscription;

  static const Duration _nearbyRefreshInterval = Duration(minutes: 3);
  static const int _autoSubmitLimit = 25;
  static const List<String> fallbackCuisines = ['Filipino', 'Grill', 'Cafe'];

  void _initialize() {
    requestLocation();
    if (enableNearbyFetcher) {
      fetchNearbyPlaces();
      _startNearbyRefreshTimer();
    }

    _sessionSubscription = ref.listen(sessionProvider, (prev, next) {
      if (!(prev?.isLoggedIn ?? false) && next.isLoggedIn && enableNearbyFetcher) {
        fetchNearbyPlaces();
      }
    });

    _profileSubscription = ref.listen(currentUserProfileProvider, (_, next) {
      final profile = next.valueOrNull;
      if (profile == null) return;
      if (!state.appliedProfilePrefs) _applyProfilePreferences(profile);
      _maybePromptTastePreferences(profile);
    });

    _filterSubscription = ref.listen(filterProvider, (prev, next) {
      if (state.isApplyingPrefs) return;
      _scheduleFilterPreferenceSave(next);
    });
  }

  Future<void> requestLocation() async {
    final service = ref.read(locationServiceProvider);
    final pos = await service.getCurrentPosition();
    if (pos != null) {
      ref.read(filterProvider.notifier).setUserLocation(pos);
      state = state.copyWith(userLocation: () => pos);
    }
  }

  Future<bool> hasLocationPermission() async => ref.read(locationServiceProvider).hasPermission();

  Future<void> fetchNearbyPlaces() async {
    if (state.isLoadingNearby) return;
    state = state.copyWith(isLoadingNearby: true);
    try {
      final loc = await ref.read(currentLocationProvider.future);
      final lat = loc != null && GeoBounds.contains(loc.latitude, loc.longitude) ? loc.latitude : GeoBounds.centerLat;
      final lng = loc != null && GeoBounds.contains(loc.latitude, loc.longitude) ? loc.longitude : GeoBounds.centerLng;
      final results = await PlacesApi().nearbySearch(latitude: lat, longitude: lng, radiusMeters: state.selectedRadiusMeters);
      state = state.copyWith(nearbyPlaces: results, isLoadingNearby: false);
      await _autoSubmitNearbyPlaces(results);
    } catch (e) {
      state = state.copyWith(nearbyPlaces: const [], isLoadingNearby: false);
    }
  }

  void _startNearbyRefreshTimer() {
    _nearbyRefreshTimer?.cancel();
    _nearbyRefreshTimer = Timer.periodic(_nearbyRefreshInterval, (_) => fetchNearbyPlaces());
  }

  void _applyProfilePreferences(UserProfile profile) {
    state = state.copyWith(appliedProfilePrefs: true, isApplyingPrefs: true);
    final notifier = ref.read(filterProvider.notifier);
    if (profile.preferredDistanceMeters != null) notifier.setMaxDistance(profile.preferredDistanceMeters);
    notifier.setOpenNow(profile.prefOpenNow);
    notifier.setHiddenOnly(profile.prefHiddenOnly);
    state = state.copyWith(isApplyingPrefs: false);
  }

  void _scheduleFilterPreferenceSave(RestaurantFilterParams params) {
    _filterPreferenceTimer?.cancel();
    _filterPreferenceTimer = Timer(const Duration(milliseconds: 500), () async {
      if (!ref.read(sessionProvider).isLoggedIn) return;
      await ref.read(userPreferenceServiceProvider).updateFilterPreferences(
        maxDistanceMeters: params.maxDistanceMeters,
        openNow: params.openNow,
        hiddenOnly: params.hiddenOnly,
      );
    });
  }

  Future<void> _maybePromptTastePreferences(UserProfile profile) async {
    if (state.didPromptTastePrefs || profile.favoriteCuisines.isNotEmpty || onShowTastePreferences == null) return;
    state = state.copyWith(didPromptTastePrefs: true);
    final res = await onShowTastePreferences!(fallbackCuisines);
    if (res != null) {
      await ref.read(userPreferenceServiceProvider).saveFavoriteCuisines(res);
      ref.invalidate(currentUserProfileProvider);
    }
  }

  Future<void> _autoSubmitNearbyPlaces(List<NearbyPlace> places) async {
    final client = ref.read(supabaseClientProvider);
    final session = ref.read(sessionProvider);
    if (client == null || !session.isLoggedIn) return;
    final candidates = places.where((p) => p.placeId.isNotEmpty && !state.autoSubmittedPlaceIds.contains(p.placeId)).toList();
    if (candidates.isEmpty) return;
    try {
      final ids = candidates.map((p) => p.placeId).toList();
      final existing = await client.from('restaurants').select('google_place_id').inFilter('google_place_id', ids);
      final existingIds = {for (final r in (existing as List)) r['google_place_id']?.toString() ?? ''};
      final toInsert = candidates.where((p) => !existingIds.contains(p.placeId)).take(_autoSubmitLimit).toList();
      if (toInsert.isEmpty) return;
      final payloads = toInsert.map((p) => {
        'name': p.name,
        'address': p.vicinity ?? '',
        'latitude': p.latitude,
        'longitude': p.longitude,
        'cuisine': CuisineUtils.canonicalize(p.cuisine ?? 'eatery'),
        'google_place_id': p.placeId,
        'submission_type': 'new',
        'submitted_by': session.userId,
        'status': 'pending',
      }).toList();
      await client.from('restaurant_submissions').insert(payloads);
      state = state.copyWith(autoSubmittedPlaceIds: {...state.autoSubmittedPlaceIds, ...toInsert.map((p) => p.placeId)});
    } catch (e) {
      debugPrint('Auto-import failed: $e');
    }
  }

  void setRadius(int meters) {
    if (state.selectedRadiusMeters == meters) return;
    state = state.copyWith(selectedRadiusMeters: meters);
    fetchNearbyPlaces();
  }

  Future<String?> submitNearbyPlace(NearbyPlace place) async {
    final client = ref.read(supabaseClientProvider);
    final session = ref.read(sessionProvider);
    if (client == null || !session.isLoggedIn) return 'Not ready.';
    try {
      final res = await client.from('restaurants').select('id').eq('google_place_id', place.placeId).limit(1);
      if ((res as List).isNotEmpty) return 'Already imported.';
      await client.from('restaurant_submissions').insert({
        'name': place.name,
        'address': place.vicinity ?? '',
        'latitude': place.latitude,
        'longitude': place.longitude,
        'cuisine': CuisineUtils.canonicalize(place.cuisine ?? 'eatery'),
        'google_place_id': place.placeId,
        'submission_type': 'new',
        'submitted_by': session.userId,
        'status': 'pending',
      });
      return null;
    } catch (e) {
      return 'Failed: $e';
    }
  }

  CategorizedRestaurants buildCategorizedRestaurants({
    required List<Restaurant> restaurants,
    required Position? userPosition,
    required UserProfile? userProfile,
  }) {
    if (restaurants.isEmpty) return const CategorizedRestaurants();
    final service = ref.read(restaurantRecommendationServiceProvider);
    final nearYou = RestaurantFilter.sortByDistance(List<Restaurant>.from(restaurants), userPosition).take(6).toList();
    final nearbyIds = nearYou.map((i) => i.id).toSet();
    final remaining = restaurants.where((r) => !nearbyIds.contains(r.id)).toList();
    final popular = service.buildPopular(restaurants: remaining, userPosition: userPosition);
    final popularIds = popular.map((i) => i.id).toSet();
    final hidden = service.buildHiddenSpots(restaurants: remaining.where((r) => !popularIds.contains(r.id)).toList(), userPosition: userPosition, userProfile: userProfile);
    final hiddenIds = hidden.map((i) => i.id).toSet();
    final recommended = service.buildRecommendations(restaurants: remaining.where((r) => !popularIds.contains(r.id) && !hiddenIds.contains(r.id)).toList(), userPosition: userPosition, userProfile: userProfile);
    final recIds = recommended.map((i) => i.id).toSet();

    return CategorizedRestaurants(
      nearYou: nearYou,
      openNow: popular,
      hiddenSpots: hidden,
      recommended: recommended,
      allFiltered: remaining.where((r) => !popularIds.contains(r.id) && !hiddenIds.contains(r.id) && !recIds.contains(r.id)).toList(),
    );
  }

  String getRecommendationLabel(Restaurant r, UserProfile? p, Position? up) => ref.read(restaurantRecommendationServiceProvider).recommendationLabel(restaurant: r, profile: p, userPosition: up);
  String getRecommendationDetail(Restaurant r, UserProfile? p, Position? up) => ref.read(restaurantRecommendationServiceProvider).recommendationDetail(restaurant: r, profile: p, userPosition: up);
  String getHiddenSpotLabel(Restaurant r) => ref.read(restaurantRecommendationServiceProvider).hiddenSpotLabel(r);
  String getHiddenSpotDetail(Restaurant r, Position? up) => ref.read(restaurantRecommendationServiceProvider).hiddenSpotDetail(r, up);
  String getPopularDetail(Restaurant r, Position? up) => ref.read(restaurantRecommendationServiceProvider).popularDetail(r, up);

  Future<void> refresh() async {
    ref.invalidate(filteredRestaurantsProvider);
    await requestLocation();
    if (enableNearbyFetcher) await fetchNearbyPlaces();
  }

  @override
  void dispose() {
    _nearbyRefreshTimer?.cancel();
    _filterPreferenceTimer?.cancel();
    _sessionSubscription?.close();
    _profileSubscription?.close();
    _filterSubscription?.close();
    super.dispose();
  }
}

const List<int> radiusOptions = [1000, 2000, 5000, 10000];
String formatRadiusLabel(int meters) => meters >= 1000 ? '${meters ~/ 1000} km' : '$meters m';
