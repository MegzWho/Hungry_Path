import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:hungry_path/core/constants/app_colors.dart';
import 'package:hungry_path/core/constants/app_spacing.dart';
import 'package:hungry_path/core/utils/distance_utils.dart';
import 'package:hungry_path/data/models/restaurant.dart';
import 'package:hungry_path/services/places_service.dart';
import 'package:hungry_path/widgets/common/app_card.dart';

class NearbyPlaceCard extends StatelessWidget {
  const NearbyPlaceCard({
    required this.place,
    super.key,
    this.userPosition,
    this.onImport, // Kept for backward compatibility but made optional
  });

  final NearbyPlace place;
  final Position? userPosition;
  final VoidCallback? onImport;

  @override
  Widget build(BuildContext context) {
    final distance = _calculateDistance();

    return AppCardListItem(
      elevation: AppCardElevation.low,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            place.name,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
          ),
          if (place.vicinity != null && place.vicinity!.isNotEmpty) ...[
            AppSpacing.verticalXs,
            Text(
              place.vicinity!,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: context.appColors.textSecondary,
                  ),
            ),
          ],
          AppSpacing.verticalSm,
          Row(
            children: [
              Icon(
                Icons.location_on_outlined,
                size: 16,
                color: context.appColors.textSecondary,
              ),
              AppSpacing.horizontalXs,
              Text(
                distance,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: () {
                  // Convert NearbyPlace to a temporary Restaurant object for the Map
                  final tempRestaurant = Restaurant(
                    id: -1, // Use a fake ID for discovered places
                    name: place.name,
                    address: place.vicinity ?? '',
                    latitude: place.latitude,
                    longitude: place.longitude,
                    cuisine: place.category ?? 'Eatery',
                    phone: place.phone ?? '',
                    openTime: '',
                    closeTime: '',
                    openingHours: place.openingHours ?? '', // FIXED: Added missing required parameter
                    services: const [],
                    priceLevel: null,
                  );

                  context.push('/map', extra: {
                    'lat': place.latitude,
                    'lng': place.longitude,
                    'name': place.name,
                    'restaurant': tempRestaurant,
                  });
                },
                icon: const Icon(Icons.map_outlined, size: 16),
                label: const Text('Show Restaurant'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _calculateDistance() {
    if (userPosition == null) return 'Distance unavailable';
    final meters = DistanceUtils.distanceFromPosition(
      userPosition: userPosition,
      targetLat: place.latitude,
      targetLng: place.longitude,
    );
    return DistanceUtils.formatDistanceOrUnavailable(meters);
  }
}
