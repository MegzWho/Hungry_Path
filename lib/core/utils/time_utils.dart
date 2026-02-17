import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Time utilities migrated from RestaurantFilter.java
class TimeUtils {
  TimeUtils._();

  /// Parse time string (HH:mm) to TimeOfDay
  static TimeOfDay? parseTime(String? timeString) {
    if (timeString == null || timeString.isEmpty) return null;
    
    try {
      final parts = timeString.split(':');
      if (parts.length != 2) return null;
      
      final hour = int.parse(parts[0]);
      final minute = int.parse(parts[1]);
      
      if (hour < 0 || hour > 23 || minute < 0 || minute > 59) return null;
      
      return TimeOfDay(hour: hour, minute: minute);
    } on Exception {
      return null;
    }
  }

  /// Check if currently open using opening_hours (OSM) or open/close times.
  /// Handles overnight hours (e.g., 22:00 - 02:00).
  static bool isOpenNow({
    required String? openTime,
    required String? closeTime,
    String? openingHours,
  }) {
    final parsedFromSchedule = _isOpenFromOpeningHours(openingHours);
    if (parsedFromSchedule != null) {
      return parsedFromSchedule;
    }
    return _isOpenFromSimpleTimes(openTime, closeTime);
  }

  static bool _isOpenFromSimpleTimes(String? openTime, String? closeTime) {
    if (openTime == null || closeTime == null) return false;

    final open = parseTime(openTime);
    final close = parseTime(closeTime);

    if (open == null || close == null) return false;

    final now = TimeOfDay.now();
    return _isWithinRange(now, open, close);
  }

  static bool? _isOpenFromOpeningHours(String? openingHours) {
    if (openingHours == null) return null;
    final raw = openingHours.trim();
    if (raw.isEmpty) return null;
    final lower = raw.toLowerCase();
    if (lower.contains('24/7')) return true;

    final now = DateTime.now();
    final currentDay = now.weekday; // 1=Mon..7=Sun
    final nowTime = TimeOfDay(hour: now.hour, minute: now.minute);

    final segments = raw.split(';');
    var hasParsed = false;
    for (final segment in segments) {
      final trimmed = segment.trim();
      if (trimmed.isEmpty) continue;

      final parts = trimmed.split(RegExp(r'\s+'));
      if (parts.isEmpty) continue;

      var dayPart = '';
      var timePart = '';
      if (parts.length == 1) {
        timePart = parts.first;
      } else {
        dayPart = parts.first;
        timePart = parts.sublist(1).join(' ');
      }

      if (dayPart.isNotEmpty && !_matchesDayPart(dayPart, currentDay)) {
        hasParsed = true;
        continue;
      }

      if (_matchesTimePart(timePart, nowTime)) {
        return true;
      }
      hasParsed = true;
    }

    return hasParsed ? false : null;
  }

  static bool _matchesDayPart(String dayPart, int currentDay) {
    final tokens = dayPart.split(',');
    for (final token in tokens) {
      final trimmed = token.trim();
      if (trimmed.isEmpty) continue;
      final range = trimmed.split('-');
      if (range.length == 1) {
        final day = _weekdayFromToken(range.first);
        if (day != null && day == currentDay) return true;
      } else if (range.length == 2) {
        final start = _weekdayFromToken(range.first);
        final end = _weekdayFromToken(range.last);
        if (start == null || end == null) continue;
        if (start <= end) {
          if (currentDay >= start && currentDay <= end) return true;
        } else {
          if (currentDay >= start || currentDay <= end) return true;
        }
      }
    }
    return false;
  }

  static bool _matchesTimePart(String timePart, TimeOfDay now) {
    final cleaned = timePart.trim();
    if (cleaned.isEmpty) return false;
    if (cleaned.toLowerCase().contains('off') ||
        cleaned.toLowerCase().contains('closed')) {
      return false;
    }

    final ranges = cleaned.split(',');
    for (final range in ranges) {
      final times = range.trim().split('-');
      if (times.length != 2) continue;
      final start = parseTime(times.first.trim());
      final end = parseTime(times.last.trim());
      if (start == null || end == null) continue;
      if (_isWithinRange(now, start, end)) {
        return true;
      }
    }
    return false;
  }

  static int? _weekdayFromToken(String token) {
    switch (token.trim().toLowerCase()) {
      case 'mo':
        return DateTime.monday;
      case 'tu':
      case 'tue':
        return DateTime.tuesday;
      case 'we':
      case 'wed':
        return DateTime.wednesday;
      case 'th':
      case 'thu':
        return DateTime.thursday;
      case 'fr':
        return DateTime.friday;
      case 'sa':
      case 'sat':
        return DateTime.saturday;
      case 'su':
      case 'sun':
        return DateTime.sunday;
      default:
        return null;
    }
  }

  static bool _isWithinRange(TimeOfDay now, TimeOfDay open, TimeOfDay close) {
    final nowMinutes = now.hour * 60 + now.minute;
    final openMinutes = open.hour * 60 + open.minute;
    final closeMinutes = close.hour * 60 + close.minute;

    if (closeMinutes < openMinutes) {
      return nowMinutes >= openMinutes || nowMinutes <= closeMinutes;
    }
    return nowMinutes >= openMinutes && nowMinutes <= closeMinutes;
  }

  /// Format time range for display
  static String formatTimeRange(String? openTime, String? closeTime) {
    if (openTime == null ||
        closeTime == null ||
        openTime.isEmpty ||
        closeTime.isEmpty) {
      return 'Hours unavailable';
    }
    return '$openTime - $closeTime';
  }

  /// Convert TimeOfDay to HH:mm string
  static String formatTimeOfDay(TimeOfDay time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  /// Get current time as HH:mm string
  static String getCurrentTimeString() {
    final now = TimeOfDay.now();
    return formatTimeOfDay(now);
  }

  /// Format DateTime to string
  static String formatDate(DateTime date) {
    return DateFormat.yMMMd().add_jm().format(date);
  }
}
