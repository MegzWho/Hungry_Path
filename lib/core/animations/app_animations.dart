import 'package:flutter/material.dart';

/// Animation duration constants for consistent timing across the app.
abstract final class AppDurations {
  /// Instant feedback (button press, switch toggle)
  static const Duration instant = Duration(milliseconds: 100);

  /// Quick transitions (fade, scale)
  static const Duration fast = Duration(milliseconds: 200);

  /// Standard transitions (page transitions, modals)
  static const Duration normal = Duration(milliseconds: 300);

  /// Slow transitions (complex animations, onboarding)
  static const Duration slow = Duration(milliseconds: 500);

  /// Extra slow (splash screen, hero animations)
  static const Duration slower = Duration(milliseconds: 800);
}

/// Common animation curves used throughout the app.
abstract final class AppCurves {
  /// Standard easing for most animations
  static const Curve standard = Curves.easeInOut;

  /// For elements entering the screen
  static const Curve enter = Curves.easeOut;

  /// For elements leaving the screen
  static const Curve exit = Curves.easeIn;

  /// For bouncy/playful animations
  static const Curve bounce = Curves.elasticOut;

  /// For smooth deceleration
  static const Curve decelerate = Curves.decelerate;

  /// For emphasis animations
  static const Curve emphasis = Curves.easeOutBack;
}

/// Extension on Widget to add common animations.
extension AnimatedWidgetExtension on Widget {
  /// Wraps the widget with a fade-in animation.
  Widget fadeIn({
    Duration duration = AppDurations.normal,
    Curve curve = AppCurves.enter,
  }) =>
      TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: duration,
        curve: curve,
        builder: (context, value, child) => Opacity(
          opacity: value,
          child: child,
        ),
        child: this,
      );

  /// Wraps the widget with a slide-up + fade animation.
  Widget slideUpFadeIn({
    Duration duration = AppDurations.normal,
    Curve curve = AppCurves.enter,
    double offsetY = 20,
  }) =>
      TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: duration,
        curve: curve,
        builder: (context, value, child) => Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, offsetY * (1 - value)),
            child: child,
          ),
        ),
        child: this,
      );

  /// Wraps the widget with a scale animation.
  Widget scaleIn({
    Duration duration = AppDurations.fast,
    Curve curve = AppCurves.enter,
    double beginScale = 0.8,
  }) =>
      TweenAnimationBuilder<double>(
        tween: Tween(begin: beginScale, end: 1),
        duration: duration,
        curve: curve,
        builder: (context, value, child) => Transform.scale(
          scale: value,
          child: child,
        ),
        child: this,
      );
}

/// Animated visibility widget that smoothly shows/hides content.
class AnimatedVisibility extends StatelessWidget {
  const AnimatedVisibility({
    required this.visible,
    required this.child,
    super.key,
    this.duration = AppDurations.normal,
    this.curve = AppCurves.standard,
    this.replacement = const SizedBox.shrink(),
  });

  final bool visible;
  final Widget child;
  final Duration duration;
  final Curve curve;
  final Widget replacement;

  @override
  Widget build(BuildContext context) => AnimatedCrossFade(
        firstChild: child,
        secondChild: replacement,
        crossFadeState:
            visible ? CrossFadeState.showFirst : CrossFadeState.showSecond,
        duration: duration,
        firstCurve: curve,
        secondCurve: curve,
        sizeCurve: curve,
      );
}

/// Animated size wrapper that smoothly resizes content.
class SmoothResize extends StatelessWidget {
  const SmoothResize({
    required this.child,
    super.key,
    this.duration = AppDurations.normal,
    this.curve = AppCurves.standard,
    this.alignment = Alignment.topCenter,
  });

  final Widget child;
  final Duration duration;
  final Curve curve;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) => AnimatedSize(
        duration: duration,
        curve: curve,
        alignment: alignment,
        child: child,
      );
}

/// Staggered animation helper for list items.
class StaggeredListItem extends StatelessWidget {
  const StaggeredListItem({
    required this.index,
    required this.child,
    super.key,
    this.baseDelay = const Duration(milliseconds: 50),
    this.duration = AppDurations.normal,
  });

  final int index;
  final Widget child;
  final Duration baseDelay;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    final delay = Duration(milliseconds: baseDelay.inMilliseconds * index);

    return FutureBuilder<void>(
      future: Future<void>.delayed(delay),
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const SizedBox.shrink();
        }
        return child.slideUpFadeIn(duration: duration);
      },
    );
  }
}
