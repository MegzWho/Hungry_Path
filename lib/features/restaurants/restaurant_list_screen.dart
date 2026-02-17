import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:hungry_path/app.dart';
import 'package:hungry_path/core/constants/app_colors.dart';
import 'package:hungry_path/core/constants/app_spacing.dart';
import 'package:hungry_path/core/constants/app_strings.dart';
import 'package:hungry_path/core/utils/cuisine_utils.dart';
import 'package:hungry_path/core/utils/distance_utils.dart';
import 'package:hungry_path/data/models/restaurant.dart';
import 'package:hungry_path/data/models/restaurant_filter.dart';
import 'package:hungry_path/data/models/user_profile.dart';
import 'package:hungry_path/features/restaurants/controllers/restaurant_list_controller.dart';
import 'package:hungry_path/features/restaurants/models/restaurant_list_state.dart';
import 'package:hungry_path/features/restaurants/providers/restaurant_list_providers.dart';
import 'package:hungry_path/features/restaurants/widgets/filter_bar.dart';
import 'package:hungry_path/features/restaurants/widgets/nearby_place_card.dart';
import 'package:hungry_path/features/restaurants/widgets/restaurant_card.dart';
import 'package:hungry_path/providers/providers.dart';
import 'package:hungry_path/services/location_service.dart';
import 'package:hungry_path/services/places_service.dart';
import 'package:hungry_path/widgets/common/app_card.dart';
import 'package:hungry_path/widgets/common/location_permission_dialog.dart';
import 'package:hungry_path/widgets/common/shimmer_loading.dart';

class RestaurantListScreen extends ConsumerStatefulWidget {
  const RestaurantListScreen({super.key});

  @override
  ConsumerState<RestaurantListScreen> createState() =>
      _RestaurantListScreenState();
}

class _RestaurantListScreenState extends ConsumerState<RestaurantListScreen> {
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _checkLocationPermission();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(restaurantListControllerProvider.notifier).fetchNearbyPlaces();
    });
  }

  Future<void> _checkLocationPermission() async {
    final controller = ref.read(restaurantListControllerProvider.notifier);
    final hasPermission = await controller.hasLocationPermission();
    if (!hasPermission && mounted) {
      final userAllowed = await LocationPermissionDialog.show(context);
      if (userAllowed ?? false) {
        await controller.requestLocation();
      }
    }
  }

  String _filterRadiusLabel(int? meters) {
    if (meters == null) return 'Radius: All';
    return 'Radius: ${DistanceUtils.formatDistance(meters.toDouble())}';
  }

  void _onRestaurantTap(Restaurant restaurant) {
    // Lead to map and show details
    context.push('/map', extra: {
      'lat': restaurant.latitude,
      'lng': restaurant.longitude,
      'name': restaurant.name,
      'restaurant': restaurant, // Pass the whole object to show modal immediately
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controllerState = ref.watch(restaurantListControllerProvider);
    final controller = ref.watch(restaurantListControllerProvider.notifier);
    final filteredRestaurants = ref.watch(filteredRestaurantsProvider);
    final cuisines = ref.watch(cuisineListProvider);
    final services = ref.watch(servicesListProvider);
    final filters = ref.watch(filterProvider);
    final location = ref.watch(currentLocationProvider);
    final userProfile = ref.watch(currentUserProfileProvider).valueOrNull;
    final userPosition = location.valueOrNull;
    final hiddenCount = filteredRestaurants.valueOrNull
            ?.where(RestaurantFilter.isHiddenSpot)
            .length ??
        0;
    final permissionStatus = ref.watch(locationPermissionProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Restaurants'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
      ),
      body: Column(
        children: [
          _buildPermissionBanner(permissionStatus),

          Padding(
            padding: AppSpacing.screenPadding,
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: AppStrings.searchRestaurants,
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          ref.read(filterProvider.notifier).setQuery(null);
                        },
                      )
                    : null,
              ),
              onChanged: (value) {
                ref.read(filterProvider.notifier).setQuery(value);
              },
            ),
          ),

          cuisines.when(
            data: (cuisineList) => FilterBar(
              cuisines: cuisineList,
              selectedCuisine: filters.cuisine ?? 'All',
              selectedDistance: filters.maxDistanceMeters,
              maxPriceLevel: filters.maxPriceLevel,
              openNowOnly: filters.openNow,
              hiddenOnly: filters.hiddenOnly,
              hiddenCount: hiddenCount,
              services: services.valueOrNull ?? const [],
              selectedServices: filters.selectedServices,
              onCuisineChanged: (cuisine) {
                ref.read(filterProvider.notifier).setCuisine(cuisine);
              },
              onDistanceChanged: (distance) {
                ref.read(filterProvider.notifier).setMaxDistance(distance);
              },
              onPriceLevelChanged: (level) {
                ref.read(filterProvider.notifier).setMaxPriceLevel(level);
              },
              onOpenNowChanged: (openNow) {
                ref.read(filterProvider.notifier).setOpenNow(openNow);
              },
              onHiddenOnlyChanged: (hiddenOnly) {
                ref.read(filterProvider.notifier).setHiddenOnly(hiddenOnly);
              },
              onServiceToggled: (service) {
                ref.read(filterProvider.notifier).toggleService(service);
              },
            ),
            loading: () => const SizedBox(height: 48),
            error: (_, __) => const SizedBox.shrink(),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.xs,
              AppSpacing.md,
              AppSpacing.sm,
            ),
            child: Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: [
                const Chip(label: Text('Sta. Maria only')),
                Chip(label: Text(_filterRadiusLabel(filters.maxDistanceMeters))),
                if (filters.hiddenOnly) const Chip(label: Text('Hidden only')),
                if (filters.openNow) const Chip(label: Text('Open now')),
              ],
            ),
          ),

          Expanded(
            child: filteredRestaurants.when(
              data: (restaurants) => _buildRestaurantList(
                restaurants: restaurants,
                userPosition: userPosition,
                userProfile: userProfile,
                controller: controller,
                controllerState: controllerState,
                filters: filters,
              ),
              loading: () => const RestaurantListSkeleton(),
              error: (error, _) => _buildErrorState(error),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPermissionBanner(
    AsyncValue<LocationPermissionStatus> permissionStatus,
  ) => permissionStatus.when(
      data: (status) {
        if (status == LocationPermissionStatus.granted) {
          return const SizedBox.shrink();
        }
        final message = status == LocationPermissionStatus.serviceDisabled
            ? AppStrings.locationServiceDisabled
            : AppStrings.locationPermissionDenied;
        return Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.sm,
            AppSpacing.md,
            0,
          ),
          child: Container(
            width: double.infinity,
            padding: AppSpacing.cardPaddingCompact,
            decoration: BoxDecoration(
              color: context.appColors.surface,
              borderRadius: BorderRadius.circular(AppSpacing.borderRadius),
              border: Border.all(color: context.appColors.inputBorder),
            ),
            child: Row(
              children: [
                const Icon(Icons.location_off, color: AppColors.closed),
                AppSpacing.horizontalSm,
                Expanded(
                  child: Text(
                    message,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
                TextButton(
                  onPressed: () async {
                    await ref.read(locationServiceProvider).openAppSettings();
                  },
                  child: const Text('Settings'),
                ),
              ],
            ),
          ),
        );
      },
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
    );

  Widget _buildRestaurantList({
    required List<Restaurant> restaurants,
    required Position? userPosition,
    required UserProfile? userProfile,
    required RestaurantListController controller,
    required RestaurantListState controllerState,
    required RestaurantFilterParams filters,
  }) {
    final categorized = controller.buildCategorizedRestaurants(
      restaurants: restaurants,
      userPosition: userPosition,
      userProfile: userProfile,
    );

    return RefreshIndicator(
      onRefresh: controller.refresh,
      color: AppColors.gradientStart,
      backgroundColor: context.appColors.surface,
      displacement: 48,
      child: ListView(
        padding: AppSpacing.screenPaddingHorizontal,
        children: [
          if (controllerState.nearbyPlaces.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.md, bottom: AppSpacing.xs),
              child: Row(
                children: [
                  const Icon(Icons.explore_outlined, color: Colors.blueAccent),
                  AppSpacing.horizontalXs,
                  Text('Discovered Nearby', style: Theme.of(context).textTheme.titleMedium),
                ],
              ),
            ),
            Text('Found automatically via map search.', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: context.appColors.textSecondary)),
            AppSpacing.verticalSm,
            ...controllerState.nearbyPlaces.map((place) => NearbyPlaceCard(
              key: ValueKey('nearby-${place.placeId}'),
              place: place,
              userPosition: userPosition,
              onImport: () => _submitNearbyPlace(place, controller),
            )),
            const Divider(height: 32),
          ],

          _buildCategoryCarousel(restaurants, filters.cuisine ?? 'All'),

          if (restaurants.isEmpty && controllerState.nearbyPlaces.isEmpty)
            _buildEmptyState(),

          _buildNearYouSection(categorized.nearYou, userPosition),
          _buildPopularSection(categorized.openNow, userPosition, controller),
          _buildHiddenSection(categorized.hiddenSpots, userPosition, controller),
          _buildRecommendedSection(categorized.recommended, userPosition, userProfile, controller),

          ...categorized.allFiltered.map((restaurant) => RestaurantCard(
            key: ValueKey('rest-${restaurant.id}'),
            restaurant: restaurant,
            userPosition: userPosition,
            onTap: () => _onRestaurantTap(restaurant),
          )),
        ],
      ),
    );
  }

  Widget _buildEmptyState() => Center(
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 64),
      child: Column(
        children: [
          Icon(Icons.restaurant_menu, size: 64, color: context.appColors.textSecondary.withValues(alpha: 0.5)),
          AppSpacing.verticalMd,
          Text(AppStrings.noRestaurantsFound, style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: context.appColors.textSecondary)),
        ],
      ),
    ),
  );

  Widget _buildCategoryCarousel(
    List<Restaurant> restaurants,
    String selectedCuisine,
  ) {
    final categories = _buildCategoryItems(restaurants);
    if (categories.length <= 1) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.category, color: Colors.deepPurple),
              AppSpacing.horizontalXs,
              Text(
                'Categories',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ],
          ),
          AppSpacing.verticalSm,
          SizedBox(
            height: 36,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: categories.length,
              separatorBuilder: (_, __) => AppSpacing.horizontalSm,
              itemBuilder: (context, index) {
                final category = categories[index];
                final isSelected = selectedCuisine == category.label;
                final label = category.label == 'All'
                    ? 'All'
                    : '${category.label} · ${category.count}';
                return ChoiceChip(
                  label: Text(label),
                  selected: isSelected,
                  onSelected: (_) {
                    ref.read(filterProvider.notifier).setCuisine(category.label);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  List<_CategoryItem> _buildCategoryItems(List<Restaurant> restaurants) {
    if (restaurants.isEmpty) return const [];
    final counts = <String, int>{};
    for (final restaurant in restaurants) {
      final label = CuisineUtils.canonicalize(
        restaurant.cuisine,
        fallback: restaurant.cuisine,
      ).trim();
      if (label.isEmpty || label.toLowerCase() == 'unknown') {
        continue;
      }
      counts[label] = (counts[label] ?? 0) + 1;
    }

    final entries = counts.entries.toList()
      ..sort((a, b) {
        final cmp = b.value.compareTo(a.value);
        if (cmp != 0) return cmp;
        return a.key.compareTo(b.key);
      });

    final items = <_CategoryItem>[
      _CategoryItem(label: 'All', count: restaurants.length),
    ];
    for (final entry in entries.take(8)) {
      items.add(_CategoryItem(label: entry.key, count: entry.value));
    }
    return items;
  }

  Widget _buildNearYouSection(
    List<Restaurant> nearby,
    Position? userPosition,
  ) {
    if (nearby.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.near_me, color: Colors.indigo),
              AppSpacing.horizontalXs,
              Text(
                'Near you',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ],
          ),
          AppSpacing.verticalXs,
          Text(
            'Closest eats based on your current location.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: context.appColors.textSecondary,
                ),
          ),
          AppSpacing.verticalSm,
          ...nearby.map(
            (restaurant) => RestaurantCard(
              key: ValueKey('near-${restaurant.id}'),
              restaurant: restaurant,
              userPosition: userPosition,
              contextLabel: 'Near you',
              contextColor: Colors.indigo,
              onTap: () => _onRestaurantTap(restaurant),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPopularSection(
    List<Restaurant> popular,
    Position? userPosition,
    RestaurantListController controller,
  ) {
    if (popular.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.local_fire_department, color: Colors.deepOrange),
              AppSpacing.horizontalXs,
              Text(
                'Popular in Sta. Maria',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ],
          ),
          AppSpacing.verticalSm,
          ...popular.map(
            (restaurant) => RestaurantCard(
              key: ValueKey('popular-${restaurant.id}'),
              restaurant: restaurant,
              userPosition: userPosition,
              contextLabel: 'Popular',
              contextColor: Colors.deepOrange,
              contextDetail: controller.getPopularDetail(
                restaurant,
                userPosition,
              ),
              onTap: () => _onRestaurantTap(restaurant),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHiddenSection(
    List<Restaurant> hiddenSpots,
    Position? userPosition,
    RestaurantListController controller,
  ) {
    if (hiddenSpots.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.storefront, color: Colors.teal),
              AppSpacing.horizontalXs,
              Text(
                AppStrings.hiddenSpots,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ],
          ),
          AppSpacing.verticalSm,
          ...hiddenSpots.map(
            (restaurant) => RestaurantCard(
              key: ValueKey('hidden-${restaurant.id}'),
              restaurant: restaurant,
              userPosition: userPosition,
              contextLabel: controller.getHiddenSpotLabel(restaurant),
              contextColor: Colors.teal,
              contextDetail: controller.getHiddenSpotDetail(
                restaurant,
                userPosition,
              ),
              onTap: () => _onRestaurantTap(restaurant),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecommendedSection(
    List<Restaurant> recommendations,
    Position? userPosition,
    UserProfile? userProfile,
    RestaurantListController controller,
  ) {
    if (recommendations.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.star_rounded, color: Colors.amber),
              AppSpacing.horizontalXs,
              Text(
                'Recommended',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ],
          ),
          AppSpacing.verticalSm,
          ...recommendations.map(
            (restaurant) => RestaurantCard(
              key: ValueKey('rec-${restaurant.id}'),
              restaurant: restaurant,
              userPosition: userPosition,
              contextLabel: controller.getRecommendationLabel(
                restaurant,
                userProfile,
                userPosition,
              ),
              contextColor: Colors.amber.shade700,
              contextDetail: controller.getRecommendationDetail(
                restaurant,
                userProfile,
                userPosition,
              ),
              onTap: () => _onRestaurantTap(restaurant),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _submitNearbyPlace(
    NearbyPlace place,
    RestaurantListController controller,
  ) async {
    final error = await controller.submitNearbyPlace(place);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(error ?? 'Submitted for approval.'),
      ),
    );
  }

  Widget _buildErrorState(Object error) => Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline, size: 64, color: Colors.red),
          AppSpacing.verticalMd,
          Text('Error: $error'),
          AppSpacing.verticalMd,
          ElevatedButton(
            onPressed: () => ref.invalidate(filteredRestaurantsProvider),
            child: const Text('Retry'),
          ),
        ],
      ),
    );
}

class _CategoryItem {
  const _CategoryItem({required this.label, required this.count});

  final String label;
  final int count;
}
