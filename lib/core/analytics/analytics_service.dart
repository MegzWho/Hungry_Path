import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:hungry_path/core/analytics/metrics_storage.dart';
import 'package:hungry_path/core/analytics/performance_event.dart';
import 'package:hungry_path/core/analytics/performance_tracker.dart';

/// Provides analytics and performance tracking for the HungryPath app.
///
/// This service wraps [PerformanceTracker] with additional thesis-specific
/// functionality and exposes Riverpod providers for easy integration.
class AnalyticsService {
  AnalyticsService._();

  static final AnalyticsService instance = AnalyticsService._();

  final PerformanceTracker _tracker = PerformanceTracker.instance;

  // App session tracking
  DateTime? _sessionStart;
  int _screenViewCount = 0;
  int _restaurantViewCount = 0;
  int _filterApplyCount = 0;
  int _searchCount = 0;

  /// Initializes analytics tracking for the current session.
  void startSession() {
    _sessionStart = DateTime.now();
    _screenViewCount = 0;
    _restaurantViewCount = 0;
    _filterApplyCount = 0;
    _searchCount = 0;
    debugPrint('[Analytics] Session started at $_sessionStart');
  }

  /// Gets the current session duration.
  Duration get sessionDuration {
    if (_sessionStart == null) return Duration.zero;
    return DateTime.now().difference(_sessionStart!);
  }

  /// Tracks a screen view for user engagement metrics.
  Future<void> trackScreenView(String screenName) async {
    _screenViewCount++;
    await _tracker.track(
      PerformanceEventType.navigation,
      0,
      metadata: {
        'screen': screenName,
        'view_number': _screenViewCount,
      },
    );
  }

  /// Tracks restaurant detail view for popularity metrics.
  Future<void> trackRestaurantView(String restaurantId, String restaurantName) async {
    _restaurantViewCount++;
    await _tracker.track(
      PerformanceEventType.restaurantDetailLoad,
      0,
      metadata: {
        'restaurant_id': restaurantId,
        'restaurant_name': restaurantName,
        'view_number': _restaurantViewCount,
      },
    );
  }

  /// Tracks filter application for usage pattern analysis.
  Future<void> trackFilterApply({
    String? cuisine,
    int? maxDistance,
    bool? openNow,
    bool? hiddenOnly,
    int resultCount = 0,
  }) async {
    _filterApplyCount++;
    await _tracker.track(
      PerformanceEventType.filterApply,
      0,
      metadata: {
        if (cuisine != null) 'cuisine': cuisine,
        if (maxDistance != null) 'max_distance': maxDistance,
        if (openNow != null) 'open_now': openNow,
        if (hiddenOnly != null) 'hidden_only': hiddenOnly,
        'result_count': resultCount,
        'apply_number': _filterApplyCount,
      },
    );
  }

  /// Tracks search query for search pattern analysis.
  Future<void> trackSearch(String query, int resultCount) async {
    _searchCount++;
    await _tracker.track(
      PerformanceEventType.searchQuery,
      0,
      metadata: {
        'query_length': query.length,
        'result_count': resultCount,
        'search_number': _searchCount,
      },
    );
  }

  /// Gets session statistics for the thesis dashboard.
  SessionStats getSessionStats() => SessionStats(
        sessionDuration: sessionDuration,
        screenViewCount: _screenViewCount,
        restaurantViewCount: _restaurantViewCount,
        filterApplyCount: _filterApplyCount,
        searchCount: _searchCount,
      );

  /// Access to the underlying performance tracker.
  PerformanceTracker get tracker => _tracker;

  /// Access to metrics storage for data export.
  MetricsStorage get storage => _tracker.storage;
}

/// Statistics for the current user session.
class SessionStats {
  const SessionStats({
    required this.sessionDuration,
    required this.screenViewCount,
    required this.restaurantViewCount,
    required this.filterApplyCount,
    required this.searchCount,
  });

  final Duration sessionDuration;
  final int screenViewCount;
  final int restaurantViewCount;
  final int filterApplyCount;
  final int searchCount;
}

// Riverpod providers for analytics

/// Provider for the analytics service singleton.
final analyticsServiceProvider = Provider<AnalyticsService>((ref) => AnalyticsService.instance);

/// Provider for the performance tracker singleton.
final performanceTrackerProvider = Provider<PerformanceTracker>((ref) => PerformanceTracker.instance);

/// Provider for metrics summary (async).
final metricsSummaryProvider = FutureProvider<MetricsSummary>((ref) async {
  final analytics = ref.watch(analyticsServiceProvider);
  return analytics.storage.getSummary();
});

/// Provider for session stats.
final sessionStatsProvider = Provider<SessionStats>((ref) {
  final analytics = ref.watch(analyticsServiceProvider);
  return analytics.getSessionStats();
});

/// Provider for all stored events (async).
final allPerformanceEventsProvider =
    FutureProvider<List<PerformanceEvent>>((ref) async {
  final analytics = ref.watch(analyticsServiceProvider);
  return analytics.storage.getAllEvents();
});
