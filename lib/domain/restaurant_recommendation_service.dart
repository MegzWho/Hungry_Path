import 'package:geolocator/geolocator.dart';

import 'package:hungry_path/core/utils/cuisine_utils.dart';
import 'package:hungry_path/core/utils/distance_utils.dart';
import 'package:hungry_path/data/models/restaurant.dart';
import 'package:hungry_path/data/models/restaurant_filter.dart';
import 'package:hungry_path/data/models/user_profile.dart';

class ScoredRestaurant {
  const ScoredRestaurant(this.restaurant, this.score);

  final Restaurant restaurant;
  final double score;
}

class RestaurantRecommendationService {
  static const int maxRecommendations = 5;
  static const int maxHiddenSpots = 5;
  static const int maxPopular = 6;

  List<Restaurant> buildRecommendations({
    required List<Restaurant> restaurants,
    Position? userPosition,
    UserProfile? userProfile,
  }) {
    if (restaurants.isEmpty) return const [];

    final scored = restaurants
        .map(
          (restaurant) => ScoredRestaurant(
            restaurant,
            _scoreRestaurant(restaurant, userPosition, userProfile),
          ),
        )
        .toList();
    scored.sort((a, b) => b.score.compareTo(a.score));

    final results = <Restaurant>[];
    final usedCuisines = <String>{};

    for (final entry in scored) {
      final cuisineKey = entry.restaurant.cuisine.trim().toLowerCase();
      final isDuplicateCuisine =
          cuisineKey.isNotEmpty && usedCuisines.contains(cuisineKey);

      if (results.length < 3 && isDuplicateCuisine) {
        continue;
      }

      results.add(entry.restaurant);
      if (cuisineKey.isNotEmpty) {
        usedCuisines.add(cuisineKey);
      }
      if (results.length >= maxRecommendations) {
        break;
      }
    }

    if (results.isEmpty) {
      return scored.take(3).map((entry) => entry.restaurant).toList();
    }

    return results;
  }

  List<Restaurant> buildHiddenSpots({
    required List<Restaurant> restaurants,
    Position? userPosition,
    UserProfile? userProfile,
  }) {
    final hidden = restaurants.where(RestaurantFilter.isHiddenSpot).toList();
    if (hidden.isEmpty) return const [];

    final scored = hidden
        .map(
          (restaurant) => ScoredRestaurant(
            restaurant,
            _scoreHiddenSpot(restaurant, userPosition, userProfile),
          ),
        )
        .toList();
    scored.sort((a, b) => b.score.compareTo(a.score));

    return scored.take(maxHiddenSpots).map((entry) => entry.restaurant).toList();
  }

  List<Restaurant> buildPopular({
    required List<Restaurant> restaurants,
    Position? userPosition,
  }) {
    if (restaurants.isEmpty) return const [];

    final scored = restaurants
        .map(
          (restaurant) => ScoredRestaurant(
            restaurant,
            _scorePopular(restaurant, userPosition),
          ),
        )
        .toList();
    scored.sort((a, b) => b.score.compareTo(a.score));

    return scored.take(maxPopular).map((entry) => entry.restaurant).toList();
  }

  double _scoreRestaurant(
    Restaurant restaurant,
    Position? userPosition,
    UserProfile? userProfile,
  ) {
    var score = 0.0;

    final isChain = RestaurantFilter.isLikelyChain(restaurant.name);
    score += isChain ? -2.0 : 2.0;

    if (RestaurantFilter.isHiddenSpot(restaurant)) {
      score += 1.2;
    }

    score += _preferenceBoost(restaurant, userProfile);

    if (RestaurantFilter.isOpenNow(restaurant)) {
      score += 1.2;
    }

    final distanceMeters = userPosition == null
        ? null
        : DistanceUtils.distanceFromPosition(
            userPosition: userPosition,
            targetLat: restaurant.latitude,
            targetLng: restaurant.longitude,
          );

    if (distanceMeters != null) {
      if (distanceMeters <= 1000) {
        score += 2.0;
      } else if (distanceMeters <= 3000) {
        score += 1.2;
      } else if (distanceMeters <= 5000) {
        score += 0.6;
      } else {
        score += 0.2;
      }
    }

    final priceLevel = restaurant.priceLevel;
    if (priceLevel != null) {
      if (priceLevel <= 2) {
        score += 0.8;
      } else if (priceLevel >= 4) {
        score -= 0.4;
      }
    }

    if (restaurant.services.isNotEmpty) {
      score += 0.2;
    }

    return score;
  }

  double _scoreHiddenSpot(
    Restaurant restaurant,
    Position? userPosition,
    UserProfile? userProfile,
  ) {
    var score = RestaurantFilter.hiddenSpotScore(restaurant) * 2;
    score += _preferenceBoost(restaurant, userProfile);

    if (RestaurantFilter.isOpenNow(restaurant)) {
      score += 0.6;
    }

    final distanceMeters = userPosition == null
        ? null
        : DistanceUtils.distanceFromPosition(
            userPosition: userPosition,
            targetLat: restaurant.latitude,
            targetLng: restaurant.longitude,
          );

    if (distanceMeters != null) {
      if (distanceMeters <= 1000) {
        score += 1.6;
      } else if (distanceMeters <= 3000) {
        score += 1.0;
      } else if (distanceMeters <= 5000) {
        score += 0.5;
      } else {
        score += 0.2;
      }
    }

    return score;
  }

  double _scorePopular(
    Restaurant restaurant,
    Position? userPosition,
  ) {
    var score = 0.0;

    if (RestaurantFilter.isOpenNow(restaurant)) {
      score += 1.5;
    }
    if (restaurant.phone.trim().isNotEmpty) {
      score += 0.6;
    }
    if ((restaurant.openingHours ?? '').trim().isNotEmpty ||
        (restaurant.openTime.trim().isNotEmpty &&
            restaurant.closeTime.trim().isNotEmpty)) {
      score += 0.5;
    }
    if (restaurant.services.isNotEmpty) {
      score += 0.4;
    }
    if (restaurant.priceLevel != null) {
      score += 0.3;
    }

    final isChain = RestaurantFilter.isLikelyChain(restaurant.name);
    score += isChain ? 0.5 : 0.3;

    final distanceMeters = userPosition == null
        ? null
        : DistanceUtils.distanceFromPosition(
            userPosition: userPosition,
            targetLat: restaurant.latitude,
            targetLng: restaurant.longitude,
          );

    if (distanceMeters != null) {
      if (distanceMeters <= 1000) {
        score += 1.2;
      } else if (distanceMeters <= 3000) {
        score += 0.8;
      } else if (distanceMeters <= 5000) {
        score += 0.4;
      } else {
        score += 0.1;
      }
    }

    return score;
  }

  double _preferenceBoost(Restaurant restaurant, UserProfile? profile) {
    if (profile == null) return 0;
    final cuisine = restaurant.cuisine.toLowerCase();
    if (cuisine.isEmpty) return 0;

    var boost = 0.0;
    if (profile.favoriteCuisines
        .map((item) => item.toLowerCase())
        .contains(cuisine)) {
      boost += 1.4;
    }
    if (profile.recentCuisines
        .map((item) => item.toLowerCase())
        .contains(cuisine)) {
      boost += 0.6;
    }
    return boost;
  }

  String recommendationLabel({
    required Restaurant restaurant,
    UserProfile? profile,
    Position? userPosition,
  }) {
    if (profile != null) {
      final cuisine =
          CuisineUtils.canonicalize(restaurant.cuisine, fallback: '')
              .toLowerCase();
      final favoriteMatch = profile.favoriteCuisines
          .map((item) => item.toLowerCase())
          .contains(cuisine);
      if (favoriteMatch && cuisine.isNotEmpty) {
        return 'Matches your tastes';
      }
      final recentMatch = profile.recentCuisines
          .map((item) => item.toLowerCase())
          .contains(cuisine);
      if (recentMatch) {
        return 'Based on recent views';
      }
    }

    if (userPosition != null) {
      return 'Nearby pick';
    }
    return 'Local pick';
  }

  String hiddenSpotLabel(Restaurant restaurant) {
    if (!RestaurantFilter.isLikelyChain(restaurant.name)) {
      return 'Hidden spot';
    }
    return 'Local pick';
  }

  String recommendationDetail({
    required Restaurant restaurant,
    UserProfile? profile,
    Position? userPosition,
  }) {
    final reasons = <String>[];
    final cuisine =
        CuisineUtils.canonicalize(restaurant.cuisine, fallback: '').toLowerCase();

    if (profile != null && cuisine.isNotEmpty) {
      if (profile.favoriteCuisines
          .map((item) => item.toLowerCase())
          .contains(cuisine)) {
        reasons.add('Matches your favorite $cuisine');
      } else if (profile.recentCuisines
          .map((item) => item.toLowerCase())
          .contains(cuisine)) {
        reasons.add('Based on your recent views');
      }
    }

    if (userPosition != null) {
      final distanceMeters = DistanceUtils.distanceFromPosition(
        userPosition: userPosition,
        targetLat: restaurant.latitude,
        targetLng: restaurant.longitude,
      );
      if (distanceMeters != null) {
        reasons.add(
          'About ${DistanceUtils.formatDistance(distanceMeters)} away',
        );
      }
    }

    return reasons.isEmpty ? 'Local pick' : reasons.join(' • ');
  }

  String hiddenSpotDetail(Restaurant restaurant, Position? userPosition) {
    final reasons = <String>['Small/local'];
    if (userPosition != null) {
      final distanceMeters = DistanceUtils.distanceFromPosition(
        userPosition: userPosition,
        targetLat: restaurant.latitude,
        targetLng: restaurant.longitude,
      );
      if (distanceMeters != null) {
        reasons.add(
          'About ${DistanceUtils.formatDistance(distanceMeters)} away',
        );
      }
    }
    return reasons.join(' • ');
  }

  String popularDetail(Restaurant restaurant, Position? userPosition) {
    final reasons = <String>[];
    if (RestaurantFilter.isOpenNow(restaurant)) {
      reasons.add('Open now');
    }
    if (restaurant.services.isNotEmpty) {
      reasons.add('Has services');
    }
    if (userPosition != null) {
      final distanceMeters = DistanceUtils.distanceFromPosition(
        userPosition: userPosition,
        targetLat: restaurant.latitude,
        targetLng: restaurant.longitude,
      );
      if (distanceMeters != null) {
        reasons.add(
          'About ${DistanceUtils.formatDistance(distanceMeters)} away',
        );
      }
    }
    return reasons.isEmpty ? 'Well-known in Sta. Maria.' : reasons.join(' • ');
  }
}
