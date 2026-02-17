import 'package:flutter/material.dart';

import 'package:hungry_path/core/constants/app_spacing.dart';

/// Card elevation presets for consistent shadow depth
enum AppCardElevation {
  /// No elevation (flat card)
  flat(0),

  /// Low elevation (elevation: 2)
  low(2),

  /// Medium elevation (elevation: 4, default)
  medium(4),

  /// High elevation (elevation: 8)
  high(8);

  const AppCardElevation(this.value);
  final double value;
}

/// Unified card widget that provides consistent styling across the app.
///
/// Usage:
/// ```dart
/// AppCard(
///   child: Text('Card content'),
///   onTap: () => print('Card tapped'),
/// )
/// ```
class AppCard extends StatelessWidget {
  const AppCard({
    required this.child,
    super.key,
    this.onTap,
    this.onLongPress,
    this.elevation = AppCardElevation.medium,
    this.padding,
    this.margin,
    this.borderRadius,
    this.color,
    this.borderColor,
    this.borderWidth,
    this.clipBehavior = Clip.none,
  });

  /// The widget below this widget in the tree
  final Widget child;

  /// Called when the card is tapped
  final VoidCallback? onTap;

  /// Called when the card is long pressed
  final VoidCallback? onLongPress;

  /// Card shadow elevation
  final AppCardElevation elevation;

  /// Internal padding, defaults to [AppSpacing.cardPadding]
  final EdgeInsetsGeometry? padding;

  /// External margin
  final EdgeInsetsGeometry? margin;

  /// Custom border radius, defaults to [AppSpacing.borderRadius]
  final double? borderRadius;

  /// Background color (uses theme surface color if not specified)
  final Color? color;

  /// Border color for outlined cards
  final Color? borderColor;

  /// Border width (only applies when borderColor is set)
  final double? borderWidth;

  /// Clip behavior for card content
  final Clip clipBehavior;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final effectiveBorderRadius =
        BorderRadius.circular(borderRadius ?? AppSpacing.borderRadius);

    Widget cardContent = Padding(
      padding: padding ?? AppSpacing.cardPadding,
      child: child,
    );

    if (onTap != null || onLongPress != null) {
      cardContent = InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        borderRadius: effectiveBorderRadius,
        child: cardContent,
      );
    }

    return Card(
      margin: margin ?? EdgeInsets.zero,
      elevation: elevation.value,
      color: color ?? theme.cardColor,
      clipBehavior: clipBehavior,
      shape: RoundedRectangleBorder(
        borderRadius: effectiveBorderRadius,
        side: borderColor != null
            ? BorderSide(
                color: borderColor!,
                width: borderWidth ?? 1,
              )
            : BorderSide.none,
      ),
      child: cardContent,
    );
  }
}

/// A compact variant of [AppCard] with reduced padding.
///
/// Useful for list items or tighter layouts.
class AppCardCompact extends StatelessWidget {
  const AppCardCompact({
    required this.child,
    super.key,
    this.onTap,
    this.elevation = AppCardElevation.low,
    this.margin,
  });

  final Widget child;
  final VoidCallback? onTap;
  final AppCardElevation elevation;
  final EdgeInsetsGeometry? margin;

  @override
  Widget build(BuildContext context) => AppCard(
        padding: AppSpacing.cardPaddingCompact,
        elevation: elevation,
        margin: margin,
        onTap: onTap,
        child: child,
      );
}

/// A list-item styled card with bottom margin for use in ListView.
///
/// Includes standard bottom spacing between cards.
class AppCardListItem extends StatelessWidget {
  const AppCardListItem({
    required this.child,
    super.key,
    this.onTap,
    this.elevation = AppCardElevation.medium,
    this.bottomSpacing,
  });

  final Widget child;
  final VoidCallback? onTap;
  final AppCardElevation elevation;

  /// Space below the card, defaults to [AppSpacing.sm]
  final double? bottomSpacing;

  @override
  Widget build(BuildContext context) => AppCard(
        margin: EdgeInsets.only(bottom: bottomSpacing ?? AppSpacing.sm),
        elevation: elevation,
        onTap: onTap,
        child: child,
      );
}
