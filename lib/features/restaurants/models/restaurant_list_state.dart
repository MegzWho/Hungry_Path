import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

import 'package:hungry_path/data/models/restaurant.dart';
import 'package:hungry_path/services/places_service.dart';

@immutable
class RestaurantListState {
  const RestaurantListState({
    this.isLoadingNearby = false,
    this.nearbyPlaces = const [],
    this.nearbyError,
    this.nearbyNotice,
    this.autoSubmitStatus,
    this.selectedRadiusMeters = 5000,
    this.appliedProfilePrefs = false,
    this.didPromptTastePrefs = false,
    this.isApplyingPrefs = false,
    this.autoSubmittedPlaceIds = const {},
    this.userLocation,
    this.categorizedRestaurants,
  });

  final bool isLoadingNearby;
  final List<NearbyPlace> nearbyPlaces;
  final String? nearbyError;
  final String? nearbyNotice;
  final String? autoSubmitStatus;
  final int selectedRadiusMeters;
  final bool appliedProfilePrefs;
  final bool didPromptTastePrefs;
  final bool isApplyingPrefs;
  final Set<String> autoSubmittedPlaceIds;
  final Position? userLocation;
  final CategorizedRestaurants? categorizedRestaurants;

  RestaurantListState copyWith({
    bool? isLoadingNearby,
    List<NearbyPlace>? nearbyPlaces,
    String? Function()? nearbyError,
    String? Function()? nearbyNotice,
    String? Function()? autoSubmitStatus,
    int? selectedRadiusMeters,
    bool? appliedProfilePrefs,
    bool? didPromptTastePrefs,
    bool? isApplyingPrefs,
    Set<String>? autoSubmittedPlaceIds,
    Position? Function()? userLocation,
    CategorizedRestaurants? Function()? categorizedRestaurants,
  }) =>
      RestaurantListState(
        isLoadingNearby: isLoadingNearby ?? this.isLoadingNearby,
        nearbyPlaces: nearbyPlaces ?? this.nearbyPlaces,
        nearbyError: nearbyError != null ? nearbyError() : this.nearbyError,
        nearbyNotice: nearbyNotice != null ? nearbyNotice() : this.nearbyNotice,
        autoSubmitStatus: autoSubmitStatus != null
            ? autoSubmitStatus()
            : this.autoSubmitStatus,
        selectedRadiusMeters:
            selectedRadiusMeters ?? this.selectedRadiusMeters,
        appliedProfilePrefs: appliedProfilePrefs ?? this.appliedProfilePrefs,
        didPromptTastePrefs: didPromptTastePrefs ?? this.didPromptTastePrefs,
        isApplyingPrefs: isApplyingPrefs ?? this.isApplyingPrefs,
        autoSubmittedPlaceIds:
            autoSubmittedPlaceIds ?? this.autoSubmittedPlaceIds,
        userLocation: userLocation != null ? userLocation() : this.userLocation,
        categorizedRestaurants: categorizedRestaurants != null
            ? categorizedRestaurants()
            : this.categorizedRestaurants,
      );
}

@immutable
class CategorizedRestaurants {
  const CategorizedRestaurants({
    this.nearYou = const [],
    this.openNow = const [],
    this.hiddenSpots = const [],
    this.recommended = const [],
    this.allFiltered = const [],
  });

  final List<Restaurant> nearYou;
  final List<Restaurant> openNow;
  final List<Restaurant> hiddenSpots;
  final List<Restaurant> recommended;
  final List<Restaurant> allFiltered;

  bool get isEmpty =>
      nearYou.isEmpty &&
      openNow.isEmpty &&
      hiddenSpots.isEmpty &&
      recommended.isEmpty &&
      allFiltered.isEmpty;

  int get totalCount =>
      nearYou.length +
      openNow.length +
      hiddenSpots.length +
      recommended.length +
      allFiltered.length;
}
