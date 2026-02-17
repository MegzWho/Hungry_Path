import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hungry_path/core/utils/time_utils.dart';

void main() {
  group('TimeUtils', () {
    group('parseTime', () {
      test('parses HH:mm format correctly', () {
        final time = TimeUtils.parseTime('14:30');

        expect(time, isNotNull);
        expect(time!.hour, 14);
        expect(time.minute, 30);
      });

      test('parses single-digit hours', () {
        final time = TimeUtils.parseTime('8:00');

        expect(time, isNotNull);
        expect(time!.hour, 8);
        expect(time.minute, 0);
      });

      test('returns null for invalid format', () {
        expect(TimeUtils.parseTime('invalid'), isNull);
        expect(TimeUtils.parseTime(''), isNull);
        expect(TimeUtils.parseTime(null), isNull);
      });

      test('returns null for out-of-range hours', () {
        expect(TimeUtils.parseTime('25:00'), isNull);
        expect(TimeUtils.parseTime('12:60'), isNull);
      });

      test('parses edge cases', () {
        expect(TimeUtils.parseTime('00:00')?.hour, 0);
        expect(TimeUtils.parseTime('23:59')?.hour, 23);
      });
    });

    group('formatTimeRange', () {
      test('formats time range correctly', () {
        final formatted = TimeUtils.formatTimeRange('08:00', '22:00');

        expect(formatted, '08:00 - 22:00');
      });

      test('handles empty times', () {
        final formatted = TimeUtils.formatTimeRange('', '');

        expect(formatted, 'Hours unavailable');
      });

      test('handles null times', () {
        final formatted = TimeUtils.formatTimeRange(null, null);

        expect(formatted, 'Hours unavailable');
      });
    });

    group('isOpenNow', () {
      test('returns true when current time is within range', () {
        const openTime = '00:00';
        const closeTime = '23:59';

        final isOpen = TimeUtils.isOpenNow(
          openTime: openTime,
          closeTime: closeTime,
        );

        expect(isOpen, isTrue);
      });

      test('handles overnight hours (e.g., 22:00 - 06:00)', () {
        final isOpen = TimeUtils.isOpenNow(
          openTime: '22:00',
          closeTime: '06:00',
        );

        final now = DateTime.now();
        final shouldBeOpen = now.hour >= 22 || now.hour < 6;
        expect(isOpen, shouldBeOpen);
      });

      test('returns false for empty times', () {
        final isOpen = TimeUtils.isOpenNow(
          openTime: '',
          closeTime: '',
        );

        expect(isOpen, isFalse);
      });

      test('returns false for null times', () {
        final isOpen = TimeUtils.isOpenNow(
          openTime: null,
          closeTime: null,
        );

        expect(isOpen, isFalse);
      });

      test('respects 24/7 in opening_hours', () {
        final isOpen = TimeUtils.isOpenNow(
          openTime: null,
          closeTime: null,
          openingHours: '24/7',
        );

        expect(isOpen, isTrue);
      });
    });

    group('formatTimeOfDay', () {
      test('formats TimeOfDay to HH:mm', () {
        const time = TimeOfDay(hour: 9, minute: 5);
        expect(TimeUtils.formatTimeOfDay(time), '09:05');
      });

      test('formats afternoon times', () {
        const time = TimeOfDay(hour: 14, minute: 30);
        expect(TimeUtils.formatTimeOfDay(time), '14:30');
      });
    });

    group('getCurrentTimeString', () {
      test('returns current time in HH:mm format', () {
        final timeString = TimeUtils.getCurrentTimeString();
        expect(timeString, matches(RegExp(r'^\d{2}:\d{2}$')));
      });
    });
  });
}
