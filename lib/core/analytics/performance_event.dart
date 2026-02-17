/// Represents a single performance metric event for thesis data collection.
///
/// This model is designed to capture ISO/IEC 25010 performance efficiency
/// metrics including time behavior, resource utilization, and capacity.
class PerformanceEvent {
  /// Creates a performance event with the given parameters.
  PerformanceEvent({
    required this.eventType,
    required this.timestamp,
    required this.durationMs,
    this.metadata = const {},
    this.success = true,
    this.errorMessage,
  });

  /// Creates a performance event from a JSON map (for deserialization).
  factory PerformanceEvent.fromJson(Map<String, dynamic> json) =>
      PerformanceEvent(
        eventType: PerformanceEventType.values.firstWhere(
          (e) => e.name == json['eventType'],
          orElse: () => PerformanceEventType.other,
        ),
        timestamp: DateTime.parse(json['timestamp'] as String),
        durationMs: json['durationMs'] as int,
        metadata: Map<String, dynamic>.from(json['metadata'] as Map? ?? {}),
        success: json['success'] as bool? ?? true,
        errorMessage: json['errorMessage'] as String?,
      );

  /// The type of performance event being tracked.
  final PerformanceEventType eventType;

  /// When the event occurred.
  final DateTime timestamp;

  /// Duration of the operation in milliseconds.
  final int durationMs;

  /// Additional metadata about the event (e.g., restaurant count, filter type).
  final Map<String, dynamic> metadata;

  /// Whether the operation completed successfully.
  final bool success;

  /// Error message if the operation failed.
  final String? errorMessage;

  /// Converts this event to a JSON map for serialization.
  Map<String, dynamic> toJson() => {
        'eventType': eventType.name,
        'timestamp': timestamp.toIso8601String(),
        'durationMs': durationMs,
        'metadata': metadata,
        'success': success,
        if (errorMessage != null) 'errorMessage': errorMessage,
      };

  /// Creates a CSV row for thesis data export.
  String toCsvRow() {
    final metaStr = metadata.entries.map((e) => '${e.key}=${e.value}').join(';');
    return '${timestamp.toIso8601String()},'
        '${eventType.name},'
        '$durationMs,'
        '$success,'
        '${errorMessage ?? ""},'
        '"$metaStr"';
  }

  /// CSV header for thesis data export.
  static const String csvHeader =
      'timestamp,event_type,duration_ms,success,error_message,metadata';
}

/// Types of performance events tracked for thesis metrics.
///
/// These align with ISO/IEC 25010 performance efficiency characteristics:
/// - Time behavior: response times, processing times
/// - Resource utilization: API calls, cache hits
/// - Capacity: data volumes, concurrent operations
enum PerformanceEventType {
  /// App cold start time (from main() to first frame).
  appStartup,

  /// Time to load and render the map.
  mapLoad,

  /// Time for Supabase restaurant list fetch.
  restaurantFetch,

  /// Time to apply filters and re-render list.
  filterApply,

  /// Time to load restaurant detail screen.
  restaurantDetailLoad,

  /// Time for nearby places API call.
  nearbyPlacesSearch,

  /// Time to calculate distance for all restaurants.
  distanceCalculation,

  /// Time to get user's GPS position.
  locationFetch,

  /// Cache hit (data served from local storage).
  cacheHit,

  /// Cache miss (data fetched from network).
  cacheMiss,

  /// User navigation between screens.
  navigation,

  /// Search query execution time.
  searchQuery,

  /// Recommendation algorithm execution time.
  recommendationBuild,

  /// Other uncategorized events.
  other,
}
