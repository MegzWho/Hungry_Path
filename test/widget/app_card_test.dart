import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:hungry_path/widgets/common/app_card.dart';

void main() {
  group('AppCard', () {
    testWidgets('renders child content', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: AppCard(
              child: Text('Card Content'),
            ),
          ),
        ),
      );

      expect(find.text('Card Content'), findsOneWidget);
      expect(find.byType(Card), findsOneWidget);
    });

    testWidgets('applies medium elevation by default', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: AppCard(
              child: Text('Test'),
            ),
          ),
        ),
      );

      final card = tester.widget<Card>(find.byType(Card));
      expect(card.elevation, equals(AppCardElevation.medium.value));
    });

    testWidgets('applies low elevation when specified', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: AppCard(
              elevation: AppCardElevation.low,
              child: Text('Test'),
            ),
          ),
        ),
      );

      final card = tester.widget<Card>(find.byType(Card));
      expect(card.elevation, equals(AppCardElevation.low.value));
    });

    testWidgets('applies flat elevation (no shadow)', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: AppCard(
              elevation: AppCardElevation.flat,
              child: Text('Test'),
            ),
          ),
        ),
      );

      final card = tester.widget<Card>(find.byType(Card));
      expect(card.elevation, equals(0));
    });

    testWidgets('calls onTap when tapped', (tester) async {
      var tapped = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AppCard(
              onTap: () => tapped = true,
              child: const Text('Tappable'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Tappable'));
      expect(tapped, isTrue);
    });

    testWidgets('includes InkWell when onTap is provided', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AppCard(
              onTap: () {},
              child: const Text('Test'),
            ),
          ),
        ),
      );

      expect(find.byType(InkWell), findsOneWidget);
    });

    testWidgets('does not include InkWell when onTap is null', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: AppCard(
              child: Text('Test'),
            ),
          ),
        ),
      );

      expect(find.byType(InkWell), findsNothing);
    });
  });

  group('AppCardCompact', () {
    testWidgets('renders with compact padding', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: AppCardCompact(
              child: Text('Compact Card'),
            ),
          ),
        ),
      );

      expect(find.text('Compact Card'), findsOneWidget);
      expect(find.byType(Card), findsOneWidget);
    });

    testWidgets('uses low elevation by default', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: AppCardCompact(
              child: Text('Test'),
            ),
          ),
        ),
      );

      final card = tester.widget<Card>(find.byType(Card));
      expect(card.elevation, equals(AppCardElevation.low.value));
    });
  });

  group('AppCardListItem', () {
    testWidgets('renders with bottom margin', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                AppCardListItem(child: Text('Item 1')),
                AppCardListItem(child: Text('Item 2')),
              ],
            ),
          ),
        ),
      );

      expect(find.text('Item 1'), findsOneWidget);
      expect(find.text('Item 2'), findsOneWidget);
    });

    testWidgets('is tappable when onTap is provided', (tester) async {
      var tapped = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AppCardListItem(
              onTap: () => tapped = true,
              child: const Text('Tappable Item'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Tappable Item'));
      expect(tapped, isTrue);
    });
  });

  group('AppCardElevation', () {
    test('flat has value 0', () {
      expect(AppCardElevation.flat.value, equals(0));
    });

    test('low has value 2', () {
      expect(AppCardElevation.low.value, equals(2));
    });

    test('medium has value 4', () {
      expect(AppCardElevation.medium.value, equals(4));
    });

    test('high has value 8', () {
      expect(AppCardElevation.high.value, equals(8));
    });
  });
}
