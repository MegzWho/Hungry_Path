import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:hungry_path/core/constants/app_colors.dart';
import 'package:hungry_path/core/constants/app_spacing.dart';
import 'package:hungry_path/providers/favorites_providers.dart';

class FavoriteButton extends ConsumerWidget {
  const FavoriteButton({
    required this.restaurantId,
    super.key,
    this.size = 24,
    this.showBackground = false,
  });

  final int restaurantId;
  final double size;
  final bool showBackground;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isFavorite = ref.watch(isFavoriteProvider(restaurantId));
    final semanticLabel =
        isFavorite ? 'Remove from favorites' : 'Add to favorites';

    final icon = Icon(
      isFavorite ? Icons.favorite : Icons.favorite_border,
      color: isFavorite ? Colors.red : context.appColors.textSecondary,
      size: size,
      semanticLabel: semanticLabel,
    );

    if (showBackground) {
      return Semantics(
        button: true,
        label: semanticLabel,
        child: Material(
          color: context.appColors.surface.withValues(alpha: 0.9),
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: () => _toggleFavorite(context, ref, isFavorite),
            child: SizedBox(
              width: AppInteraction.iconButtonSize,
              height: AppInteraction.iconButtonSize,
              child: Center(child: icon),
            ),
          ),
        ),
      );
    }

    return SizedBox(
      width: AppInteraction.iconButtonSize,
      height: AppInteraction.iconButtonSize,
      child: IconButton(
        icon: icon,
        onPressed: () => _toggleFavorite(context, ref, isFavorite),
        tooltip: semanticLabel,
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints(
          minWidth: AppInteraction.iconButtonSize,
          minHeight: AppInteraction.iconButtonSize,
        ),
      ),
    );
  }

  void _toggleFavorite(BuildContext context, WidgetRef ref, bool isFavorite) {
    ref.read(favoriteIdsProvider.notifier).toggleFavorite(restaurantId);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isFavorite ? 'Removed from favorites' : 'Added to favorites',
        ),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

class FavoriteButtonLarge extends ConsumerWidget {
  const FavoriteButtonLarge({
    required this.restaurantId,
    super.key,
  });

  final int restaurantId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isFavorite = ref.watch(isFavoriteProvider(restaurantId));
    final theme = Theme.of(context);

    return OutlinedButton.icon(
      onPressed: () {
        ref.read(favoriteIdsProvider.notifier).toggleFavorite(restaurantId);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isFavorite ? 'Removed from favorites' : 'Added to favorites',
            ),
            duration: const Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
          ),
        );
      },
      icon: Icon(
        isFavorite ? Icons.favorite : Icons.favorite_border,
        color: isFavorite ? Colors.red : theme.colorScheme.primary,
      ),
      label: Text(isFavorite ? 'Saved' : 'Save'),
      style: OutlinedButton.styleFrom(
        foregroundColor: isFavorite ? Colors.red : theme.colorScheme.primary,
        side: BorderSide(
          color: isFavorite ? Colors.red : theme.colorScheme.outline,
        ),
      ),
    );
  }
}
