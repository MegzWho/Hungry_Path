import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart' as fmap;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hungry_path/core/analytics/performance_event.dart';
import 'package:hungry_path/core/analytics/performance_tracker.dart';
import 'package:hungry_path/core/constants/app_colors.dart';
import 'package:hungry_path/core/constants/app_spacing.dart';
import 'package:hungry_path/core/constants/app_strings.dart';
import 'package:hungry_path/core/constants/geo_bounds.dart';
import 'package:hungry_path/core/utils/cuisine_utils.dart';
import 'package:hungry_path/core/utils/distance_utils.dart';
import 'package:hungry_path/core/utils/time_utils.dart';
import 'package:hungry_path/data/models/restaurant.dart';
import 'package:hungry_path/data/models/restaurant_filter.dart';
import 'package:hungry_path/data/models/review.dart';
import 'package:hungry_path/features/reviews/widgets/star_rating.dart';
import 'package:hungry_path/providers/providers.dart';
import 'package:hungry_path/providers/review_providers.dart';
import 'package:hungry_path/services/map_tile_cache_service.dart';
import 'package:hungry_path/services/navigation_service.dart';
import 'package:hungry_path/services/photo_service.dart';
import 'package:hungry_path/services/places_service.dart';
import 'package:hungry_path/widgets/common/favorite_button.dart';
import 'package:hungry_path/widgets/common/shimmer_loading.dart';
import 'package:latlong2/latlong.dart' as latlng;

class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({
    super.key,
    this.focusLat,
    this.focusLng,
    this.focusName,
    this.initialRestaurant,
  });
  final double? focusLat;
  final double? focusLng;
  final String? focusName;
  final Restaurant? initialRestaurant;

  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen> {
  final fmap.MapController _flutterMapController = fmap.MapController();
  List<fmap.Marker> _restaurantMarkers = [];
  List<Restaurant> _latestRestaurants = [];
  List<NearbyPlace> _nearbyPlaces = [];
  bool _isLoading = true;
  bool _isLoadingNearby = false;
  bool _isNearbyVisible = true;
  latlng.LatLng? _searchLatLng;
  String? _searchLabel;
  int _selectedRadiusMeters = 5000;
  Timer? _nearbyRefreshTimer;
  ProviderSubscription<AsyncValue<List<Restaurant>>>? _restaurantSubscription;

  static const latlng.LatLng _defaultCenter =
      latlng.LatLng(GeoBounds.centerLat, GeoBounds.centerLng);
  static const List<int> _radiusOptions = [1000, 2000, 5000, 10000];
  static const Duration _nearbyRefreshInterval = Duration(minutes: 3);

  @override
  void initState() {
    super.initState();
    _restaurantSubscription = ref.listenManual(
      filteredRestaurantsProvider,
      (previous, next) {
        next.whenData(_updateMarkers);
      },
    );

    _loadInitialData();
    _startNearbyRefreshTimer();

    if (widget.initialRestaurant != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _onMarkerTap(widget.initialRestaurant!);
      });
    }
  }

  Future<void> _loadInitialData() async {
    final restaurants = await ref.read(filteredRestaurantsProvider.future);
    _updateMarkers(restaurants);
    await _fetchNearbyPlaces();
  }

  void _updateMarkers(List<Restaurant> restaurants) {
    _latestRestaurants = restaurants;
    final markers = restaurants.map((r) => fmap.Marker(
      point: latlng.LatLng(r.latitude, r.longitude),
      width: 44,
      height: 44,
      child: GestureDetector(
        onTap: () => _onMarkerTap(r),
        child: const Icon(Icons.location_on, color: Colors.red, size: 40),
      ),
    )).toList();

    for (final p in _nearbyPlaces) {
      markers.add(fmap.Marker(
        point: latlng.LatLng(p.latitude, p.longitude),
        width: 32,
        height: 32,
        child: GestureDetector(
          onTap: () => _onMarkerTap(Restaurant(
            id: -1,
            name: p.name,
            address: p.vicinity ?? '',
            latitude: p.latitude,
            longitude: p.longitude,
            cuisine: p.category ?? 'Eatery',
            phone: p.phone ?? '',
            openTime: '',
            closeTime: '',
            openingHours: p.openingHours ?? '',
            services: const [],
            priceLevel: null,
          )),
          child: const Icon(Icons.location_on, color: Colors.blueAccent, size: 28),
        ),
      ));
    }

    if (!mounted) return;
    setState(() {
      _restaurantMarkers = markers;
      _isLoading = false;
    });
  }

  void _onMarkerTap(Restaurant restaurant) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      useRootNavigator: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => EateryDetailModal(restaurant: restaurant),
    );
  }

  latlng.LatLng get _initialPosition {
    if (widget.focusLat != null && widget.focusLng != null) {
      return latlng.LatLng(widget.focusLat!, widget.focusLng!);
    }
    final loc = ref.read(currentLocationProvider).valueOrNull;
    return loc != null ? latlng.LatLng(loc.latitude, loc.longitude) : _defaultCenter;
  }

  Future<void> _fetchNearbyPlaces() async {
    if (_isLoadingNearby) return;
    setState(() => _isLoadingNearby = true);
    try {
      final loc = await ref.read(currentLocationProvider.future);
      final center = loc != null && GeoBounds.contains(loc.latitude, loc.longitude) ? loc : null;
      final results = await PlacesApi().nearbySearch(
        latitude: center?.latitude ?? GeoBounds.centerLat,
        longitude: center?.longitude ?? GeoBounds.centerLng,
        radiusMeters: _selectedRadiusMeters,
      );
      if (!mounted) return;
      setState(() {
        _nearbyPlaces = results;
        _isLoadingNearby = false;
        _updateMarkers(_latestRestaurants);
      });
    } catch (e) {
      if (mounted) setState(() => _isLoadingNearby = false);
    }
  }

  void _startNearbyRefreshTimer() {
    _nearbyRefreshTimer?.cancel();
    _nearbyRefreshTimer = Timer.periodic(_nearbyRefreshInterval, (_) => _fetchNearbyPlaces());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          fmap.FlutterMap(
            mapController: _flutterMapController,
            options: fmap.MapOptions(
              initialCenter: _initialPosition,
              initialZoom: widget.focusLat != null ? 16.0 : 14.0,
              cameraConstraint: fmap.CameraConstraint.contain(
                bounds: fmap.LatLngBounds(
                  const latlng.LatLng(GeoBounds.minLat, GeoBounds.minLng),
                  const latlng.LatLng(GeoBounds.maxLat, GeoBounds.maxLng),
                ),
              ),
            ),
            children: [
              fmap.TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.hungrypath',
                tileProvider: MapTileCacheService.tileProvider ?? fmap.NetworkTileProvider(),
              ),
              fmap.MarkerLayer(markers: _restaurantMarkers),
            ],
          ),
          if (_isLoading) const Positioned.fill(child: MapLoadingSkeleton()),
          Positioned(
            top: MediaQuery.of(context).padding.top + 8,
            left: 8,
            child: FloatingActionButton.small(
              onPressed: () => context.pop(),
              backgroundColor: Colors.white,
              child: const Icon(Icons.arrow_back, color: Colors.black),
            ),
          ),
          Positioned(
            top: MediaQuery.of(context).padding.top + 8,
            left: 56,
            right: 56,
            child: _buildSearchBar(),
          ),
          Positioned(
            top: MediaQuery.of(context).padding.top + 72,
            left: 56,
            right: 56,
            child: _buildNearbyControls(),
          ),
          Positioned(
            bottom: 32,
            left: 0,
            right: 0,
            child: Center(
              child: ElevatedButton.icon(
                onPressed: () => context.push('/restaurants'),
                icon: const Icon(Icons.list),
                label: const Text(AppStrings.viewList),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: AppColors.gradientStart,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  elevation: 4,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() => InkWell(
    onTap: _openPlaceSearch,
    child: Material(
      elevation: 2,
      borderRadius: BorderRadius.circular(12),
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            const Icon(Icons.search, color: Colors.grey),
            const SizedBox(width: 8),
            Expanded(child: Text(_searchLabel ?? 'Search places', style: const TextStyle(color: Colors.grey))),
          ],
        ),
      ),
    ),
  );

  Widget _buildNearbyControls() {
    if (!_isNearbyVisible) {
      return Align(
        alignment: Alignment.topRight,
        child: FloatingActionButton.small(
          onPressed: () => setState(() => _isNearbyVisible = true),
          backgroundColor: Colors.white,
          child: const Icon(Icons.tune, color: AppColors.gradientStart),
        ),
      );
    }
    return Material(
      elevation: 2,
      borderRadius: BorderRadius.circular(12),
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                const Text('Nearby', style: TextStyle(fontWeight: FontWeight.bold)),
                const Spacer(),
                IconButton(onPressed: _fetchNearbyPlaces, icon: const Icon(Icons.refresh, size: 18)),
                IconButton(onPressed: () => setState(() => _isNearbyVisible = false), icon: const Icon(Icons.close, size: 18)),
              ],
            ),
            Wrap(
              spacing: 8,
              children: _radiusOptions.map((m) => ChoiceChip(
                label: Text(m >= 1000 ? '${m ~/ 1000}km' : '${m}m'),
                selected: _selectedRadiusMeters == m,
                onSelected: (_) { setState(() => _selectedRadiusMeters = m); _fetchNearbyPlaces(); },
              )).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openPlaceSearch() async {
    final result = await showModalBottomSheet<_PlaceSelection>(
      context: context,
      isScrollControlled: true,
      builder: (context) => PlaceSearchSheet(placesApi: PlacesApi()),
    );
    if (result != null) {
      setState(() {
        _searchLatLng = latlng.LatLng(result.latitude, result.longitude);
        _searchLabel = result.name;
        _isNearbyVisible = false;
        _updateMarkers(_latestRestaurants);
      });
      _flutterMapController.move(_searchLatLng!, 16);
    }
  }

  @override
  void dispose() {
    _nearbyRefreshTimer?.cancel();
    _restaurantSubscription?.close();
    super.dispose();
  }
}

class EateryDetailModal extends ConsumerStatefulWidget {
  const EateryDetailModal({required this.restaurant, super.key});
  final Restaurant restaurant;

  @override
  ConsumerState<EateryDetailModal> createState() => _EateryDetailModalState();
}

class _EateryDetailModalState extends ConsumerState<EateryDetailModal> {
  int _activeTab = 0;
  double _userRating = 0;
  final TextEditingController _commentController = TextEditingController();

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final avgRating = ref.watch(averageRatingProvider(widget.restaurant.id));
    final isOpen = RestaurantFilter.isOpenNow(widget.restaurant);
    final photos = PhotoService().getPhotosForRestaurant(widget.restaurant.id, cuisine: widget.restaurant.cuisine);

    return DraggableScrollableSheet(
      initialChildSize: 0.6,
      minChildSize: 0.4,
      maxChildSize: 0.9,
      expand: false,
      builder: (context, scrollController) => SingleChildScrollView(
        controller: scrollController,
        child: Column(
          children: [
            Stack(
              children: [
                Container(
                  height: 200,
                  width: double.infinity,
                  color: Colors.grey[200],
                  child: photos.isNotEmpty 
                      ? Image.network(photos.first, fit: BoxFit.cover)
                      : const Icon(Icons.image_outlined, size: 64, color: Colors.grey),
                ),
                // Close Button
                Positioned(
                  top: 16,
                  right: 16,
                  child: IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                    style: IconButton.styleFrom(backgroundColor: Colors.white70),
                  ),
                ),
              ],
            ),

            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(child: Text(widget.restaurant.name, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold))),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(color: Colors.blue[50], borderRadius: BorderRadius.circular(8)),
                        child: Text(widget.restaurant.cuisine, style: const TextStyle(color: Colors.blue, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  avgRating.when(
                    data: (r) => Row(children: [StarRating(rating: r ?? 0, size: 18), const SizedBox(width: 8), Text('(${r?.toStringAsFixed(1) ?? "0.0"})', style: const TextStyle(fontWeight: FontWeight.bold))]),
                    loading: () => const SizedBox.shrink(),
                    error: (_, __) => const SizedBox.shrink(),
                  ),
                  const SizedBox(height: 16),
                  ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.location_on_outlined), title: Text(widget.restaurant.address), dense: true),
                  ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.access_time), title: Text('${TimeUtils.formatTimeRange(widget.restaurant.openTime, widget.restaurant.closeTime)} • ${isOpen ? "Open" : "Closed"}'), dense: true, textColor: isOpen ? Colors.green : Colors.red),
                  
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      // REPLACED Call Button with Favorite Button Large
                      if (widget.restaurant.id > 0)
                        Expanded(child: FavoriteButtonLarge(restaurantId: widget.restaurant.id)),
                      const SizedBox(width: 12),
                      Expanded(child: ElevatedButton.icon(onPressed: () => ref.read(navigationServiceProvider).openMapNavigation(latitude: widget.restaurant.latitude, longitude: widget.restaurant.longitude), icon: const Icon(Icons.near_me), label: const Text('Directions'), style: ElevatedButton.styleFrom(backgroundColor: Colors.blue, foregroundColor: Colors.white))),
                    ],
                  ),

                  const SizedBox(height: 24),
                  ToggleButtons(
                    isSelected: [_activeTab == 0, _activeTab == 1],
                    onPressed: (index) => setState(() => _activeTab = index),
                    borderRadius: BorderRadius.circular(12),
                    constraints: BoxConstraints(minWidth: (MediaQuery.of(context).size.width - 40) / 2, minHeight: 44),
                    children: const [Row(children: [Icon(Icons.restaurant_menu, size: 18), SizedBox(width: 8), Text('Menu')]), Row(children: [Icon(Icons.rate_review, size: 18), SizedBox(width: 8), Text('Reviews')])],
                  ),

                  const SizedBox(height: 24),
                  if (_activeTab == 0) _buildMenuView(),
                  if (_activeTab == 1) _buildReviewsView(),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuView() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text('Our Menu', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      const SizedBox(height: 16),
      _MenuItem(name: 'Classic Burger', price: '₱120.00', desc: 'Juicy beef patty with lettuce, tomato, and special sauce.'),
      _MenuItem(name: 'Crispy Fries', price: '₱60.00', desc: 'Golden crispy potato fries with salt.'),
    ],
  );

  Widget _buildReviewsView() {
    // FIXED: Allow reviews for all restaurants by removing the ID > 0 check
    final userId = ref.watch(sessionProvider).userId;
    final userReviewAsync = ref.watch(restaurantReviewsProvider(widget.restaurant.id));

    return userReviewAsync.when(
      data: (reviews) {
        final existingReview = reviews.where((r) => r.userId == userId).firstOrNull;
        if (existingReview != null) {
          return _buildExistingReviewView(existingReview);
        }
        return _buildNewReviewForm();
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => _buildNewReviewForm(), // Fallback to form on error (e.g. table not found)
    );
  }

  Widget _buildNewReviewForm() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text('Rate & Review', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      const SizedBox(height: 12),
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: Colors.blue[50]!.withOpacity(0.3), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.blue[100]!)),
        child: Column(
          children: [
            StarRating(
              rating: _userRating, 
              size: 32, 
              isEditable: true, 
              onRatingChanged: (rating) => setState(() => _userRating = rating),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _commentController,
              decoration: InputDecoration(hintText: 'Share your experience...', filled: true, fillColor: Colors.white, border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none)), 
              maxLines: 3,
            ),
            const SizedBox(height: 16),
            SizedBox(width: double.infinity, child: ElevatedButton(
              onPressed: _userRating == 0 ? null : () => _submitReview(), 
              child: const Text('Submit Review'),
            )),
          ],
        ),
      ),
    ],
  );

  Widget _buildExistingReviewView(Review review) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text('Your Review', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      const SizedBox(height: 12),
      Container(
        padding: const EdgeInsets.all(16),
        width: double.infinity,
        decoration: BoxDecoration(color: Colors.orange[50]!.withOpacity(0.3), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.orange[100]!)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                StarRating(rating: review.rating, size: 24),
                const Spacer(),
                TextButton.icon(
                  onPressed: () {
                    setState(() {
                      _userRating = review.rating;
                      _commentController.text = review.comment ?? '';
                    });
                    _showEditDialog(review);
                  },
                  icon: const Icon(Icons.edit, size: 16),
                  label: const Text('Edit'),
                ),
              ],
            ),
            if (review.comment?.isNotEmpty ?? false) ...[
              const SizedBox(height: 8),
              Text(review.comment!, style: const TextStyle(fontSize: 14)),
            ],
            const SizedBox(height: 8),
            Text('Submitted on ${TimeUtils.formatDate(review.createdAt)}', style: const TextStyle(fontSize: 10, color: Colors.grey)),
          ],
        ),
      ),
    ],
  );

  void _showEditDialog(Review review) {
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Update Your Review'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              StarRating(
                rating: _userRating, 
                size: 32, 
                isEditable: true, 
                onRatingChanged: (r) {
                  setDialogState(() => _userRating = r);
                  setState(() => _userRating = r);
                },
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _commentController,
                decoration: const InputDecoration(hintText: 'Updated comments...'),
                maxLines: 3,
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            ElevatedButton(onPressed: () {
              Navigator.pop(context);
              _submitReview(reviewId: review.id);
            }, child: const Text('Update')),
          ],
        ),
      ),
    );
  }

  Future<void> _submitReview({int? reviewId}) async {
    final repo = ref.read(reviewRepositoryProvider);
    final userId = ref.read(sessionProvider).userId;
    
    if (reviewId != null) {
      await repo.updateReviewResult(reviewId: reviewId, rating: _userRating, comment: _commentController.text);
    } else {
      await repo.addReviewResult(restaurantId: widget.restaurant.id, userId: userId, rating: _userRating, comment: _commentController.text);
    }
    
    ref.invalidate(restaurantReviewsProvider(widget.restaurant.id));
    ref.invalidate(averageRatingProvider(widget.restaurant.id));
  }
}

class _MenuItem extends StatelessWidget {
  const _MenuItem({required this.name, required this.price, required this.desc});
  final String name, price, desc;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(name, style: const TextStyle(fontWeight: FontWeight.bold)), Text(desc, style: const TextStyle(fontSize: 12, color: Colors.grey))])),
        Text(price, style: const TextStyle(color: Colors.blue, fontWeight: FontWeight.bold)),
      ],
    ),
  );
}

class PlaceSearchSheet extends StatefulWidget {
  const PlaceSearchSheet({required this.placesApi, super.key});
  final PlacesApi placesApi;
  @override
  State<PlaceSearchSheet> createState() => _PlaceSearchSheetState();
}

class _PlaceSearchSheetState extends State<PlaceSearchSheet> {
  final TextEditingController _controller = TextEditingController();
  List<PlacePrediction> _predictions = [];
  bool _isLoading = false;
  Timer? _debounce;

  void _onQueryChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () async {
      if (value.isEmpty) { setState(() => _predictions = []); return; }
      setState(() => _isLoading = true);
      final res = await widget.placesApi.autocomplete(value, minLat: GeoBounds.minLat, maxLat: GeoBounds.maxLat, minLng: GeoBounds.minLng, maxLng: GeoBounds.maxLng, strictBounds: true);
      if (mounted) setState(() { _predictions = res; _isLoading = false; });
    });
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: EdgeInsets.only(left: 16, right: 16, top: 16, bottom: MediaQuery.of(context).viewInsets.bottom + 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(controller: _controller, autofocus: true, decoration: const InputDecoration(hintText: 'Search places...', prefixIcon: Icon(Icons.search)), onChanged: _onQueryChanged),
          if (_isLoading) const LinearProgressIndicator(),
          if (_predictions.isNotEmpty) ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 300),
            child: ListView.builder(shrinkWrap: true, itemCount: _predictions.length, itemBuilder: (c, i) => ListTile(title: Text(_predictions[i].description), onTap: () async {
              final p = _predictions[i];
              if (p.latitude != null) { Navigator.pop(context, _PlaceSelection(latitude: p.latitude!, longitude: p.longitude!, name: p.name ?? p.description)); }
              else { final d = await widget.placesApi.details(p.placeId); if (mounted && d != null) Navigator.pop(context, _PlaceSelection(latitude: d.latitude, longitude: d.longitude, name: d.name)); }
            })),
          ),
        ],
      ),
    ),
  );
}

class _PlaceSelection {
  const _PlaceSelection({required this.latitude, required this.longitude, required this.name});
  final double latitude, longitude;
  final String name;
}
