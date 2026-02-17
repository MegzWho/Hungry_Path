# HungryPath Redesign Proposal

## Executive Summary

This document proposes architectural improvements and design system enhancements based on a deep analysis of the HungryPath Flutter codebase. The recommendations focus on three areas:

1. **User Flow Optimization** - Reduce friction, improve discoverability
2. **Design System Unification** - Create consistent, accessible tokens
3. **Architecture Improvements** - Address technical debt

---

## Part 1: User Flow Redesign

### Current Pain Points

| Issue | Impact | Severity |
|-------|--------|----------|
| 10+ interactions to see first restaurant (new user) | High abandonment risk | Critical |
| Onboarding loops back to Splash | Stuttery experience | Medium |
| Session expiry loses user context | Frustration | Medium |
| Settings buried deep (Privacy, Metrics) | Hard to find | Low |
| Map and List are separate entry points | Cognitive load | Medium |

### Proposed Flow: Streamlined Discovery

```
┌─────────────────────────────────────────────────────────────┐
│                    NEW USER JOURNEY                         │
├─────────────────────────────────────────────────────────────┤
│                                                             │
│  [Splash] ─2s─► [Onboarding 3 pages] ─► [Home+Preview]     │
│                                              │              │
│                                              ▼              │
│                                    ┌─────────────────┐      │
│                                    │ See restaurants │      │
│                                    │ BEFORE login    │      │
│                                    └────────┬────────┘      │
│                                             │               │
│                            ┌────────────────┼────────────┐  │
│                            ▼                ▼            ▼  │
│                     [Favorite]        [Review]     [Share]  │
│                            │                │            │  │
│                            └───────► [Login Required] ◄─┘  │
│                                             │               │
│                                             ▼               │
│                                    [Quick Auth Modal]       │
│                                             │               │
│                                             ▼               │
│                                    [Continue Action]        │
│                                                             │
└─────────────────────────────────────────────────────────────┘
```

### Key Changes

#### 1. Lazy Authentication
- Allow browsing restaurants WITHOUT login
- Prompt login only for: Favorites, Reviews, Submissions
- Use modal sheet instead of full-screen redirect

```dart
// Before: Full redirect
if (!session.isLoggedIn) {
  context.go('/login');
  return;
}

// After: Modal with return
if (!session.isLoggedIn) {
  final authenticated = await showAuthSheet(context);
  if (!authenticated) return;
  // Continue with action
}
```

#### 2. Unified Discovery Screen
Replace separate Map/List screens with a single unified screen:

```
┌──────────────────────────────────────┐
│ [Search Bar]                    [≡]  │
├──────────────────────────────────────┤
│                                      │
│         [Map View - 40%]             │
│                                      │
├──────────────────────────────────────┤
│ ▲ Drag to expand                     │
├──────────────────────────────────────┤
│ ┌────┐ ┌────┐ ┌────┐ ┌────┐         │
│ │Near│ │Open│ │$$$ │ │More│         │
│ └────┘ └────┘ └────┘ └────┘         │
├──────────────────────────────────────┤
│ [Restaurant Card 1]              ❤  │
│ [Restaurant Card 2]              ❤  │
│ [Restaurant Card 3]              ❤  │
│           ...                        │
└──────────────────────────────────────┘
```

Benefits:
- Map provides context while scrolling list
- Single entry point reduces decision fatigue
- Draggable sheet for power users who want full map

#### 3. Reduced Onboarding
- 4 pages → 3 pages (combine similar concepts)
- Add "Skip" button visible on every page
- Navigate directly to Home, not back to Splash

#### 4. Quick Actions Bar
Add floating action buttons on detail screen:

```
┌──────────────────────────────────────┐
│                              [❤][↗]  │  ← FAB cluster
│  Restaurant Name                     │
│  ★★★★☆ 4.2 • Filipino • $$ • 500m   │
│  ────────────────────────────────────│
│  [Get Directions]  [Call]  [Share]   │
└──────────────────────────────────────┘
```

---

## Part 2: Design System Improvements

### Current Issues

| Category | Problem | Files Affected |
|----------|---------|----------------|
| Spacing | No tokens, arbitrary values (12,16,20,24,32) | All screens |
| Buttons | Theme overridden with inline styleFrom() | 15+ files |
| Colors | Status colors use inconsistent opacity | 8+ files |
| Touch targets | 22px icons too small (need 44px+) | favorite_button.dart |
| Typography | Bold applied ad-hoc via copyWith() | Most screens |

### Proposed Design Tokens

#### 1. Spacing Scale (8px base)

Create `lib/core/constants/app_spacing.dart`:

```dart
abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
  static const double xxl = 48;

  static const EdgeInsets screenPadding = EdgeInsets.all(md);
  static const EdgeInsets cardPadding = EdgeInsets.all(md);
  static const EdgeInsets listItemPadding = EdgeInsets.symmetric(
    horizontal: md,
    vertical: sm,
  );

  static const double cardGap = sm;
  static const double sectionGap = lg;
}
```

#### 2. Button System

Create `lib/widgets/common/app_button.dart`:

```dart
enum AppButtonVariant { primary, secondary, text, danger }
enum AppButtonSize { small, medium, large }

class AppButton extends StatelessWidget {
  const AppButton({
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.size = AppButtonSize.medium,
    this.icon,
    this.isLoading = false,
    this.fullWidth = false,
  });

  // Enforces consistent height, padding, typography
}
```

#### 3. Status Color Tokens

Extend `app_colors.dart`:

```dart
abstract final class AppColors {
  // Existing...

  // Status with semantic opacity
  static Color openNowBackground = openNow.withOpacity(0.12);
  static Color closedBackground = closed.withOpacity(0.12);
  static Color warningBackground = Colors.orange.withOpacity(0.12);
  static Color errorBackground = error.withOpacity(0.12);

  // Performance thresholds
  static const Color performanceGood = Color(0xFF4CAF50);
  static const Color performanceWarning = Color(0xFFFFA726);
  static const Color performancePoor = Color(0xFFEF5350);
}
```

#### 4. Typography Enhancement

Update `app_theme.dart` to include bold variants:

```dart
textTheme: TextTheme(
  headlineLarge: GoogleFonts.inter(
    fontSize: 32,
    fontWeight: FontWeight.bold,  // Built-in bold
    height: 1.2,
  ),
  headlineMedium: GoogleFonts.inter(
    fontSize: 24,
    fontWeight: FontWeight.bold,
    height: 1.3,
  ),
  // ... no more .copyWith(fontWeight: FontWeight.bold)
),
```

#### 5. Touch Target Standards

```dart
abstract final class AppInteraction {
  static const double minTouchTarget = 48;
  static const double iconButtonSize = 44;
  static const double smallIconButtonSize = 36; // Minimum acceptable
}
```

---

## Part 3: Architecture Improvements

### Priority Refactoring

#### 1. Extract RestaurantListScreen Logic (Critical)

Current: 1200+ line "God Widget"
Proposed: Split into:

```
lib/features/restaurants/
├── restaurant_list_screen.dart          # UI only (~300 lines)
├── controllers/
│   └── restaurant_list_controller.dart  # StateNotifier (~400 lines)
├── widgets/
│   ├── restaurant_list_header.dart
│   ├── restaurant_section.dart          # Near You, Hidden Spots, etc.
│   └── recommendation_engine_widget.dart
└── models/
    └── restaurant_list_state.dart       # Immutable state
```

#### 2. Unify Caching Strategy

Current: Dual cache (SharedPreferences + Hive)
Proposed: Single Hive-based cache

```dart
// Remove JSON cache from RestaurantRepository
// Use existing RestaurantCacheRepository for all caching

class RestaurantRepository {
  RestaurantRepository({
    required this.client,
    required this.cacheRepository,  // Inject Hive cache
  });

  Future<List<Restaurant>> getAllRestaurants() async {
    // Try cache first
    final cached = await cacheRepository.getCachedRestaurants();
    if (cached != null && !cacheRepository.isExpired()) {
      PerformanceTracker.instance.trackCacheHit('restaurants');
      return cached;
    }

    // Fetch from network
    PerformanceTracker.instance.trackCacheMiss('restaurants');
    final restaurants = await _fetchFromNetwork();
    await cacheRepository.cacheRestaurants(restaurants);
    return restaurants;
  }
}
```

#### 3. Implement Result Pattern

Current: Silent failures with debugPrint
Proposed: Proper Result<T> returns

```dart
// Before
Future<List<Restaurant>> getRestaurants() async {
  try {
    return await client.from('restaurants').select();
  } catch (e) {
    debugPrint('Error: $e');
    return [];  // Silent failure - UI can't distinguish
  }
}

// After
Future<Result<List<Restaurant>>> getRestaurants() async {
  try {
    final data = await client.from('restaurants').select();
    return Success(data.map(Restaurant.fromMap).toList());
  } on SocketException {
    return Failure(NetworkError.noConnection());
  } on PostgrestException catch (e) {
    return Failure(ServerError(e.message));
  }
}
```

#### 4. Move Feature Providers

Current: All providers in `lib/providers/`
Proposed: Co-locate with features

```
lib/features/reviews/
├── reviews_screen.dart
├── widgets/
├── providers/
│   └── review_providers.dart  # Moved here
└── models/
    └── review.dart            # Moved here

lib/features/favorites/
├── favorites_screen.dart
├── providers/
│   └── favorites_providers.dart  # Moved here
└── services/
    └── favorites_service.dart    # Moved here
```

---

## Implementation Roadmap

### Phase 1: Quick Wins (1-2 days)
- [ ] Create `app_spacing.dart` with spacing tokens
- [ ] Create `AppButton` widget
- [ ] Increase touch targets on FavoriteButton
- [ ] Remove hardcoded colors in MainMenuScreen

### Phase 2: Design System (3-5 days)
- [ ] Update all screens to use spacing tokens
- [ ] Replace inline button styles with AppButton
- [ ] Add bold variants to theme typography
- [ ] Create AppCard component

### Phase 3: User Flow (5-7 days)
- [ ] Implement lazy authentication with AuthSheet
- [ ] Reduce onboarding to 3 pages
- [ ] Add Quick Actions FAB to detail screen
- [ ] Create unified Discovery screen (experimental)

### Phase 4: Architecture (7-10 days)
- [ ] Extract RestaurantListController
- [ ] Unify caching with Hive
- [ ] Implement Result pattern in repositories
- [ ] Move feature providers to feature folders

---

## Metrics for Success

| Metric | Current | Target |
|--------|---------|--------|
| Clicks to first restaurant (new user) | 10+ | 4-5 |
| Hardcoded style values | 50+ | <10 |
| RestaurantListScreen lines | 1200+ | <400 |
| Test coverage | ~30% | >60% |
| Accessibility touch targets | 22px | 44px+ |

---

## Appendix: File Hotspots

Files requiring immediate attention:

1. `lib/features/restaurants/restaurant_list_screen.dart` - God Widget
2. `lib/features/home/main_menu_screen.dart` - Hardcoded styles
3. `lib/data/repositories/restaurant_repository.dart` - Dual cache
4. `lib/widgets/common/favorite_button.dart` - Small touch target
5. `lib/providers/` - Feature providers should move
