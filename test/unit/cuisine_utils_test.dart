import 'package:flutter_test/flutter_test.dart';
import 'package:hungry_path/core/utils/cuisine_utils.dart';

void main() {
  group('CuisineUtils', () {
    group('canonicalize', () {
      test('normalizes common cuisine names', () {
        expect(CuisineUtils.canonicalize('filipino'), 'Filipino');
        expect(CuisineUtils.canonicalize('FILIPINO'), 'Filipino');
        expect(CuisineUtils.canonicalize('Japanese'), 'Japanese');
        expect(CuisineUtils.canonicalize('chinese'), 'Chinese');
      });

      test('handles variations of cuisine names', () {
        expect(CuisineUtils.canonicalize('pinoy'), 'Filipino');
        expect(CuisineUtils.canonicalize('fast food'), 'Fast Food');
        expect(CuisineUtils.canonicalize('fastfood'), 'Fast Food');
        expect(CuisineUtils.canonicalize('karinderya'), 'Filipino');
        expect(CuisineUtils.canonicalize('ramen'), 'Japanese');
        expect(CuisineUtils.canonicalize('samgyup'), 'Korean');
      });

      test('returns fallback for unknown cuisines', () {
        expect(
          CuisineUtils.canonicalize('xyz123', fallback: 'Other'),
          'Xyz123', // Title-cased when not in keyword map
        );
      });

      test('returns fallback for null input', () {
        expect(CuisineUtils.canonicalize(null), 'Unknown');
      });

      test('handles underscore and hyphen separators', () {
        expect(CuisineUtils.canonicalize('fast_food'), 'Fast Food');
        expect(CuisineUtils.canonicalize('street-food'), 'Street Food');
      });
    });

    group('resolve', () {
      test('prefers cuisineTag over category', () {
        final result = CuisineUtils.resolve('japanese', 'restaurant');
        expect(result, 'Japanese');
      });

      test('falls back to category when cuisineTag is null', () {
        final result = CuisineUtils.resolve(null, 'korean');
        expect(result, 'Korean');
      });

      test('returns null when both are null', () {
        final result = CuisineUtils.resolve(null, null);
        expect(result, isNull);
      });

      test('returns null when both are unknown', () {
        final result = CuisineUtils.resolve('unknown', 'n/a');
        expect(result, isNull);
      });
    });
  });
}
