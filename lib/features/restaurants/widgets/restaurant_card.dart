import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import 'package:hungry_path/core/constants/app_colors.dart';
import 'package:hungry_path/core/constants/app_spacing.dart';
import 'package:hungry_path/core/constants/app_strings.dart';
import 'package:hungry_path/core/utils/cuisine_utils.dart';
import 'package:hungry_path/core/utils/distance_utils.dart';
import 'package:hungry_path/data/models/restaurant.dart';
import 'package:hungry_path/data/models/restaurant_filter.dart';
import 'package:hungry_path/widgets/common/app_card.dart';
import 'package:hungry_path/widgets/common/favorite_button.dart';

/// Restaurant card widget migrated from item_restaurant.xml and RestaurantAdapter.java
/// Displays restaurant info in a card format for list view
class RestaurantCard extends StatelessWidget {

  const RestaurantCard({
    required this.restaurant, required this.onTap, super.key,
    this.userPosition,
    this.contextLabel,
    this.contextColor,
    this.contextDetail,
    this.showFavoriteButton = false,
    this.enableHero = true,
  });
  final Restaurant restaurant;
  final Position? userPosition;
  final VoidCallback onTap;
  final String? contextLabel;
  final Color? contextColor;
  final String? contextDetail;
  final bool showFavoriteButton;
  final bool enableHero;

  @override
  Widget build(BuildContext context) {
    final isOpen = RestaurantFilter.isOpenNow(restaurant);
    final distance = _calculateDistance();
    final cuisineLabel =
        CuisineUtils.canonicalize(restaurant.cuisine, fallback: restaurant.cuisine);
    
    // Build semantic label for screen readers
    final statusText = isOpen ? 'Open now' : 'Closed';
    final semanticLabel = '${restaurant.name}, $cuisineLabel cuisine, $statusText, $distance';

    // Wrap in RepaintBoundary for better list performance
    return RepaintBoundary(
      child: Semantics(
        label: semanticLabel,
        button: true,
        onTap: onTap,
        child: AppCardListItem(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Restaurant Name Row with Favorite Button
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _buildNameText(context),
                  ),
                  if (showFavoriteButton)
                    FavoriteButton(
                      restaurantId: restaurant.id,
                      size: 22,
                    ),
                ],
              ),
              AppSpacing.verticalXs,

              // Cuisine Type
              Text(
                cuisineLabel,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: context.appColors.textSecondary,
                    ),
              ),
              if (contextLabel != null && contextLabel!.isNotEmpty) ...[
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 2),
                  decoration: BoxDecoration(
                    color: (contextColor ?? Colors.teal).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(AppSpacing.borderRadiusCircular),
                  ),
                  child: Text(
                    contextLabel!,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: contextColor ?? Colors.teal,
                    ),
                  ),
                ),
              ],
              if (contextDetail != null && contextDetail!.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  contextDetail!,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: context.appColors.textSecondary,
                      ),
                ),
              ],
              AppSpacing.verticalSm,

              // Distance and Status Row
              Row(
                children: [
                  // Distance
                  Icon(
                    Icons.location_on_outlined,
                    size: 16,
                    color: context.appColors.textSecondary,
                    semanticLabel: 'Distance',
                  ),
                  AppSpacing.horizontalXs,
                  Text(
                    distance,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  AppSpacing.horizontalMd,

                  // Open/Closed Status
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: isOpen
                          ? AppColors.openNow.withValues(alpha: 0.1)
                          : AppColors.closed.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(AppSpacing.borderRadiusSmall),
                    ),
                    child: Text(
                      isOpen ? AppStrings.openNow : AppStrings.closed,
                      style: TextStyle(
                        color: isOpen ? AppColors.openNow : AppColors.closed,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNameText(BuildContext context) {
    final nameWidget = Text(
      restaurant.name,
      style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
          ),
    );

    if (!enableHero) return nameWidget;

    return Hero(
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
        child: nameWidget,
      ),
    );
  }

  String _calculateDistance() {
    if (userPosition == null) {
      return AppStrings.distanceUnavailable;
    }

    final meters = DistanceUtils.distanceFromPosition(
      userPosition: userPosition,
      targetLat: restaurant.latitude,
      targetLng: restaurant.longitude,
    );

    return DistanceUtils.formatDistanceOrUnavailable(meters);
  }
}
