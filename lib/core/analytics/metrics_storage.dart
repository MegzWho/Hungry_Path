import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:hungry_path/core/analytics/performance_event.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Stores and retrieves performance metrics for thesis data analysis.
///
/// This service persists performance events to local storage, enabling
/// data export for ISO/IEC 25010 performance evaluation in the thesis.
class MetricsStorage {
  static const _storageKey = 'performance_metrics';
  static const _maxEventsStored = 1000;

  /// Saves a performance event to local storage.
  Future<void> saveEvent(PerformanceEvent event) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final existingJson = prefs.getStringList(_storageKey) ?? [];

      // Add new event
      existingJson.add(jsonEncode(event.toJson()));

      // Trim to max size (FIFO)
      final trimmed = existingJson.length > _maxEventsStored
          ? existingJson.sublist(existingJson.length - _maxEventsStored)
          : existingJson;

      await prefs.setStringList(_storageKey, trimmed);
    } on Exception catch (e) {
      debugPrint('MetricsStorage.saveEvent failed: $e');
    }
  }

  /// Retrieves all stored performance events.
  Future<List<PerformanceEvent>> getAllEvents() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonList = prefs.getStringList(_storageKey) ?? [];

      return jsonList
          .map((json) {
            try {
              return PerformanceEvent.fromJson(
                jsonDecode(json) as Map<String, dynamic>,
              );
            } on Exception catch (e) {
              debugPrint('MetricsStorage.getAllEvents parse error: $e');
              return null;
            }
          })
          .whereType<PerformanceEvent>()
          .toList();
    } on Exception catch (e) {
      debugPrint('MetricsStorage.getAllEvents failed: $e');
      return [];
    }
  }

  /// Gets events of a specific type.
  Future<List<PerformanceEvent>> getEventsByType(
    PerformanceEventType type,
  ) async {
    final all = await getAllEvents();
    return all.where((e) => e.eventType == type).toList();
  }

  /// Gets events within a date range.
  Future<List<PerformanceEvent>> getEventsInRange({
    required DateTime start,
    required DateTime end,
  }) async {
    final all = await getAllEvents();
    return all
        .where(
          (e) =>
              e.timestamp.isAfter(start) &&
              e.timestamp.isBefore(end.add(const Duration(days: 1))),
        )
        .toList();
  }

  /// Exports all events to CSV format for thesis analysis.
  Future<String> exportToCsv() async {
    final events = await getAllEvents();
    final buffer = StringBuffer()..writeln(PerformanceEvent.csvHeader);
    for (final event in events) {
      buffer.writeln(event.toCsvRow());
    }
    return buffer.toString();
  }

  /// Gets summary statistics for thesis reporting.
  Future<MetricsSummary> getSummary() async {
    final events = await getAllEvents();

    final byType = <PerformanceEventType, List<int>>{};
    for (final event in events) {
      byType.putIfAbsent(event.eventType, () => []).add(event.durationMs);
    }

    final averages = byType.map(
      (type, durations) => MapEntry(
        type,
        durations.isEmpty
            ? 0.0
            : durations.reduce((a, b) => a + b) / durations.length,
      ),
    );

    final successRate = events.isEmpty
        ? 100.0
        : (events.where((e) => e.success).length / events.length) * 100;

    return MetricsSummary(
      totalEvents: events.length,
      averageDurationsByType: averages,
      successRate: successRate,
      oldestEvent: events.isEmpty ? null : events.first.timestamp,
      newestEvent: events.isEmpty ? null : events.last.timestamp,
    );
  }

  /// Clears all stored metrics.
  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_storageKey);
  }

  /// Gets the current storage size (number of events).
  Future<int> getEventCount() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_storageKey)?.length ?? 0;
  }
}

/// Summary statistics for performance metrics.
class MetricsSummary {
  const MetricsSummary({
    required this.totalEvents,
    required this.averageDurationsByType,
    required this.successRate,
    this.oldestEvent,
    this.newestEvent,
  });

  /// Total number of events recorded.
  final int totalEvents;

  /// Average duration in milliseconds by event type.
  final Map<PerformanceEventType, double> averageDurationsByType;

  /// Percentage of successful operations (0-100).
  final double successRate;

  /// Timestamp of the oldest recorded event.
  final DateTime? oldestEvent;

  /// Timestamp of the newest recorded event.
  final DateTime? newestEvent;

  /// Gets average duration for a specific event type.
  double averageFor(PerformanceEventType type) =>
      averageDurationsByType[type] ?? 0.0;
}
