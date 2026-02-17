import 'package:flutter/material.dart';
import 'package:hungry_path/core/constants/app_spacing.dart';
import 'package:hungry_path/data/models/review.dart';
import 'package:hungry_path/features/reviews/widgets/star_rating.dart';
import 'package:hungry_path/widgets/common/app_card.dart';
import 'package:intl/intl.dart';

class ReviewCard extends StatelessWidget {
  const ReviewCard({
    required this.review,
    super.key,
    this.onDelete,
    this.isOwner = false,
  });

  final Review review;
  final VoidCallback? onDelete;
  final bool isOwner;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dateFormat = DateFormat.yMMMd();

    return AppCardListItem(
      bottomSpacing: AppSpacing.sm + AppSpacing.xs,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: theme.colorScheme.primaryContainer,
                child: Text(
                  (review.userName ?? 'U')[0].toUpperCase(),
                  style: TextStyle(
                    color: theme.colorScheme.onPrimaryContainer,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      review.userName ?? 'Anonymous',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      dateFormat.format(review.createdAt),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                      ),
                    ),
                  ],
                ),
              ),
              StarRating(rating: review.rating, size: 16),
              if (isOwner && onDelete != null) ...[
                AppSpacing.horizontalSm,
                IconButton(
                  icon: const Icon(Icons.delete_outline),
                  iconSize: AppSpacing.iconSizeSmall,
                  onPressed: onDelete,
                  color: Colors.red,
                ),
              ],
            ],
          ),
          if (review.comment != null && review.comment!.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              review.comment!,
              style: theme.textTheme.bodyMedium,
            ),
          ],
        ],
      ),
    );
  }
}
