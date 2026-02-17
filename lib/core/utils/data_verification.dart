import 'package:hungry_path/data/models/restaurant.dart';

/// Data verification utilities for restaurant data integrity.
///
/// This utility class validates restaurant data against thesis requirements,
/// ensuring all entries meet quality standards for the HungryPath GPS
/// Restaurant Locator application.
///
/// ## Santa Maria, Bulacan Geographic Bounds
///
/// The municipality of Santa Maria, Bulacan has the following approximate bounds:
/// - Latitude: 14.80° to 14.92° N
/// - Longitude: 120.93° to 121.02° E
///
/// ## Usage
///
/// ```dart
/// final report = DataVerification.verifyRestaurants(restaurants);
/// if (report.hasIssues) {
///   print(report.summary);
/// }
/// ```
class DataVerification {
  DataVerification._();

  // Santa Maria, Bulacan geographic bounds
  static const double _minLatitude = 14.80;
  static const double _maxLatitude = 14.92;
  static const double _minLongitude = 120.93;
  static const double _maxLongitude = 121.02;

  /// Verifies a list of restaurants for data integrity issues.
  ///
  /// Returns a [VerificationReport] containing all identified issues
  /// and summary statistics.
  static VerificationReport verifyRestaurants(List<Restaurant> restaurants) {
    final issues = <VerificationIssue>[];

    // Track for duplicate detection
    final nameCoordPairs = <String, int>{};

    for (final restaurant in restaurants) {
      // Check required fields
      if (restaurant.name.trim().isEmpty) {
        issues.add(VerificationIssue(
          restaurantId: restaurant.id,
          restaurantName: restaurant.name,
          type: IssueType.missingField,
          field: 'name',
          message: 'Restaurant name is empty',
        ),);
      }

      if (restaurant.address.trim().isEmpty) {
        issues.add(VerificationIssue(
          restaurantId: restaurant.id,
          restaurantName: restaurant.name,
          type: IssueType.missingField,
          field: 'address',
          message: 'Address is empty',
        ),);
      }

      // Check coordinate validity
      if (!_isValidLatitude(restaurant.latitude)) {
        issues.add(VerificationIssue(
          restaurantId: restaurant.id,
          restaurantName: restaurant.name,
          type: IssueType.invalidCoordinates,
          field: 'latitude',
          message:
              'Latitude ${restaurant.latitude} is outside Santa Maria bounds ($_minLatitude - $_maxLatitude)',
        ),);
      }

      if (!_isValidLongitude(restaurant.longitude)) {
        issues.add(VerificationIssue(
          restaurantId: restaurant.id,
          restaurantName: restaurant.name,
          type: IssueType.invalidCoordinates,
          field: 'longitude',
          message:
              'Longitude ${restaurant.longitude} is outside Santa Maria bounds ($_minLongitude - $_maxLongitude)',
        ),);
      }

      // Check opening hours
      if (_isOpeningHoursEmpty(restaurant)) {
        issues.add(VerificationIssue(
          restaurantId: restaurant.id,
          restaurantName: restaurant.name,
          type: IssueType.missingField,
          field: 'opening_hours',
          message: 'Opening hours not specified (both openTime/closeTime and openingHours are empty)',
        ),);
      }

      // Check for duplicates (same name + similar coordinates)
      final coordKey = _generateCoordKey(restaurant);
      if (nameCoordPairs.containsKey(coordKey)) {
        issues.add(VerificationIssue(
          restaurantId: restaurant.id,
          restaurantName: restaurant.name,
          type: IssueType.duplicate,
          field: 'name+coordinates',
          message:
              'Possible duplicate of restaurant ID ${nameCoordPairs[coordKey]} (same name and similar location)',
        ),);
      } else {
        nameCoordPairs[coordKey] = restaurant.id;
      }

      // Check cuisine field
      if (restaurant.cuisine.trim().isEmpty) {
        issues.add(VerificationIssue(
          restaurantId: restaurant.id,
          restaurantName: restaurant.name,
          type: IssueType.missingField,
          field: 'cuisine',
          message: 'Cuisine type is empty',
        ),);
      }
    }

    return VerificationReport(
      totalRestaurants: restaurants.length,
      issues: issues,
      timestamp: DateTime.now(),
    );
  }

  /// Checks if latitude is within Santa Maria bounds.
  static bool _isValidLatitude(double lat) => lat >= _minLatitude && lat <= _maxLatitude;

  /// Checks if longitude is within Santa Maria bounds.
  static bool _isValidLongitude(double lng) => lng >= _minLongitude && lng <= _maxLongitude;

  /// Checks if opening hours are empty.
  static bool _isOpeningHoursEmpty(Restaurant r) {
    final hasOpenClose = r.openTime.isNotEmpty && r.closeTime.isNotEmpty;
    final hasOpeningHours = r.openingHours != null && r.openingHours!.isNotEmpty;
    return !hasOpenClose && !hasOpeningHours;
  }

  /// Generates a key for duplicate detection.
  ///
  /// Uses name (normalized) + rounded coordinates to detect similar entries.
  static String _generateCoordKey(Restaurant r) {
    final normalizedName = r.name.toLowerCase().replaceAll(RegExp(r'\s+'), '');
    // Round coordinates to 3 decimal places (~100m precision)
    final roundedLat = (r.latitude * 1000).round();
    final roundedLng = (r.longitude * 1000).round();
    return '$normalizedName|$roundedLat|$roundedLng';
  }

  /// Validates a single restaurant and returns issues found.
  static List<VerificationIssue> validateSingle(Restaurant restaurant) {
    final report = verifyRestaurants([restaurant]);
    return report.issues;
  }

  /// Quick check if a restaurant has valid coordinates.
  static bool hasValidCoordinates(Restaurant restaurant) => _isValidLatitude(restaurant.latitude) &&
        _isValidLongitude(restaurant.longitude);

  /// Returns the Santa Maria geographic bounds.
  static GeoBounds get santaMariaBounds => const GeoBounds(
        minLatitude: _minLatitude,
        maxLatitude: _maxLatitude,
        minLongitude: _minLongitude,
        maxLongitude: _maxLongitude,
      );
}

/// Represents geographic bounds.
class GeoBounds {
  const GeoBounds({
    required this.minLatitude,
    required this.maxLatitude,
    required this.minLongitude,
    required this.maxLongitude,
  });

  final double minLatitude;
  final double maxLatitude;
  final double minLongitude;
  final double maxLongitude;

  /// Center point of the bounds.
  double get centerLatitude => (minLatitude + maxLatitude) / 2;
  double get centerLongitude => (minLongitude + maxLongitude) / 2;

  /// Checks if a point is within bounds.
  bool contains(double latitude, double longitude) => latitude >= minLatitude &&
        latitude <= maxLatitude &&
        longitude >= minLongitude &&
        longitude <= maxLongitude;
}

/// Types of verification issues.
enum IssueType {
  /// Required field is missing or empty.
  missingField,

  /// Coordinates are outside valid bounds.
  invalidCoordinates,

  /// Duplicate entry detected.
  duplicate,

  /// Data format is invalid.
  invalidFormat,
}

/// Represents a single verification issue.
class VerificationIssue {
  const VerificationIssue({
    required this.restaurantId,
    required this.restaurantName,
    required this.type,
    required this.field,
    required this.message,
  });

  final int restaurantId;
  final String restaurantName;
  final IssueType type;
  final String field;
  final String message;

  @override
  String toString() =>
      '[ID: $restaurantId] ${type.name}: $field - $message';

  /// Converts to CSV row format.
  String toCsvRow() =>
      '$restaurantId,"$restaurantName",${type.name},$field,"$message"';
}

/// Report containing all verification results.
class VerificationReport {
  const VerificationReport({
    required this.totalRestaurants,
    required this.issues,
    required this.timestamp,
  });

  /// Creates an empty report (no issues).
  factory VerificationReport.empty() => VerificationReport(
        totalRestaurants: 0,
        issues: const [],
        timestamp: DateTime.now(),
      );

  final int totalRestaurants;
  final List<VerificationIssue> issues;
  final DateTime timestamp;

  /// Whether any issues were found.
  bool get hasIssues => issues.isNotEmpty;

  /// Number of valid restaurants (no issues).
  int get validCount => totalRestaurants - issuesByRestaurant.length;

  /// Count of issues by type.
  Map<IssueType, int> get issuesByType {
    final counts = <IssueType, int>{};
    for (final issue in issues) {
      counts[issue.type] = (counts[issue.type] ?? 0) + 1;
    }
    return counts;
  }

  /// Issues grouped by restaurant ID.
  Map<int, List<VerificationIssue>> get issuesByRestaurant {
    final grouped = <int, List<VerificationIssue>>{};
    for (final issue in issues) {
      grouped.putIfAbsent(issue.restaurantId, () => []).add(issue);
    }
    return grouped;
  }

  /// Generates a human-readable summary.
  String get summary {
    final buffer = StringBuffer()
      ..writeln('=== Data Verification Report ===')
      ..writeln('Generated: $timestamp')
      ..writeln('Total Restaurants: $totalRestaurants')
      ..writeln('Valid Restaurants: $validCount')
      ..writeln('Restaurants with Issues: ${issuesByRestaurant.length}')
      ..writeln('Total Issues: ${issues.length}')
      ..writeln();

    if (hasIssues) {
      buffer.writeln('Issues by Type:');
      for (final entry in issuesByType.entries) {
        buffer.writeln('  ${entry.key.name}: ${entry.value}');
      }
      buffer
        ..writeln()
        ..writeln('Detailed Issues:');
      for (final issue in issues) {
        buffer.writeln('  $issue');
      }
    } else {
      buffer.writeln('✓ All restaurants passed verification!');
    }

    return buffer.toString();
  }

  /// Exports report to CSV format.
  String toCsv() {
    final buffer = StringBuffer()
      ..writeln('restaurant_id,restaurant_name,issue_type,field,message');
    for (final issue in issues) {
      buffer.writeln(issue.toCsvRow());
    }
    return buffer.toString();
  }
}
