# Repository Structure Overview

## Scope
This document describes the current repository structure for HungryPath Flutter based on tracked files. It is intended as a map of the codebase, assets, and supporting materials.

## Root layout
- .github/workflows/flutter.yml: CI workflow for Flutter.
- .gitignore: ignore rules for build artifacts and local config.
- .metadata: Flutter tool metadata (generated).
- analysis_options.yaml: lint and analysis configuration.
- pubspec.yaml: app metadata and dependencies.
- pubspec.lock: resolved dependency versions (generated).
- README.md: project overview and setup.
- schema.sql: SQL reference or snapshot.
- Documentations/: thesis testing guide and research artifacts.
- docs/: repository documentation (this folder).
- assets/: asset placeholders for fonts and images.
- lib/: application source code (Dart).
- test/: unit and widget tests.
- scripts/: automation scripts.
- supabase/: backend migrations and edge function.
- android/, ios/, macos/, linux/, windows/, web/: platform scaffolding.

## Application source (lib/)
### Entry points
- lib/main.dart: app startup, service initialization, and runApp.
- lib/app.dart: root widget, theme, and router wiring.

### core/
- accessibility/: accessibility utilities.
- analytics/: performance metrics and benchmarking.
- animations/: shared animation definitions.
- config/: environment loading.
- constants/: colors, spacing, strings, theme, typography, geo bounds.
- error/: error types, handling, and result wrappers.
- extensions/: context extensions.
- utils/: cuisine, distance, time, and data verification helpers.

### data/
- local/: Hive bootstrap and restaurant cache repository.
- models/: restaurant, review, submission, filter, and user profile models.
- repositories/: restaurant and review data repositories.

### domain/
- restaurant_recommendation_service.dart: domain logic entry.

### features/
- admin/: admin dashboards.
- auth/: login, signup, and OTP widget.
- evaluation/: quality survey screen.
- favorites/: favorites screen.
- home/: main menu screen.
- map/: map screen.
- onboarding/: onboarding screen and widgets.
- preferences/: user preferences screen.
- privacy/: privacy policy screen.
- restaurants/: list, detail, controller/state/providers, and widgets.
- reviews/: reviews screen and widgets.
- splash/: splash screen.

### providers/
- App-wide Riverpod providers grouped by domain and feature.

### router/
- app_router.dart: GoRouter configuration and route wiring.

### services/
- connectivity, consent, favorites, location, map cache, navigation, onboarding,
  photo, places, session, share, supabase, user preference services.

### widgets/common/
- Shared UI components (buttons, cards, fields, banners, dialogs, galleries).

## Tests (test/)
- unit/: cuisine, distance, time, and model/filter tests.
- widget/: widget tests for UI components and key screens.

## Backend (supabase/)
- migrations/: database schema changes.
- functions/ai-review-submission/: edge function for review processing.
- .temp/: local Supabase CLI state (environment specific).

## Platform scaffolding
- android/: Gradle build, manifests, and native entry points.
- ios/: Xcode project, assets, and Info.plist.
- macos/: Xcode project, assets, and entitlements.
- linux/: CMake and runner.
- windows/: CMake and runner.
- web/: web bootstrap files and icons.

