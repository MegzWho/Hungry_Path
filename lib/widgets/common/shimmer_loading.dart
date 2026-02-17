import 'package:flutter/material.dart';

import 'package:hungry_path/core/constants/app_spacing.dart';

/// Shimmer effect widget for loading states.
///
/// Creates a shimmering gradient effect that animates across the child widget,
/// commonly used as a placeholder while content is loading.
class ShimmerLoading extends StatefulWidget {
  const ShimmerLoading({
    required this.child,
    super.key,
    this.baseColor,
    this.highlightColor,
    this.duration = const Duration(milliseconds: 1500),
  });

  /// The widget to apply the shimmer effect to
  final Widget child;

  /// Base color of the shimmer (defaults to grey.shade300 / grey.shade700)
  final Color? baseColor;

  /// Highlight color of the shimmer (defaults to grey.shade100 / grey.shade600)
  final Color? highlightColor;

  /// Duration of one shimmer cycle
  final Duration duration;

  @override
  State<ShimmerLoading> createState() => _ShimmerLoadingState();
}

class _ShimmerLoadingState extends State<ShimmerLoading>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final baseColor =
        widget.baseColor ?? (isDark ? Colors.grey.shade800 : Colors.grey.shade300);
    final highlightColor =
        widget.highlightColor ?? (isDark ? Colors.grey.shade700 : Colors.grey.shade100);

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) => ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (bounds) => LinearGradient(
              colors: [
                baseColor,
                highlightColor,
                baseColor,
              ],
              stops: const [0.0, 0.5, 1.0],
              transform: _SlidingGradientTransform(
                slidePercent: _controller.value,
              ),
            ).createShader(bounds),
          child: child,
        ),
      child: widget.child,
    );
  }
}

class _SlidingGradientTransform extends GradientTransform {
  const _SlidingGradientTransform({required this.slidePercent});

  final double slidePercent;

  @override
  Matrix4? transform(Rect bounds, {TextDirection? textDirection}) => Matrix4.translationValues(
      bounds.width * (slidePercent * 2 - 1),
      0,
      0,
    );
}

/// Pre-built skeleton shapes for common UI elements.
abstract final class SkeletonShapes {
  /// Rectangular skeleton with rounded corners
  static Widget box({
    double? width,
    double height = 16,
    double borderRadius = AppSpacing.borderRadius,
  }) =>
      Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(borderRadius),
        ),
      );

  /// Circular skeleton (avatars, icons)
  static Widget circle({double size = 40}) => Container(
        width: size,
        height: size,
        decoration: const BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
        ),
      );

  /// Text line skeleton
  static Widget line({
    double? width,
    double height = 12,
  }) =>
      Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(height / 2),
        ),
      );

  /// Paragraph skeleton (multiple lines)
  static Widget paragraph({
    int lines = 3,
    double lineHeight = 12,
    double spacing = 8,
  }) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: List.generate(
          lines,
          (index) => Padding(
            padding: EdgeInsets.only(bottom: index < lines - 1 ? spacing : 0),
            child: line(
              height: lineHeight,
              width: index == lines - 1 ? double.infinity * 0.6 : null,
            ),
          ),
        ),
      );
}

/// Skeleton loader for a restaurant card.
class RestaurantCardSkeleton extends StatelessWidget {
  const RestaurantCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) => ShimmerLoading(
        child: Card(
          margin: const EdgeInsets.only(bottom: AppSpacing.sm),
          child: Padding(
            padding: AppSpacing.cardPadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: SkeletonShapes.line(height: 20)),
                    const SizedBox(width: 16),
                    SkeletonShapes.circle(size: 24),
                  ],
                ),
                const SizedBox(height: 8),
                SkeletonShapes.line(width: 120, height: 14),
                const SizedBox(height: 12),
                Row(
                  children: [
                    SkeletonShapes.line(width: 80, height: 14),
                    const SizedBox(width: 16),
                    SkeletonShapes.box(width: 60, height: 20),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
}

/// Skeleton loader for a list of restaurants.
class RestaurantListSkeleton extends StatelessWidget {
  const RestaurantListSkeleton({
    super.key,
    this.itemCount = 5,
  });

  final int itemCount;

  @override
  Widget build(BuildContext context) => ListView.builder(
        padding: AppSpacing.screenPaddingHorizontal,
        physics: const NeverScrollableScrollPhysics(),
        shrinkWrap: true,
        itemCount: itemCount,
        itemBuilder: (_, __) => const RestaurantCardSkeleton(),
      );
}

/// Skeleton loader for detail screen header.
class DetailHeaderSkeleton extends StatelessWidget {
  const DetailHeaderSkeleton({super.key});

  @override
  Widget build(BuildContext context) => ShimmerLoading(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SkeletonShapes.box(height: 200, borderRadius: 0),
            Padding(
              padding: AppSpacing.screenPadding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SkeletonShapes.line(height: 24),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      SkeletonShapes.line(width: 100, height: 16),
                      const SizedBox(width: 16),
                      SkeletonShapes.box(width: 70, height: 24),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SkeletonShapes.paragraph(),
                ],
              ),
            ),
          ],
        ),
      );
}

/// Skeleton loader for map screen while loading markers.
class MapLoadingSkeleton extends StatelessWidget {
  const MapLoadingSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ShimmerLoading(
      child: ColoredBox(
        color: isDark ? Colors.grey.shade800 : Colors.grey.shade300,
        child: Stack(
          children: [
            // Fake map grid lines
            ...List.generate(
              5,
              (i) => Positioned(
                top: i * 80.0,
                left: 0,
                right: 0,
                child: Container(
                  height: 1,
                  color: isDark ? Colors.grey.shade700 : Colors.grey.shade400,
                ),
              ),
            ),
            ...List.generate(
              4,
              (i) => Positioned(
                left: i * 100.0,
                top: 0,
                bottom: 0,
                child: Container(
                  width: 1,
                  color: isDark ? Colors.grey.shade700 : Colors.grey.shade400,
                ),
              ),
            ),
            // Fake marker placeholders
            Positioned(
              top: 120,
              left: 80,
              child: _buildMarkerPlaceholder(),
            ),
            Positioned(
              top: 200,
              right: 100,
              child: _buildMarkerPlaceholder(),
            ),
            Positioned(
              bottom: 150,
              left: 150,
              child: _buildMarkerPlaceholder(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMarkerPlaceholder() => Container(
        width: 24,
        height: 32,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.6),
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(12),
            topRight: Radius.circular(12),
            bottomLeft: Radius.circular(2),
            bottomRight: Radius.circular(12),
          ),
        ),
      );
}
