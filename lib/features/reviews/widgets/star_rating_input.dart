import 'package:flutter/material.dart';

import 'package:hungry_path/core/constants/app_spacing.dart';

class StarRatingInput extends StatelessWidget {
  const StarRatingInput({
    required this.rating,
    required this.onRatingChanged,
    super.key,
    this.size = 40,
    this.color,
  });

  final double rating;
  final ValueChanged<double> onRatingChanged;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final effectiveColor = color ?? Colors.amber;
    final currentRating = rating.toInt();

    return Semantics(
      label: 'Rating selector. Current rating: $currentRating out of 5 stars',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(5, (index) {
          final starValue = index + 1;
          final isFilled = rating >= starValue;
          final semanticLabel = 'Rate $starValue ${starValue == 1 ? 'star' : 'stars'}';

          return Semantics(
            label: semanticLabel,
            button: true,
            selected: isFilled,
            child: InkWell(
              onTap: () => onRatingChanged(starValue.toDouble()),
              customBorder: const CircleBorder(),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: SizedBox(
                  width: AppInteraction.minTouchTarget,
                  height: AppInteraction.minTouchTarget,
                  child: Center(
                    child: Icon(
                      isFilled ? Icons.star : Icons.star_border,
                      size: size,
                      color: effectiveColor,
                    ),
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}
