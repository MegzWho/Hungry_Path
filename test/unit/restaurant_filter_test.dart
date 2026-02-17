import 'package:flutter_test/flutter_test.dart';
import 'package:hungry_path/data/models/restaurant.dart';
import 'package:hungry_path/data/models/restaurant_filter.dart';

void main() {
  group('RestaurantFilter', () {
    final testRestaurants = [
      const Restaurant(
        id: 1,
        name: 'Jollibee Santa Maria',
        address: 'Main St, Brgy. Poblacion, Santa Maria',
        latitude: 14.8167,
        longitude: 120.9570,
        cuisine: 'Fast Food',
        phone: '123',
        openTime: '06:00',
        closeTime: '23:00',
        openingHours: null,
        services: ['Dine-in', 'Takeout', 'Delivery'],
        priceLevel: 2,
      ),
      const Restaurant(
        id: 2,
        name: 'Aling Nena Carinderia',
        address: 'Purok 1, Brgy. Bagbaguin, Santa Maria',
        latitude: 14.8200,
        longitude: 120.9600,
        cuisine: 'Filipino',
        phone: '',
        openTime: '05:00',
        closeTime: '14:00',
        openingHours: null,
        services: ['Dine-in'],
        priceLevel: 1,
      ),
      const Restaurant(
        id: 3,
        name: 'Tokyo Ramen House',
        address: 'Plaza St, Santa Maria',
        latitude: 14.8150,
        longitude: 120.9550,
        cuisine: 'Japanese',
        phone: '456',
        openTime: '11:00',
        closeTime: '21:00',
        openingHours: null,
        services: ['Dine-in', 'Takeout'],
        priceLevel: 3,
      ),
    ];

    group('apply - name filter', () {
      test('filters by name case-insensitively', () {
        final results = RestaurantFilter.apply(
          restaurants: testRestaurants,
          query: 'jollibee',
        );

        expect(results.length, 1);
        expect(results.first.name, 'Jollibee Santa Maria');
      });

      test('returns all when query is empty', () {
        final results = RestaurantFilter.apply(
          restaurants: testRestaurants,
          query: '',
        );

        expect(results.length, 3);
      });

      test('returns empty when no match', () {
        final results = RestaurantFilter.apply(
          restaurants: testRestaurants,
          query: 'mcdonalds',
        );

        expect(results, isEmpty);
      });
    });

    group('apply - cuisine filter', () {
      test('filters by cuisine type', () {
        final results = RestaurantFilter.apply(
          restaurants: testRestaurants,
          cuisine: 'Filipino',
        );

        expect(results.length, 1);
        expect(results.first.name, 'Aling Nena Carinderia');
      });

      test('returns all when cuisine is All', () {
        final results = RestaurantFilter.apply(
          restaurants: testRestaurants,
          cuisine: 'All',
        );

        expect(results.length, 3);
      });
    });

    group('apply - price filter', () {
      test('filters by max price level', () {
        final results = RestaurantFilter.apply(
          restaurants: testRestaurants,
          maxPriceLevel: 2,
        );

        expect(results.length, 2);
        expect(results.any((r) => r.name == 'Tokyo Ramen House'), isFalse);
      });

      test('includes all when maxPriceLevel is null', () {
        final results = RestaurantFilter.apply(
          restaurants: testRestaurants,
        );

        expect(results.length, 3);
      });
    });

    group('apply - services filter', () {
      test('filters by required services', () {
        final results = RestaurantFilter.apply(
          restaurants: testRestaurants,
          selectedServices: ['Delivery'],
        );

        expect(results.length, 1);
        expect(results.first.name, 'Jollibee Santa Maria');
      });

      test('requires ALL selected services', () {
        final results = RestaurantFilter.apply(
          restaurants: testRestaurants,
          selectedServices: ['Dine-in', 'Takeout'],
        );

        expect(results.length, 2);
        expect(results.any((r) => r.name == 'Aling Nena Carinderia'), isFalse);
      });
    });

    group('apply - combined filters', () {
      test('applies multiple filters with AND logic', () {
        final results = RestaurantFilter.apply(
          restaurants: testRestaurants,
          cuisine: 'Fast Food',
          maxPriceLevel: 2,
          selectedServices: ['Dine-in'],
        );

        expect(results.length, 1);
        expect(results.first.name, 'Jollibee Santa Maria');
      });
    });

    group('isLikelyChain', () {
      test('identifies known chain restaurants', () {
        expect(RestaurantFilter.isLikelyChain('Jollibee Santa Maria'), isTrue);
        expect(RestaurantFilter.isLikelyChain('McDonalds'), isTrue);
        expect(RestaurantFilter.isLikelyChain('KFC Drive Thru'), isTrue);
        expect(RestaurantFilter.isLikelyChain('Chowking'), isTrue);
        expect(RestaurantFilter.isLikelyChain('Mang Inasal'), isTrue);
      });

      test('returns false for local restaurants', () {
        expect(RestaurantFilter.isLikelyChain('Aling Nena Carinderia'), isFalse);
        expect(RestaurantFilter.isLikelyChain('Kuya Boy Tapsilog'), isFalse);
        expect(RestaurantFilter.isLikelyChain('Nanay Rosing Lugawan'), isFalse);
      });
    });

    group('isHiddenSpot', () {
      test('identifies local hidden spots', () {
        const localSpot = Restaurant(
          id: 1,
          name: 'Nanay Rosing Lugawan',
          address: 'Purok 3, Brgy. Poblacion',
          latitude: 14.8167,
          longitude: 120.9570,
          cuisine: 'Filipino',
          phone: '',
          openTime: '04:00',
          closeTime: '12:00',
          openingHours: null,
          services: ['Dine-in'],
          priceLevel: 1,
        );

        expect(RestaurantFilter.isHiddenSpot(localSpot), isTrue);
      });

      test('excludes chain restaurants from hidden spots', () {
        const chain = Restaurant(
          id: 1,
          name: 'Jollibee',
          address: 'Mall Plaza',
          latitude: 14.8167,
          longitude: 120.9570,
          cuisine: 'Fast Food',
          phone: '123',
          openTime: '08:00',
          closeTime: '22:00',
          openingHours: null,
          services: ['Dine-in', 'Takeout', 'Delivery'],
          priceLevel: 2,
        );

        expect(RestaurantFilter.isHiddenSpot(chain), isFalse);
      });
    });

    group('hiddenSpotScore', () {
      test('gives higher scores to local eateries', () {
        const localSpot = Restaurant(
          id: 1,
          name: 'Mang Pedro Carinderia',
          address: 'Barangay Poblacion, Santa Maria',
          latitude: 14.8167,
          longitude: 120.9570,
          cuisine: 'Filipino Lutong Bahay',
          phone: '',
          openTime: '05:00',
          closeTime: '14:00',
          openingHours: null,
          services: ['Dine-in'],
          priceLevel: 1,
        );

        const chain = Restaurant(
          id: 2,
          name: 'Jollibee Mall Branch',
          address: 'SM City Center',
          latitude: 14.8167,
          longitude: 120.9570,
          cuisine: 'Fast Food',
          phone: '123',
          openTime: '08:00',
          closeTime: '22:00',
          openingHours: null,
          services: ['Dine-in', 'Takeout'],
          priceLevel: 2,
        );

        final localScore = RestaurantFilter.hiddenSpotScore(localSpot);
        final chainScore = RestaurantFilter.hiddenSpotScore(chain);

        expect(localScore, greaterThan(chainScore));
      });
    });

    group('getUniqueCuisines', () {
      test('returns unique cuisines with All as first option', () {
        final cuisines = RestaurantFilter.getUniqueCuisines(testRestaurants);

        expect(cuisines.first, 'All');
        expect(cuisines.contains('Filipino'), isTrue);
        expect(cuisines.contains('Japanese'), isTrue);
        expect(cuisines.contains('Fast Food'), isTrue);
      });

      test('excludes unknown cuisines', () {
        final restaurantsWithUnknown = [
          ...testRestaurants,
          const Restaurant(
            id: 99,
            name: 'Unknown Place',
            address: 'Address',
            latitude: 14.8,
            longitude: 120.9,
            cuisine: 'unknown',
            phone: '',
            openTime: '08:00',
            closeTime: '22:00',
            openingHours: null,
            services: [],
            priceLevel: null,
          ),
        ];

        final cuisines = RestaurantFilter.getUniqueCuisines(restaurantsWithUnknown);

        expect(cuisines.contains('unknown'), isFalse);
      });
    });

    group('getUniqueServices', () {
      test('returns sorted unique services', () {
        final services = RestaurantFilter.getUniqueServices(testRestaurants);

        expect(services, ['Delivery', 'Dine-in', 'Takeout']);
      });
    });
  });

  group('RestaurantFilterParams', () {
    group('copyWith', () {
      test('creates copy with modified fields', () {
        const original = RestaurantFilterParams(
          query: 'test',
          cuisine: 'Filipino',
        );

        final copy = original.copyWith(
          openNow: true,
          maxDistanceMeters: () => 2000,
        );

        expect(copy.query, 'test');
        expect(copy.cuisine, 'Filipino');
        expect(copy.openNow, isTrue);
        expect(copy.maxDistanceMeters, 2000);
      });

      test('allows setting nullable fields to null', () {
        const original = RestaurantFilterParams(
          query: 'test',
          cuisine: 'Filipino',
        );

        final copy = original.copyWith(
          query: () => null,
          cuisine: () => null,
        );

        expect(copy.query, isNull);
        expect(copy.cuisine, isNull);
      });
    });

    group('equality', () {
      test('equal params have same hashCode', () {
        const p1 = RestaurantFilterParams(
          query: 'test',
          openNow: true,
        );
        const p2 = RestaurantFilterParams(
          query: 'test',
          openNow: true,
        );

        expect(p1, p2);
        expect(p1.hashCode, p2.hashCode);
      });
    });
  });
}
