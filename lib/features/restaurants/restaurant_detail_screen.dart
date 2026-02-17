import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:hungry_path/core/constants/app_colors.dart';
import 'package:hungry_path/core/constants/app_spacing.dart';
import 'package:hungry_path/core/constants/app_strings.dart';
import 'package:hungry_path/core/extensions/context_extensions.dart';
import 'package:hungry_path/core/utils/cuisine_utils.dart';
import 'package:hungry_path/core/utils/distance_utils.dart';
import 'package:hungry_path/core/utils/time_utils.dart';
import 'package:hungry_path/data/models/restaurant.dart';
import 'package:hungry_path/data/models/restaurant_filter.dart';
import 'package:hungry_path/data/models/user_profile.dart';
import 'package:hungry_path/features/restaurants/widgets/restaurant_submission_sheet.dart';
import 'package:hungry_path/features/reviews/widgets/star_rating.dart';
import 'package:hungry_path/providers/providers.dart';
import 'package:hungry_path/providers/review_providers.dart';
import 'package:hungry_path/services/photo_service.dart';
import 'package:hungry_path/services/share_service.dart';
import 'package:hungry_path/widgets/common/app_button.dart';
import 'package:hungry_path/widgets/common/favorite_button.dart';
import 'package:hungry_path/widgets/common/photo_gallery.dart';
import 'package:hungry_path/widgets/common/restaurant_qr_code.dart';
import 'package:hungry_path/widgets/common/shimmer_loading.dart';

/// Restaurant detail screen migrated from RestaurantDetailActivity.java
/// Shows full restaurant info with directions and map buttons
class RestaurantDetailScreen extends ConsumerStatefulWidget {
  const RestaurantDetailScreen({
    required this.restaurantId,
    super.key,
  });
  final int restaurantId;

  @override
  ConsumerState<RestaurantDetailScreen> createState() =>
      _RestaurantDetailScreenState();
}

class _RestaurantDetailScreenState
    extends ConsumerState<RestaurantDetailScreen> {
  bool _loggedView = false;

  @override
  void didUpdateWidget(covariant RestaurantDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.restaurantId != widget.restaurantId) {
      _loggedView = false;
    }
  }

  final PhotoService _photoService = PhotoService();
  final ShareService _shareService = ShareService();

  @override
  Widget build(BuildContext context) {
    final restaurantAsync =
        ref.watch(restaurantByIdProvider(widget.restaurantId));
    final navigationService = ref.watch(navigationServiceProvider);
    final userProfile = ref.watch(currentUserProfileProvider).valueOrNull;
    final userPosition = ref.watch(currentLocationProvider).valueOrNull;

    return Scaffold(
      backgroundColor: context.appColors.background,
      appBar: AppBar(
        title: const Text('Restaurant Details'),
        elevation: 0,
        scrolledUnderElevation: 2,
        backgroundColor: context.appColors.surface,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
        actions: [
          FavoriteButton(restaurantId: widget.restaurantId),
          IconButton(
            icon: const Icon(Icons.qr_code),
            tooltip: 'Show QR Code',
            onPressed: () => _showQrCode(context, restaurantAsync.valueOrNull),
          ),
          IconButton(
            icon: const Icon(Icons.share),
            tooltip: 'Share',
            onPressed: () => _shareRestaurant(restaurantAsync.valueOrNull),
          ),
        ],
      ),
      body: restaurantAsync.when(
        data: (restaurant) {
          if (restaurant == null) {
            return const Center(child: Text('Restaurant not found'));
          }

          final isOpen = RestaurantFilter.isOpenNow(restaurant);
          final cuisineLabel = CuisineUtils.canonicalize(
            restaurant.cuisine,
            fallback: restaurant.cuisine,
          );
          final whyReason = _buildRecommendationReason(
            restaurant,
            userProfile,
            userPosition,
          );
          if (!_loggedView) {
            _loggedView = true;
            WidgetsBinding.instance.addPostFrameCallback((_) async {
              await ref
                  .read(userPreferenceServiceProvider)
                  .recordRestaurantView(restaurant);
              ref.invalidate(currentUserProfileProvider);
            });
          }

          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Photo Gallery with Gradient Overlay
                Stack(
                  children: [
                    _buildPhotoGallery(context, restaurant),
                    Positioned(
                      bottom: 0,
                      left: 0,
                      right: 0,
                      height: 80,
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.transparent,
                              Colors.black.withOpacity(0.4),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header Section (Name, Cuisine, Status)
                      _buildHeaderSection(
                        context, 
                        restaurant, 
                        cuisineLabel, 
                        isOpen,
                      ),
                      
                      const SizedBox(height: 24),

                      // Reviews Summary Card
                      _buildReviewsSummary(context, restaurant),
                      
                      const SizedBox(height: 16),

                      // Recommendation Box
                      if (whyReason != null) ...[
                        _buildRecommendationBox(context, whyReason),
                        const SizedBox(height: 24),
                      ],

                      // Info Group (Address, Hours, Budget, Services)
                      Container(
                        decoration: BoxDecoration(
                          color: context.appColors.cardBackground,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: context.appColors.divider.withOpacity(0.5),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.03),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Column(
                          children: [
                            _buildInfoTile(
                              context,
                              title: AppStrings.address,
                              value: restaurant.address,
                              icon: Icons.location_on_outlined,
                              isFirst: true,
                            ),
                            const Divider(height: 1, indent: 56),
                            _buildInfoTile(
                              context,
                              title: AppStrings.hours,
                              value: (restaurant.openingHours ?? '').trim().isNotEmpty
                                  ? restaurant.openingHours!
                                  : TimeUtils.formatTimeRange(
                                      restaurant.openTime,
                                      restaurant.closeTime,
                                    ),
                              icon: Icons.access_time_outlined,
                            ),
                             if (restaurant.priceLevel != null) ...[
                              const Divider(height: 1, indent: 56),
                              _buildInfoTile(
                                context,
                                title: 'Budget',
                                value: _formatPriceLevel(restaurant.priceLevel!),
                                icon: Icons.attach_money,
                              ),
                            ],
                            if (restaurant.services.isNotEmpty) ...[
                              const Divider(height: 1, indent: 56),
                              _buildInfoTile(
                                context,
                                title: AppStrings.services,
                                value: restaurant.services.join(', '),
                                icon: Icons.room_service_outlined,
                              ),
                            ],
                            const Divider(height: 1, indent: 56),
                            _buildInfoTile(
                              context,
                              title: AppStrings.phone,
                              value: restaurant.phone,
                              icon: Icons.phone_outlined,
                              onTap: () => navigationService
                                  .makePhoneCall(restaurant.phone),
                              isLast: true,
                              isLink: true,
                            ),
                          ],
                        ),
                      ),
                      
                      const SizedBox(height: 32),

                      // Action Buttons
                      _buildActionButtons(context, restaurant),
                      
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
        loading: () => const DetailHeaderSkeleton(),
        error: (error, _) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 64, color: Colors.red),
              AppSpacing.verticalMd,
              Text('Error: $error'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderSection(
    BuildContext context, 
    Restaurant restaurant, 
    String cuisineLabel, 
    bool isOpen,
  ) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Name with Hero
        Hero(
          tag: 'restaurant-name-${restaurant.id}',
          flightShuttleBuilder: (
            flightContext,
            animation,
            flightDirection,
            fromHeroContext,
            toHeroContext,
          ) => DefaultTextStyle(
            style: DefaultTextStyle.of(toHeroContext).style,
            child: toHeroContext.widget,
          ),
          child: Material(
            type: MaterialType.transparency,
            child: Text(
              restaurant.name,
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                    height: 1.2,
                  ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        
        // Cuisine and Status Row
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 4,
              ),
              decoration: BoxDecoration(
                color: isOpen
                    ? AppColors.openNow.withOpacity(0.1)
                    : AppColors.closed.withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isOpen
                      ? AppColors.openNow.withOpacity(0.2)
                      : AppColors.closed.withOpacity(0.2),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isOpen ? AppColors.openNow : AppColors.closed,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    isOpen ? AppStrings.openNow : AppStrings.closed,
                    style: TextStyle(
                      color: isOpen ? AppColors.openNow : AppColors.closed,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Text(
              cuisineLabel,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: context.appColors.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
            ),
          ],
        ),
      ],
    );

  Widget _buildRecommendationBox(BuildContext context, String reason) => Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primary.withOpacity(0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.primary.withOpacity(0.2),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.auto_awesome, // More modern than lightbulb
            color: AppColors.primary,
            size: 20,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              reason,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: context.appColors.textPrimary,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );

  Widget _buildInfoTile(
    BuildContext context, {
    required String title,
    required String value,
    required IconData icon,
    VoidCallback? onTap,
    bool isFirst = false,
    bool isLast = false,
    bool isLink = false,
  }) => InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: context.appColors.surfaceVariant,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                icon,
                size: 20,
                color: isLink ? AppColors.primary : context.appColors.icon,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          color: context.appColors.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    value,
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: isLink 
                              ? AppColors.primary 
                              : context.appColors.textPrimary,
                          fontWeight: isLink ? FontWeight.w600 : FontWeight.w400,
                          height: 1.3,
                        ),
                  ),
                ],
              ),
            ),
            if (isLink)
              Icon(
                Icons.chevron_right,
                color: AppColors.primary.withOpacity(0.5),
                size: 20,
              ),
          ],
        ),
      ),
    );

  Widget _buildActionButtons(BuildContext context, Restaurant restaurant) => Column(
      children: [
        // Primary: Get Directions
        AppButton(
          label: AppStrings.getDirections,
          onPressed: () => _openDirections(restaurant),
          icon: Icons.directions,
          fullWidth: true,
          size: AppButtonSize.large,
        ),
        const SizedBox(height: 12),

        // Secondary Row
        Row(
          children: [
            Expanded(
              child: AppButton(
                label: AppStrings.showOnMap,
                onPressed: () => _showOnMap(context, restaurant),
                icon: Icons.map_outlined,
                variant: AppButtonVariant.secondary,
                fullWidth: true,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: AppButton(
                label: 'Reviews',
                onPressed: () => context.push('/reviews/${restaurant.id}'),
                icon: Icons.rate_review_outlined,
                variant: AppButtonVariant.secondary,
                fullWidth: true,
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),

        // Tertiary Actions
        Divider(color: context.appColors.divider),
        const SizedBox(height: 16),
        
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            TextButton.icon(
              onPressed: () => _openSubmissionSheet(
                context,
                restaurant,
                SubmissionMode.update,
              ),
              icon: Icon(Icons.edit_outlined, size: 18, color: context.appColors.textSecondary),
              label: Text(
                'Suggest Edit',
                style: TextStyle(color: context.appColors.textSecondary),
              ),
            ),
            TextButton.icon(
              onPressed: () => _openSubmissionSheet(
                context,
                restaurant,
                SubmissionMode.report,
              ),
              icon: Icon(Icons.flag_outlined, size: 18, color: context.appColors.textSecondary),
              label: Text(
                'Report Issue',
                style: TextStyle(color: context.appColors.textSecondary),
              ),
            ),
          ],
        ),
      ],
    );

  Future<void> _openDirections(Restaurant restaurant) async {
    final navigationService = ref.read(navigationServiceProvider);
    await navigationService.openGoogleMapsNavigation(
      latitude: restaurant.latitude,
      longitude: restaurant.longitude,
    );
  }

  void _showOnMap(BuildContext context, Restaurant restaurant) {
    context.push('/map', extra: {
      'lat': restaurant.latitude,
      'lng': restaurant.longitude,
      'name': restaurant.name,
    },);
  }

  String? _buildRecommendationReason(
    Restaurant restaurant,
    UserProfile? profile,
    Position? userPosition,
  ) {
    final reasons = <String>[];
    final cuisine =
        CuisineUtils.canonicalize(restaurant.cuisine, fallback: '').toLowerCase();

    if (profile != null && cuisine.isNotEmpty) {
      if (profile.favoriteCuisines
          .map((item) => item.toLowerCase())
          .contains(cuisine)) {
        reasons.add('Matches your favorite cuisine');
      } else if (profile.recentCuisines
          .map((item) => item.toLowerCase())
          .contains(cuisine)) {
        reasons.add('Based on your recent views');
      }
    }

    if (RestaurantFilter.isHiddenSpot(restaurant)) {
      reasons.add('Small/local hidden spot');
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

    if (reasons.isEmpty) return null;
    return 'Why this place: ${reasons.join(' • ')}';
  }

  String _formatPriceLevel(int level) {
    if (level < 1) return r'$';
    if (level > 4) return r'$$$$';
    return List.filled(level, r'$').join();
  }

  Future<void> _openSubmissionSheet(
    BuildContext context,
    Restaurant restaurant,
    SubmissionMode mode,
  ) async {
    final session = ref.read(sessionProvider);
    final client = ref.read(supabaseClientProvider);
    if (client == null) {
      context.showErrorSnackBar('Supabase not configured.');
      return;
    }
    if (!session.isLoggedIn) {
      context.showErrorSnackBar('Please log in to submit changes.');
      return;
    }

    final payload = await showModalBottomSheet<RestaurantSubmissionPayload>(
      context: context,
      isScrollControlled: true,
      builder: (context) => RestaurantSubmissionSheet(
        restaurant: restaurant,
        mode: mode,
      ),
    );

    if (payload == null) return;

    try {
      await client.from('restaurant_submissions').insert({
        'restaurant_id': restaurant.id,
        'submitted_by': session.userId,
        'name': payload.name,
        'address': payload.address,
        'latitude': restaurant.latitude,
        'longitude': restaurant.longitude,
        'cuisine': CuisineUtils.canonicalize(payload.cuisine),
        'phone': payload.phone,
        'open_time': payload.openTime,
        'close_time': payload.closeTime,
        'opening_hours': payload.openingHours,
        'services': payload.services,
        'price_level': payload.priceLevel,
        'submission_type': payload.submissionType,
        'submitter_notes': payload.notes,
        'status': 'pending',
      });
      if (context.mounted) {
        context.showSuccessSnackBar('Submission sent for review.');
      }
    } on Exception catch (error) {
      if (context.mounted) {
        context.showErrorSnackBar('Submit failed: $error');
      }
    }
  }

  Widget _buildPhotoGallery(BuildContext context, Restaurant restaurant) {
    final photos = _photoService.getPhotosForRestaurant(
      restaurant.id,
      cuisine: restaurant.cuisine,
    );

    return PhotoGallery(
      photoUrls: photos,
      height: 220,
      onPhotoTap: (index) {
        context.push('/photos', extra: {
          'photoUrls': photos,
          'initialIndex': index,
          'restaurantName': restaurant.name,
        },);
      },
    );
  }

  Widget _buildReviewsSummary(BuildContext context, Restaurant restaurant) {
    final avgRating = ref.watch(averageRatingProvider(restaurant.id));
    final reviewCount = ref.watch(reviewCountProvider(restaurant.id));

    return Container(
      decoration: BoxDecoration(
        color: context.appColors.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.appColors.divider),
      ),
      child: InkWell(
        onTap: () => context.push('/reviews/${restaurant.id}'),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Reviews',
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: context.appColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  avgRating.when(
                    data: (rating) {
                      if (rating == null) {
                        return Text(
                          'No ratings',
                          style: Theme.of(context).textTheme.titleMedium,
                        );
                      }
                      return Row(
                        children: [
                          Text(
                            rating.toStringAsFixed(1),
                            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: context.appColors.textPrimary,
                            ),
                          ),
                          const SizedBox(width: 8),
                          StarRating(rating: rating),
                        ],
                      );
                    },
                    loading: () => const SizedBox(
                      width: 60,
                      height: 20,
                      child: LinearProgressIndicator(),
                    ),
                    error: (_, __) => const Text('--'),
                  ),
                ],
              ),
              const Spacer(),
              reviewCount.when(
                data: (count) => Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      count.toString(),
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      count == 1 ? 'review' : 'reviews',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: context.appColors.textSecondary,
                      ),
                    ),
                  ],
                ),
                loading: () => const SizedBox.shrink(),
                error: (_, __) => const SizedBox.shrink(),
              ),
              const SizedBox(width: 12),
              Icon(
                Icons.chevron_right,
                color: context.appColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showQrCode(BuildContext context, Restaurant? restaurant) {
    if (restaurant == null) return;

    QrCodeDialog.show(
      context,
      restaurantId: restaurant.id,
      restaurantName: restaurant.name,
    );
  }

  Future<void> _shareRestaurant(Restaurant? restaurant) async {
    if (restaurant == null) return;

    await _shareService.shareRestaurant(restaurant);
  }
}
