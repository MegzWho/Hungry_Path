import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:hungry_path/data/models/review.dart';
import 'package:hungry_path/data/repositories/review_repository.dart';
import 'package:hungry_path/providers/service_providers.dart';

final reviewRepositoryProvider = Provider<ReviewRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  return ReviewRepository(client: client);
});

final restaurantReviewsProvider =
    FutureProvider.family<List<Review>, int>((ref, restaurantId) async {
  final repository = ref.watch(reviewRepositoryProvider);
  return repository.getReviewsForRestaurant(restaurantId);
});

final averageRatingProvider =
    FutureProvider.family<double?, int>((ref, restaurantId) async {
  final repository = ref.watch(reviewRepositoryProvider);
  return repository.getAverageRating(restaurantId);
});

final reviewCountProvider =
    FutureProvider.family<int, int>((ref, restaurantId) async {
  final repository = ref.watch(reviewRepositoryProvider);
  return repository.getReviewCount(restaurantId);
});
