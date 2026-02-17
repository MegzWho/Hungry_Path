import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:hungry_path/core/constants/app_spacing.dart';
import 'package:hungry_path/data/models/review.dart';
import 'package:hungry_path/features/reviews/widgets/review_card.dart';
import 'package:hungry_path/features/reviews/widgets/review_form.dart';
import 'package:hungry_path/features/reviews/widgets/star_rating.dart';
import 'package:hungry_path/providers/providers.dart';
import 'package:hungry_path/providers/review_providers.dart';
import 'package:hungry_path/widgets/common/app_card.dart';
import 'package:hungry_path/widgets/common/error_widgets.dart';

class ReviewsScreen extends ConsumerWidget {
  const ReviewsScreen({
    required this.restaurantId,
    required this.restaurantName,
    super.key,
  });

  final int restaurantId;
  final String restaurantName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reviewsAsync = ref.watch(restaurantReviewsProvider(restaurantId));
    final averageAsync = ref.watch(averageRatingProvider(restaurantId));
    final session = ref.watch(sessionProvider);

    return Scaffold(
      appBar: AppBar(title: Text('Reviews for $restaurantName')),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(restaurantReviewsProvider(restaurantId));
          ref.invalidate(averageRatingProvider(restaurantId));
        },
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: AppSpacing.screenPadding,
                child: _buildHeader(context, ref, averageAsync),
              ),
            ),
            if (session.isLoggedIn)
              SliverToBoxAdapter(
                child: Padding(
                  padding: AppSpacing.screenPaddingHorizontal,
                  child: ReviewForm(
                    onSubmit: (rating, comment) => _submitReview(
                      ref,
                      context,
                      rating,
                      comment,
                    ),
                  ),
                ),
              ),
            const SliverToBoxAdapter(child: AppSpacing.verticalMd),
            reviewsAsync.when(
              loading: () => const SliverFillRemaining(
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (e, _) => SliverFillRemaining(
                child: Center(child: Text('Error: $e')),
              ),
              data: (reviews) {
                if (reviews.isEmpty) {
                  return const SliverFillRemaining(
                    child: EmptyState(
                      icon: Icons.rate_review_outlined,
                      title: 'No Reviews Yet',
                      subtitle: 'Be the first to share your experience!',
                    ),
                  );
                }

                return SliverPadding(
                  padding: AppSpacing.screenPaddingHorizontal,
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final review = reviews[index];
                        final isOwner =
                            session.userId == review.userId;

                        return ReviewCard(
                          review: review,
                          isOwner: isOwner,
                          onDelete: isOwner
                              ? () => _deleteReview(ref, context, review)
                              : null,
                        );
                      },
                      childCount: reviews.length,
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(
    BuildContext context,
    WidgetRef ref,
    AsyncValue<double?> averageAsync,
  ) {
    final theme = Theme.of(context);
    final countAsync = ref.watch(reviewCountProvider(restaurantId));

    return AppCard(
      child: Row(
        children: [
          averageAsync.when(
            loading: () => const CircularProgressIndicator(),
            error: (_, __) => const Text('--'),
            data: (average) {
              if (average == null) return const Text('No ratings');
              return Column(
                children: [
                  Text(
                    average.toStringAsFixed(1),
                    style: theme.textTheme.headlineLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  StarRating(rating: average, size: 16),
                ],
              );
            },
          ),
          AppSpacing.horizontalMd,
          Expanded(
            child: countAsync.when(
              loading: () => const Text('Loading...'),
              error: (_, __) => const Text(''),
              data: (count) => Text(
                '$count ${count == 1 ? 'review' : 'reviews'}',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _submitReview(
    WidgetRef ref,
    BuildContext context,
    double rating,
    String? comment,
  ) async {
    final session = ref.read(sessionProvider);
    if (!session.isLoggedIn) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please log in to submit a review')),
      );
      return;
    }

    final repository = ref.read(reviewRepositoryProvider);
    final result = await repository.addReview(
      restaurantId: restaurantId,
      userId: session.userId,
      rating: rating,
      comment: comment,
      userName: session.userEmail.split('@').first,
    );

    if (result != null) {
      ref.invalidate(restaurantReviewsProvider(restaurantId));
      ref.invalidate(averageRatingProvider(restaurantId));
      ref.invalidate(reviewCountProvider(restaurantId));

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Review submitted!')),
        );
      }
    } else {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to submit review')),
        );
      }
    }
  }

  Future<void> _deleteReview(
    WidgetRef ref,
    BuildContext context,
    Review review,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Review?'),
        content: const Text('This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    final repository = ref.read(reviewRepositoryProvider);
    final success = await repository.deleteReview(review.id);

    if (success) {
      ref.invalidate(restaurantReviewsProvider(restaurantId));
      ref.invalidate(averageRatingProvider(restaurantId));
      ref.invalidate(reviewCountProvider(restaurantId));

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Review deleted')),
        );
      }
    }
  }
}
