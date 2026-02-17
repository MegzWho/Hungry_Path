import 'package:flutter_test/flutter_test.dart';
import 'package:hungry_path/data/models/restaurant.dart';

void main() {
  group('Restaurant', () {
    group('fromMap', () {
      test('creates Restaurant from valid map with snake_case keys', () {
        final map = {
          'id': 1,
          'name': 'Test Restaurant',
          'address': '123 Main St, Santa Maria',
          'latitude': 14.8167,
          'longitude': 120.9570,
          'cuisine': 'Filipino',
          'phone': '+63 123 456 7890',
          'open_time': '08:00',
          'close_time': '22:00',
          'opening_hours': 'Mo-Su 08:00-22:00',
          'services': ['Dine-in', 'Takeout'],
          'price_level': 2,
        };

        final restaurant = Restaurant.fromMap(map);

        expect(restaurant.id, 1);
        expect(restaurant.name, 'Test Restaurant');
        expect(restaurant.address, '123 Main St, Santa Maria');
        expect(restaurant.latitude, 14.8167);
        expect(restaurant.longitude, 120.9570);
        expect(restaurant.cuisine, 'Filipino');
        expect(restaurant.phone, '+63 123 456 7890');
        expect(restaurant.openTime, '08:00');
        expect(restaurant.closeTime, '22:00');
        expect(restaurant.openingHours, 'Mo-Su 08:00-22:00');
        expect(restaurant.services, ['Dine-in', 'Takeout']);
        expect(restaurant.priceLevel, 2);
      });

      test('handles camelCase keys for backwards compatibility', () {
        final map = {
          'id': 2,
          'name': 'Camel Case Restaurant',
          'address': 'Test Address',
          'latitude': 14.8,
          'longitude': 120.9,
          'cuisine': 'Japanese',
          'phone': '12345',
          'openTime': '09:00',
          'closeTime': '21:00',
          'opening_hours': null,
          'services': <dynamic>[],
          'priceLevel': 3,
        };

        final restaurant = Restaurant.fromMap(map);

        expect(restaurant.openTime, '09:00');
        expect(restaurant.closeTime, '21:00');
        expect(restaurant.priceLevel, 3);
      });

      test('handles null and missing optional fields', () {
        final map = {
          'id': 3,
          'name': 'Minimal Restaurant',
          'address': 'Address',
          'latitude': 14.0,
          'longitude': 120.0,
          'cuisine': 'Unknown',
          'phone': '',
          'open_time': null,
          'close_time': null,
          'opening_hours': null,
          'services': null,
          'price_level': null,
        };

        final restaurant = Restaurant.fromMap(map);

        expect(restaurant.openTime, '');
        expect(restaurant.closeTime, '');
        expect(restaurant.openingHours, isNull);
        expect(restaurant.services, isEmpty);
        expect(restaurant.priceLevel, isNull);
      });
    });

    group('toMap', () {
      test('converts Restaurant to map with snake_case keys', () {
        const restaurant = Restaurant(
          id: 1,
          name: 'Test',
          address: 'Address',
          latitude: 14,
          longitude: 120,
          cuisine: 'Filipino',
          phone: '123',
          openTime: '08:00',
          closeTime: '22:00',
          openingHours: 'Mo-Su 08:00-22:00',
          services: ['Dine-in'],
          priceLevel: 2,
        );

        final map = restaurant.toMap();

        expect(map['id'], 1);
        expect(map['open_time'], '08:00');
        expect(map['close_time'], '22:00');
        expect(map['opening_hours'], 'Mo-Su 08:00-22:00');
        expect(map['price_level'], 2);
      });
    });

    group('toMapWithoutId', () {
      test('excludes id field for database inserts', () {
        const restaurant = Restaurant(
          id: 99,
          name: 'Test',
          address: 'Address',
          latitude: 14,
          longitude: 120,
          cuisine: 'Filipino',
          phone: '123',
          openTime: '08:00',
          closeTime: '22:00',
          openingHours: null,
          services: [],
          priceLevel: null,
        );

        final map = restaurant.toMapWithoutId();

        expect(map.containsKey('id'), isFalse);
        expect(map['name'], 'Test');
      });
    });

    group('copyWith', () {
      test('creates copy with modified fields', () {
        const original = Restaurant(
          id: 1,
          name: 'Original',
          address: 'Address',
          latitude: 14,
          longitude: 120,
          cuisine: 'Filipino',
          phone: '123',
          openTime: '08:00',
          closeTime: '22:00',
          openingHours: null,
          services: [],
          priceLevel: 2,
        );

        final copy = original.copyWith(
          name: 'Modified',
          priceLevel: 3,
        );

        expect(copy.id, 1);
        expect(copy.name, 'Modified');
        expect(copy.priceLevel, 3);
        expect(copy.cuisine, 'Filipino');
      });

      test('preserves all fields when no arguments provided', () {
        const original = Restaurant(
          id: 1,
          name: 'Test',
          address: 'Address',
          latitude: 14,
          longitude: 120,
          cuisine: 'Japanese',
          phone: '456',
          openTime: '10:00',
          closeTime: '20:00',
          openingHours: 'Mo-Fr 10:00-20:00',
          services: ['Dine-in', 'Takeout'],
          priceLevel: 1,
        );

        final copy = original.copyWith();

        expect(copy, original);
      });
    });

    group('equality', () {
      test('two restaurants with same values are equal', () {
        const r1 = Restaurant(
          id: 1,
          name: 'Test',
          address: 'Address',
          latitude: 14,
          longitude: 120,
          cuisine: 'Filipino',
          phone: '123',
          openTime: '08:00',
          closeTime: '22:00',
          openingHours: null,
          services: ['Dine-in'],
          priceLevel: 2,
        );

        const r2 = Restaurant(
          id: 1,
          name: 'Test',
          address: 'Address',
          latitude: 14,
          longitude: 120,
          cuisine: 'Filipino',
          phone: '123',
          openTime: '08:00',
          closeTime: '22:00',
          openingHours: null,
          services: ['Dine-in'],
          priceLevel: 2,
        );

        expect(r1, r2);
        expect(r1.hashCode, r2.hashCode);
      });

      test('restaurants with different values are not equal', () {
        const r1 = Restaurant(
          id: 1,
          name: 'Test 1',
          address: 'Address',
          latitude: 14,
          longitude: 120,
          cuisine: 'Filipino',
          phone: '123',
          openTime: '08:00',
          closeTime: '22:00',
          openingHours: null,
          services: [],
          priceLevel: 2,
        );

        const r2 = Restaurant(
          id: 2,
          name: 'Test 2',
          address: 'Address',
          latitude: 14,
          longitude: 120,
          cuisine: 'Filipino',
          phone: '123',
          openTime: '08:00',
          closeTime: '22:00',
          openingHours: null,
          services: [],
          priceLevel: 2,
        );

        expect(r1, isNot(r2));
      });
    });

    group('toString', () {
      test('returns readable string representation', () {
        const restaurant = Restaurant(
          id: 1,
          name: 'Jollibee',
          address: 'Santa Maria',
          latitude: 14,
          longitude: 120,
          cuisine: 'Fast Food',
          phone: '123',
          openTime: '08:00',
          closeTime: '22:00',
          openingHours: null,
          services: [],
          priceLevel: 2,
        );

        final str = restaurant.toString();

        expect(str, contains('Restaurant'));
        expect(str, contains('Jollibee'));
        expect(str, contains('Fast Food'));
      });
    });
  });
}
