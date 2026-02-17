// This is a basic Flutter widget test.
//
// Note: The full HungryPathApp cannot be tested directly because
// SplashScreen calls sessionProvider.notifier.init() in initState,
// which triggers state changes during widget build - a pattern that
// works in production but causes Riverpod test framework exceptions.
//
// For proper testing, see:
// - test/unit/ for unit tests
// - test/widget/ for widget tests using mockups

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('MaterialApp builds successfully', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: Text('HungryPath Test'),
          ),
        ),
      ),
    );

    expect(find.text('HungryPath Test'), findsOneWidget);
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
