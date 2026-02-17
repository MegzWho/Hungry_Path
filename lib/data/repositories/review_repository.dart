import 'package:flutter/foundation.dart';
import 'package:hungry_path/core/error/app_errors.dart';
import 'package:hungry_path/core/error/result.dart';
import 'package:hungry_path/data/models/review.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Repository for review data access and management.
///
/// Provides both Result-based API (preferred) and legacy API (backward compatible).
class ReviewRepository {
  ReviewRepository({required this.client});

  final SupabaseClient? client;
  static const String _tableName = 'reviews';

  // ---------------------------------------------------------------------------
  // Result-based API (preferred)
  // ---------------------------------------------------------------------------

  /// Fetches all reviews for a restaurant with Result pattern.
  Future<Result<List<Review>>> getReviewsForRestaurantResult(
    int restaurantId,
  ) async {
    if (client == null) {
      return const Failure(NetworkError(
        message: 'No network connection available',
      ),);
    }

    try {
      final response = await client!
          .from(_tableName)
          .select()
          .eq('restaurant_id', restaurantId)
          .order('created_at', ascending: false);

      final reviews = (response as List)
          .map((item) => Review.fromMap(item as Map<String, dynamic>))
          .toList();
      return Success(reviews);
    } on PostgrestException catch (e, st) {
      return Failure(ServerError(
        message: e.message,
        statusCode: int.tryParse(e.code ?? ''),
        originalError: e,
        stackTrace: st,
      ),);
    } on Exception catch (e, st) {
      return Failure(UnknownError(
        message: 'Failed to fetch reviews',
        originalError: e,
        stackTrace: st,
      ),);
    }
  }

  /// Adds a new review with Result pattern.
  Future<Result<Review>> addReviewResult({
    required int restaurantId,
    required String userId,
    required double rating,
    String? comment,
    String? userName,
  }) async {
    if (client == null) {
      return const Failure(NetworkError(
        message: 'No network connection available',
      ),);
    }

    // Validate rating
    if (rating < 1 || rating > 5) {
      return const Failure(ValidationError(
        message: 'Rating must be between 1 and 5',
        field: 'rating',
      ),);
    }

    try {
      final review = Review(
        id: 0,
        restaurantId: restaurantId,
        userId: userId,
        rating: rating,
        comment: comment,
        userName: userName,
        createdAt: DateTime.now(),
      );

      final response = await client!
          .from(_tableName)
          .insert(review.toMapForInsert())
          .select()
          .single();

      return Success(Review.fromMap(response));
    } on PostgrestException catch (e, st) {
      // Check for duplicate review
      if (e.code == '23505') {
        return const Failure(ValidationError(
          message: 'You have already reviewed this restaurant',
          field: 'review',
        ),);
      }
      return Failure(ServerError(
        message: e.message,
        statusCode: int.tryParse(e.code ?? ''),
        originalError: e,
        stackTrace: st,
      ),);
    } on Exception catch (e, st) {
      return Failure(UnknownError(
        message: 'Failed to add review',
        originalError: e,
        stackTrace: st,
      ),);
    }
  }

  /// Updates an existing review with Result pattern.
  Future<Result<Review>> updateReviewResult({
    required int reviewId,
    required double rating,
    String? comment,
  }) async {
    if (client == null) {
      return const Failure(NetworkError(
        message: 'No network connection available',
      ),);
    }

    try {
      final response = await client!
          .from(_tableName)
          .update({
            'rating': rating,
            'comment': comment,
            'created_at': DateTime.now().toIso8601String(),
          })
          .eq('id', reviewId)
          .select()
          .single();

      return Success(Review.fromMap(response));
    } on Exception catch (e, st) {
      return Failure(UnknownError(
        message: 'Failed to update review',
        originalError: e,
        stackTrace: st,
      ),);
    }
  }

  /// Deletes a review with Result pattern.
  Future<Result<void>> deleteReviewResult(int reviewId) async {
    if (client == null) {
      return const Failure(NetworkError(
        message: 'No network connection available',
      ),);
    }

    try {
      await client!.from(_tableName).delete().eq('id', reviewId);
      return const Success(null);
    } on PostgrestException catch (e, st) {
      return Failure(ServerError(
        message: e.message,
        statusCode: int.tryParse(e.code ?? ''),
        originalError: e,
        stackTrace: st,
      ),);
    } on Exception catch (e, st) {
      return Failure(UnknownError(
        message: 'Failed to delete review',
        originalError: e,
        stackTrace: st,
      ),);
    }
  }

  /// Gets the user's review for a restaurant with Result pattern.
  Future<Result<Review?>> getUserReviewForRestaurantResult(
    int restaurantId,
    String userId,
  ) async {
    if (client == null) {
      return const Failure(NetworkError(
        message: 'No network connection available',
      ),);
    }

    try {
      final response = await client!
          .from(_tableName)
          .select()
          .eq('restaurant_id', restaurantId)
          .eq('user_id', userId)
          .maybeSingle();

      if (response == null) {
        return const Success(null);
      }
      return Success(Review.fromMap(response));
    } on PostgrestException catch (e, st) {
      return Failure(ServerError(
        message: e.message,
        statusCode: int.tryParse(e.code ?? ''),
        originalError: e,
        stackTrace: st,
      ),);
    } on Exception catch (e, st) {
      return Failure(UnknownError(
        message: 'Failed to fetch user review',
        originalError: e,
        stackTrace: st,
      ),);
    }
  }

  /// Gets average rating with Result pattern.
  Future<Result<double?>> getAverageRatingResult(int restaurantId) async {
    final result = await getReviewsForRestaurantResult(restaurantId);
    return result.map((reviews) {
      if (reviews.isEmpty) return null;
      final sum = reviews.fold<double>(0, (prev, r) => prev + r.rating);
      return sum / reviews.length;
    });
  }

  /// Gets review count with Result pattern.
  Future<Result<int>> getReviewCountResult(int restaurantId) async {
    final result = await getReviewsForRestaurantResult(restaurantId);
    return result.map((reviews) => reviews.length);
  }

  // ---------------------------------------------------------------------------
  // Legacy API (backward compatible)
  // ---------------------------------------------------------------------------

  /// Fetches all reviews for a restaurant.
  /// Returns empty list on error.
  Future<List<Review>> getReviewsForRestaurant(int restaurantId) async {
    final result = await getReviewsForRestaurantResult(restaurantId);
    return result.getOrElse(() => []);
  }

  /// Adds a new review.
  /// Returns null on error.
  Future<Review?> addReview({
    required int restaurantId,
    required String userId,
    required double rating,
    String? comment,
    String? userName,
  }) async {
    final result = await addReviewResult(
      restaurantId: restaurantId,
      userId: userId,
      rating: rating,
      comment: comment,
      userName: userName,
    );
    return result.valueOrNull;
  }

  /// Deletes a review.
  /// Returns false on error.
  Future<bool> deleteReview(int reviewId) async {
    final result = await deleteReviewResult(reviewId);
    return result.isSuccess;
  }

  /// Gets average rating for a restaurant.
  /// Returns null on error.
  Future<double?> getAverageRating(int restaurantId) async {
    if (client == null) return null;

    try {
      final reviews = await getReviewsForRestaurant(restaurantId);
      if (reviews.isEmpty) return null;

      final sum = reviews.fold<double>(0, (prev, r) => prev + r.rating);
      return sum / reviews.length;
    } on Exception catch (e) {
      debugPrint('[ReviewRepository] getAverageRating failed: $e');
      return null;
    }
  }

  /// Gets review count for a restaurant.
  /// Returns 0 on error.
  Future<int> getReviewCount(int restaurantId) async {
    if (client == null) return 0;

    try {
      final reviews = await getReviewsForRestaurant(restaurantId);
      return reviews.length;
    } on Exception catch (e) {
      debugPrint('[ReviewRepository] getReviewCount failed: $e');
      return 0;
    }
  }

  /// Gets the user's review for a restaurant.
  /// Returns null on error or if no review exists.
  Future<Review?> getUserReviewForRestaurant(
    int restaurantId,
    String userId,
  ) async {
    final result = await getUserReviewForRestaurantResult(restaurantId, userId);
    return result.valueOrNull;
  }
}
