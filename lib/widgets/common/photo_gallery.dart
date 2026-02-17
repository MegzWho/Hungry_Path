import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import 'package:hungry_path/core/animations/app_animations.dart';
import 'package:hungry_path/core/constants/app_colors.dart';
import 'package:hungry_path/widgets/common/shimmer_loading.dart';

class PhotoGallery extends StatelessWidget {
  const PhotoGallery({
    required this.photoUrls,
    super.key,
    this.height = 200,
    this.onPhotoTap,
  });

  final List<String> photoUrls;
  final double height;
  final void Function(int index)? onPhotoTap;

  @override
  Widget build(BuildContext context) {
    if (photoUrls.isEmpty) {
      return SizedBox(
        height: height,
        child: _buildPlaceholder(),
      );
    }

    return SizedBox(
      height: height,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: photoUrls.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: _buildPhotoItem,
      ),
    );
  }

  Widget _buildPhotoItem(BuildContext context, int index) {
    final url = photoUrls[index];
    final imageWidth = (height * 1.5).toInt();
    final imageHeight = height.toInt();

    return GestureDetector(
      onTap: onPhotoTap != null ? () => onPhotoTap!(index) : null,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: CachedNetworkImage(
          imageUrl: url,
          height: height,
          width: height * 1.5,
          fit: BoxFit.cover,
          // Optimize memory by resizing cached images
          memCacheWidth: imageWidth * 2, // 2x for high-DPI screens
          memCacheHeight: imageHeight * 2,
          fadeInDuration: AppDurations.fast,
          fadeOutDuration: AppDurations.instant,
          placeholder: (context, url) => _buildImagePlaceholder(context),
          errorWidget: (context, url, error) => Container(
            width: height * 1.5,
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            child: const Icon(Icons.broken_image, size: 40),
          ),
        ),
      ),
    );
  }

  Widget _buildImagePlaceholder(BuildContext context) => ShimmerLoading(
      child: Container(
        width: height * 1.5,
        height: height,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Center(
          child: Icon(
            Icons.photo_outlined,
            size: 40,
            color: Theme.of(context).colorScheme.onSurfaceVariant.withValues(alpha: 0.3),
          ),
        ),
      ),
    );

  Widget _buildPlaceholder() => Builder(
        builder: (context) => DecoratedBox(
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.photo_camera_outlined,
                  size: 48,
                  color: context.appColors.textSecondary.withValues(alpha: 0.5),
                ),
                const SizedBox(height: 8),
                Text(
                  'No photos available',
                  style: TextStyle(
                    color:
                        context.appColors.textSecondary.withValues(alpha: 0.7),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}

class PhotoThumbnail extends StatelessWidget {
  const PhotoThumbnail({
    required this.imageUrl,
    super.key,
    this.size = 80,
    this.onTap,
  });

  final String imageUrl;
  final double size;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    if (imageUrl.isEmpty) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: Colors.grey.shade200,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(
          Icons.restaurant,
          size: size * 0.5,
          color: Colors.grey.shade400,
        ),
      );
    }

    final cacheSize = (size * 2).toInt(); // 2x for high-DPI

    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: CachedNetworkImage(
          imageUrl: imageUrl,
          width: size,
          height: size,
          fit: BoxFit.cover,
          memCacheWidth: cacheSize,
          memCacheHeight: cacheSize,
          fadeInDuration: AppDurations.fast,
          fadeOutDuration: AppDurations.instant,
          placeholder: (context, url) => ShimmerLoading(
            child: Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                color: Colors.grey.shade200,
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
          errorWidget: (context, url, error) => Container(
            width: size,
            height: size,
            color: Colors.grey.shade200,
            child: const Icon(Icons.broken_image),
          ),
        ),
      ),
    );
  }
}
