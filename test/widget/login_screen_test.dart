import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hungry_path/core/constants/app_strings.dart';
import 'package:hungry_path/features/auth/login_screen.dart';

void main() {
  Widget buildTestWidget() => const ProviderScope(
        child: MaterialApp(
          home: Scaffold(body: LoginScreen()),
        ),
      );

  group('LoginScreen', () {
    testWidgets('displays welcome text', (tester) async {
      await tester.pumpWidget(buildTestWidget());

      expect(find.text(AppStrings.welcomeBack), findsOneWidget);
    });

    testWidgets('has email text field', (tester) async {
      await tester.pumpWidget(buildTestWidget());

      expect(find.byIcon(Icons.email_outlined), findsOneWidget);
    });

    testWidgets('has password text field', (tester) async {
      await tester.pumpWidget(buildTestWidget());

      expect(find.byIcon(Icons.lock_outline), findsOneWidget);
    });

    testWidgets('has login button', (tester) async {
      await tester.pumpWidget(buildTestWidget());

      expect(find.text(AppStrings.login), findsOneWidget);
    });

    testWidgets('has sign up link', (tester) async {
      await tester.pumpWidget(buildTestWidget());

      // The new UI splits the text into two widgets
      expect(find.text('Sign up'), findsOneWidget);
    });

    testWidgets('displays logo icon', (tester) async {
      await tester.pumpWidget(buildTestWidget());

      // The new UI uses location_on_rounded instead of location_on
      expect(find.byIcon(Icons.location_on_rounded), findsOneWidget);
    });

    testWidgets('password visibility toggle exists', (tester) async {
      await tester.pumpWidget(buildTestWidget());

      // Initially password is hidden, so visibility icon should show
      expect(find.byIcon(Icons.visibility), findsOneWidget);
    });

    testWidgets('can toggle password visibility', (tester) async {
      await tester.pumpWidget(buildTestWidget());

      // Initially shows visibility icon (password hidden)
      expect(find.byIcon(Icons.visibility), findsOneWidget);
      expect(find.byIcon(Icons.visibility_off), findsNothing);

      // Tap to show password
      await tester.tap(find.byIcon(Icons.visibility));
      await tester.pump();

      // Now shows visibility_off icon (password visible)
      expect(find.byIcon(Icons.visibility_off), findsOneWidget);
      expect(find.byIcon(Icons.visibility), findsNothing);
    });

    testWidgets('validates empty email', (tester) async {
      await tester.pumpWidget(buildTestWidget());

      // Scroll to make the login button visible
      await tester.scrollUntilVisible(
        find.text(AppStrings.login),
        50.0,
        scrollable: find.byType(Scrollable).first,
      );

      // Tap login without entering anything
      await tester.tap(find.text(AppStrings.login));
      await tester.pumpAndSettle();

      // Should show validation error
      expect(find.text(AppStrings.emailRequired), findsOneWidget);
    });

    testWidgets('validates invalid email format', (tester) async {
      await tester.pumpWidget(buildTestWidget());

      // Enter invalid email
      await tester.enterText(
        find.widgetWithIcon(TextFormField, Icons.email_outlined),
        'notanemail',
      );

      // Scroll to make the login button visible
      await tester.scrollUntilVisible(
        find.text(AppStrings.login),
        50.0,
        scrollable: find.byType(Scrollable).first,
      );

      await tester.tap(find.text(AppStrings.login));
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.invalidEmail), findsOneWidget);
    });

    testWidgets('validates empty password', (tester) async {
      await tester.pumpWidget(buildTestWidget());

      // Enter valid email but no password
      await tester.enterText(
        find.widgetWithIcon(TextFormField, Icons.email_outlined),
        'test@example.com',
      );

      // Scroll to make the login button visible
      await tester.scrollUntilVisible(
        find.text(AppStrings.login),
        50.0,
        scrollable: find.byType(Scrollable).first,
      );

      await tester.tap(find.text(AppStrings.login));
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.passwordRequired), findsOneWidget);
    });

    testWidgets('validates short password', (tester) async {
      await tester.pumpWidget(buildTestWidget());

      // Enter valid email and short password
      await tester.enterText(
        find.widgetWithIcon(TextFormField, Icons.email_outlined),
        'test@example.com',
      );
      await tester.enterText(
        find.widgetWithIcon(TextFormField, Icons.lock_outline),
        '123',
      );

      // Scroll to make the login button visible
      await tester.scrollUntilVisible(
        find.text(AppStrings.login),
        50.0,
        scrollable: find.byType(Scrollable).first,
      );

      await tester.tap(find.text(AppStrings.login));
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.passwordTooShort), findsOneWidget);
    });

    testWidgets('has two TextFormFields', (tester) async {
      await tester.pumpWidget(buildTestWidget());

      expect(find.byType(TextFormField), findsNWidgets(2));
    });

    testWidgets('has Form widget for validation', (tester) async {
      await tester.pumpWidget(buildTestWidget());

      expect(find.byType(Form), findsOneWidget);
    });
  });
}
