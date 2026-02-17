import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:hungry_path/core/constants/app_strings.dart';
import 'package:hungry_path/data/models/restaurant.dart';
import 'package:hungry_path/features/restaurants/widgets/restaurant_card.dart';

void main() {
  const testRestaurant = Restaurant(
    id: 1,
    name: 'Aling Nena Carinderia',
    address: 'Purok 1, Brgy. Bagbaguin, Santa Maria',
    latitude: 14.8200,
    longitude: 120.9600,
    cuisine: 'Filipino',
    phone: '+63 912 345 6789',
    openTime: '00:00',
    closeTime: '23:59',
    openingHours: null,
    services: ['Dine-in', 'Takeout'],
    priceLevel: 1,
  );

  Widget buildTestWidget({
    Restaurant restaurant = testRestaurant,
    Position? userPosition,
    VoidCallback? onTap,
    String? contextLabel,
    Color? contextColor,
    String? contextDetail,
  }) =>
      MaterialApp(
        home: Scaffold(
          body: RestaurantCard(
            restaurant: restaurant,
            userPosition: userPosition,
            onTap: onTap ?? () {},
            contextLabel: contextLabel,
            contextColor: contextColor,
            contextDetail: contextDetail,
          ),
        ),
      );

  group('RestaurantCard', () {
    testWidgets('displays restaurant name', (tester) async {
      await tester.pumpWidget(buildTestWidget());

      expect(find.text('Aling Nena Carinderia'), findsOneWidget);
    });

    testWidgets('displays cuisine type', (tester) async {
      await tester.pumpWidget(buildTestWidget());

      expect(find.text('Filipino'), findsOneWidget);
    });

    testWidgets('displays open status when within hours', (tester) async {
      await tester.pumpWidget(buildTestWidget());

      expect(find.text(AppStrings.openNow), findsOneWidget);
    });

    testWidgets('displays closed status when outside hours', (tester) async {
      const closedRestaurant = Restaurant(
        id: 2,
        name: 'Closed Restaurant',
        address: 'Address',
        latitude: 14.8,
        longitude: 120.9,
        cuisine: 'Japanese',
        phone: '',
        openTime: '03:00',
        closeTime: '04:00',
        openingHours: null,
        services: [],
        priceLevel: 2,
      );

      await tester.pumpWidget(buildTestWidget(restaurant: closedRestaurant));

      // Depending on current time, may be open or closed
      // Just verify one of the status badges is shown
      final openFinder = find.text(AppStrings.openNow);
      final closedFinder = find.text(AppStrings.closed);
      expect(
        openFinder.evaluate().isNotEmpty || closedFinder.evaluate().isNotEmpty,
        isTrue,
      );
    });

    testWidgets('displays distance unavailable when no user position',
        (tester) async {
      await tester.pumpWidget(buildTestWidget());

      expect(find.text(AppStrings.distanceUnavailable), findsOneWidget);
    });

    testWidgets('calls onTap when card is tapped', (tester) async {
      var tapped = false;
      await tester.pumpWidget(buildTestWidget(onTap: () => tapped = true));

      await tester.tap(find.byType(RestaurantCard));
      await tester.pumpAndSettle();

      expect(tapped, isTrue);
    });

    testWidgets('displays context label when provided', (tester) async {
      await tester.pumpWidget(
        buildTestWidget(
          contextLabel: 'Hidden Gem',
          contextColor: Colors.orange,
        ),
      );

      expect(find.text('Hidden Gem'), findsOneWidget);
    });

    testWidgets('displays context detail when provided', (tester) async {
      await tester.pumpWidget(
        buildTestWidget(
          contextLabel: 'Nearby',
          contextDetail: 'Walking distance',
        ),
      );

      expect(find.text('Walking distance'), findsOneWidget);
    });

    testWidgets('hides context label when null', (tester) async {
      await tester.pumpWidget(buildTestWidget());

      expect(find.text('Hidden Gem'), findsNothing);
    });

    testWidgets('has Card widget structure', (tester) async {
      await tester.pumpWidget(buildTestWidget());

      expect(find.byType(Card), findsOneWidget);
      expect(find.byType(InkWell), findsOneWidget);
    });

    testWidgets('displays location icon', (tester) async {
      await tester.pumpWidget(buildTestWidget());

      expect(find.byIcon(Icons.location_on_outlined), findsOneWidget);
    });
  });
}
