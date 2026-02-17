import 'package:flutter/material.dart';

class StarRating extends StatelessWidget {
  const StarRating({
    required this.rating,
    super.key,
    this.size = 20,
    this.color,
    this.showValue = false,
    this.reviewCount,
    this.isEditable = false,
    this.onRatingChanged,
  });

  final double rating;
  final double size;
  final Color? color;
  final bool showValue;
  final int? reviewCount;
  final bool isEditable;
  final ValueChanged<double>? onRatingChanged;

  @override
  Widget build(BuildContext context) {
    final effectiveColor = color ?? Colors.amber;
    
    // Build semantic label for screen readers
    final ratingText = rating.toStringAsFixed(1);
    final reviewText = reviewCount != null 
        ? ', $reviewCount ${reviewCount == 1 ? 'review' : 'reviews'}'
        : '';
    final semanticLabel = 'Rated $ratingText out of 5 stars$reviewText';

    return Semantics(
      label: semanticLabel,
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ...List.generate(5, (index) {
              final starValue = index + 1;
              IconData icon;

              if (rating >= starValue) {
                icon = Icons.star;
              } else if (rating >= starValue - 0.5) {
                icon = Icons.star_half;
              } else {
                icon = Icons.star_border;
              }

              final starIcon = Icon(icon, size: size, color: effectiveColor);

              if (isEditable) {
                return GestureDetector(
                  onTap: () => onRatingChanged?.call(starValue.toDouble()),
                  child: starIcon,
                );
              }

              return starIcon;
            }),
            if (showValue) ...[
              const SizedBox(width: 8),
              Text(
                rating.toStringAsFixed(1),
                style: TextStyle(
                  fontSize: size * 0.8,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
