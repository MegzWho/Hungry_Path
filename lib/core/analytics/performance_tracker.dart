import 'package:flutter/foundation.dart';

import 'package:hungry_path/core/analytics/metrics_storage.dart';
import 'package:hungry_path/core/analytics/performance_event.dart';

/// Tracks performance metrics for ISO/IEC 25010 thesis evaluation.
///
/// This service provides easy-to-use methods for measuring operation durations
/// and logging them for later analysis. Use [track] for manual timing or
/// [measure] for automatic timing of async operations.
///
/// ## Usage
///
/// ```dart
/// // Option 1: Measure an async operation automatically
/// final restaurants = await PerformanceTracker.instance.measure(
///   PerformanceEventType.restaurantFetch,
///   () => repository.getRestaurants(),
///   metadata: {'filter': 'cuisine'},
/// );
///
/// // Option 2: Manual tracking with stopwatch
/// final tracker = PerformanceTracker.instance;
/// final stopwatch = tracker.startTimer();
/// // ... do work ...
/// tracker.track(
///   PerformanceEventType.mapLoad,
///   stopwatch.elapsedMilliseconds,
/// );
/// ```
class PerformanceTracker {
  PerformanceTracker._();

  /// Singleton instance for global access.
  static final PerformanceTracker instance = PerformanceTracker._();

  final MetricsStorage _storage = MetricsStorage();

  /// Whether tracking is enabled (disabled in release mode for production).
  bool _enabled = true;

  /// Enable or disable tracking.
  set enabled(bool value) => _enabled = value;

  /// Whether tracking is currently enabled.
  bool get isEnabled => _enabled;

  /// Starts a stopwatch for manual timing.
  Stopwatch startTimer() => Stopwatch()..start();

  /// Records a performance event with the given duration.
  Future<void> track(
    PerformanceEventType eventType,
    int durationMs, {
    Map<String, dynamic> metadata = const {},
    bool success = true,
    String? errorMessage,
  }) async {
    if (!_enabled) return;

    final event = PerformanceEvent(
      eventType: eventType,
      timestamp: DateTime.now(),
      durationMs: durationMs,
      metadata: metadata,
      success: success,
      errorMessage: errorMessage,
    );

    debugPrint(
      '[Performance] ${eventType.name}: ${durationMs}ms '
      '${success ? "✓" : "✗ $errorMessage"}',
    );

    await _storage.saveEvent(event);
  }

  /// Measures the duration of an async operation and logs it.
  ///
  /// Returns the result of the operation.
  Future<T> measure<T>(
    PerformanceEventType eventType,
    Future<T> Function() operation, {
    Map<String, dynamic> metadata = const {},
  }) async {
    if (!_enabled) return operation();

    final stopwatch = startTimer();
    try {
      final result = await operation();
      stopwatch.stop();
      await track(
        eventType,
        stopwatch.elapsedMilliseconds,
        metadata: metadata,
      );
      return result;
    } catch (e) {
      stopwatch.stop();
      await track(
        eventType,
        stopwatch.elapsedMilliseconds,
        metadata: metadata,
        success: false,
        errorMessage: e.toString(),
      );
      rethrow;
    }
  }

  /// Measures a synchronous operation.
  T measureSync<T>(
    PerformanceEventType eventType,
    T Function() operation, {
    Map<String, dynamic> metadata = const {},
  }) {
    if (!_enabled) return operation();

    final stopwatch = startTimer();
    try {
      final result = operation();
      stopwatch.stop();
      // Fire and forget - don't await for sync operations
      track(
        eventType,
        stopwatch.elapsedMilliseconds,
        metadata: metadata,
      );
      return result;
    } catch (e) {
      stopwatch.stop();
      track(
        eventType,
        stopwatch.elapsedMilliseconds,
        metadata: metadata,
        success: false,
        errorMessage: e.toString(),
      );
      rethrow;
    }
  }

  /// Records app startup time from main() to first frame.
  Future<void> trackAppStartup(int durationMs) => track(
        PerformanceEventType.appStartup,
        durationMs,
        metadata: {'cold_start': true},
      );

  /// Records a cache hit event.
  Future<void> trackCacheHit(String cacheKey) => track(
        PerformanceEventType.cacheHit,
        0,
        metadata: {'cache_key': cacheKey},
      );

  /// Records a cache miss event.
  Future<void> trackCacheMiss(String cacheKey) => track(
        PerformanceEventType.cacheMiss,
        0,
        metadata: {'cache_key': cacheKey},
      );

  /// Records screen navigation for user flow analysis.
  Future<void> trackNavigation(String fromScreen, String toScreen) => track(
        PerformanceEventType.navigation,
        0,
        metadata: {'from': fromScreen, 'to': toScreen},
      );

  /// Gets the metrics storage for data export.
  MetricsStorage get storage => _storage;

  /// Gets a summary of all tracked metrics.
  Future<MetricsSummary> getSummary() => _storage.getSummary();

  /// Exports all metrics to CSV format.
  Future<String> exportToCsv() => _storage.exportToCsv();

  /// Clears all stored metrics.
  Future<void> clearMetrics() => _storage.clear();
}
