import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

/// Accessibility utilities for HungryPath.
///
/// Provides helper methods and constants to ensure the app meets
/// WCAG 2.1 AA accessibility standards.
abstract final class A11y {
  // ============ Touch Target Sizes ============
  // WCAG 2.5.5: Target Size (Enhanced) - minimum 44x44 CSS pixels

  /// Minimum touch target size (44dp, WCAG 2.5.5)
  static const double minTouchTarget = 44;

  /// Large touch target size (48dp, Material 3 recommendation)
  static const double touchTargetLarge = 48;

  // ============ Contrast Ratios ============
  // WCAG 1.4.3: Contrast (Minimum) - 4.5:1 for normal text, 3:1 for large text

  /// Minimum contrast ratio for normal text (< 18pt or < 14pt bold)
  static const double contrastRatioNormal = 4.5;

  /// Minimum contrast ratio for large text (>= 18pt or >= 14pt bold)
  static const double contrastRatioLarge = 3;

  // ============ Text Sizes ============
  // WCAG 1.4.4: Resize Text - text should be resizable up to 200%

  /// Minimum readable text size
  static const double minTextSize = 12;

  /// Large text threshold for reduced contrast requirements
  static const double largeTextThreshold = 18;

  // ============ Semantic Labels ============

  /// Creates a semantic label for a restaurant card
  static String restaurantCardLabel({
    required String name,
    required String cuisine,
    required bool isOpen,
    String? distance,
  }) {
    final status = isOpen ? 'Open now' : 'Currently closed';
    final distanceText = distance != null ? ', $distance away' : '';
    return '$name, $cuisine cuisine, $status$distanceText';
  }

  /// Creates a semantic label for a rating
  static String ratingLabel(double rating, {int? reviewCount}) {
    final stars = rating.toStringAsFixed(1);
    final reviews = reviewCount != null ? ', $reviewCount reviews' : '';
    return 'Rated $stars out of 5 stars$reviews';
  }

  /// Creates a semantic label for a favorite button
  static String favoriteButtonLabel(bool isFavorite, String restaurantName) => isFavorite
        ? 'Remove $restaurantName from favorites'
        : 'Add $restaurantName to favorites';

  /// Creates a semantic label for navigation
  static String navigationLabel(String destination) => 'Navigate to $destination';

  /// Creates a semantic label for opening hours
  static String hoursLabel(String hours, bool isOpen) {
    final status = isOpen ? 'Currently open' : 'Currently closed';
    return '$status, Hours: $hours';
  }

  // ============ Helper Widgets ============

  /// Wraps a widget with semantic information for screen readers
  static Widget semanticButton({
    required Widget child,
    required String label,
    VoidCallback? onTap,
    bool button = true,
    bool enabled = true,
  }) =>
      Semantics(
        label: label,
        button: button,
        enabled: enabled,
        onTap: onTap,
        child: ExcludeSemantics(child: child),
      );

  /// Wraps an image with semantic description
  static Widget semanticImage({
    required Widget child,
    required String description,
    bool excludeFromSemantics = false,
  }) =>
      Semantics(
        image: true,
        label: description,
        excludeSemantics: excludeFromSemantics,
        child: child,
      );

  /// Creates an accessible tap target that meets minimum size requirements
  static Widget accessibleTapTarget({
    required Widget child,
    required VoidCallback? onTap,
    String? tooltip,
    double minSize = minTouchTarget,
  }) {
    var result = SizedBox(
      width: minSize,
      height: minSize,
      child: Center(child: child),
    );

    if (tooltip != null) {
      result = Tooltip(
        message: tooltip,
        child: result,
      ) as SizedBox;
    }

    return InkWell(
      onTap: onTap,
      customBorder: const CircleBorder(),
      child: result,
    );
  }
}

/// Extension on Widget to add accessibility features
extension AccessibilityExtension on Widget {
  /// Adds semantic label to the widget
  Widget withSemantics({
    String? label,
    String? hint,
    bool? button,
    bool? header,
    bool? link,
    bool? image,
    bool excludeSemantics = false,
  }) =>
      Semantics(
        label: label,
        hint: hint,
        button: button,
        header: header,
        link: link,
        image: image,
        excludeSemantics: excludeSemantics,
        child: this,
      );

  /// Wraps the widget to meet minimum touch target size
  Widget withMinTouchTarget({double size = A11y.minTouchTarget}) => SizedBox(
        width: size,
        height: size,
        child: Center(child: this),
      );
}

/// Mixin for widgets that need accessibility announcements
mixin AccessibilityAnnouncementsMixin<T extends StatefulWidget> on State<T> {
  /// Announces a message to screen readers
  void announce(String message) {
    SemanticsService.announce(message, TextDirection.ltr);
  }

  /// Announces loading state
  void announceLoading([String? context]) {
    final message = context != null ? 'Loading $context' : 'Loading';
    announce(message);
  }

  /// Announces completion
  void announceComplete([String? context]) {
    final message = context != null ? '$context complete' : 'Complete';
    announce(message);
  }

  /// Announces an error
  void announceError(String error) {
    announce('Error: $error');
  }
}
