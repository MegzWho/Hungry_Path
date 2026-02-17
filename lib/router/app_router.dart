import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hungry_path/core/animations/app_animations.dart';
import 'package:hungry_path/features/admin/admin_dashboard_screen.dart';
import 'package:hungry_path/features/admin/metrics_dashboard_screen.dart';
import 'package:hungry_path/features/auth/admin_login_screen.dart';
import 'package:hungry_path/features/auth/login_screen.dart';
import 'package:hungry_path/features/auth/signup_screen.dart';
import 'package:hungry_path/features/evaluation/quality_survey_screen.dart';
import 'package:hungry_path/features/favorites/favorites_screen.dart';
import 'package:hungry_path/features/home/main_menu_screen.dart';
import 'package:hungry_path/features/map/map_screen.dart';
import 'package:hungry_path/features/onboarding/onboarding_screen.dart';
import 'package:hungry_path/features/preferences/preferences_screen.dart';
import 'package:hungry_path/features/privacy/privacy_policy_screen.dart';
import 'package:hungry_path/features/restaurants/photo_viewer_screen.dart';
import 'package:hungry_path/features/restaurants/restaurant_detail_screen.dart';
import 'package:hungry_path/features/restaurants/restaurant_list_screen.dart';
import 'package:hungry_path/features/reviews/reviews_screen.dart';
import 'package:hungry_path/features/splash/splash_screen.dart';
import 'package:hungry_path/providers/providers.dart';

/// Custom page transition with fade and slide animation.
CustomTransitionPage<T> _buildPageTransition<T>({
  required Widget child,
  required GoRouterState state,
  bool fadeOnly = false,
}) =>
    CustomTransitionPage<T>(
      key: state.pageKey,
      child: child,
      reverseTransitionDuration: AppDurations.fast,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final curvedAnimation = CurvedAnimation(
          parent: animation,
          curve: AppCurves.enter,
          reverseCurve: AppCurves.exit,
        );

        if (fadeOnly) {
          return FadeTransition(opacity: curvedAnimation, child: child);
        }

        return FadeTransition(
          opacity: curvedAnimation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0.05, 0),
              end: Offset.zero,
            ).animate(curvedAnimation),
            child: child,
          ),
        );
      },
    );

/// App router configuration matching Android activity flow
/// activitySplash -> Login/MainMenu -> Map/RestaurantList -> RestaurantDetail
final routerProvider = Provider<GoRouter>((ref) => GoRouter(
    initialLocation: '/',
    debugLogDiagnostics: true,
    redirect: (context, state) {
      final isAuthRoute = state.matchedLocation == '/login' ||
          state.matchedLocation == '/signup' ||
          state.matchedLocation == '/admin-login';
      final isSplash = state.matchedLocation == '/';

      // Always allow navigation to auth routes and splash
      if (isAuthRoute || isSplash) {
        return null;
      }

      // Read session state (don't watch - causes infinite rebuilds on web)
      final session = ref.read(sessionProvider);

      // Wait for session initialization before protecting routes
      if (!session.isInitialized) {
        return null;
      }

      // If not logged in and trying to access protected route
      if (!session.isLoggedIn) {
        return '/login';
      }

      return null;
    },
    routes: [
      // Splash Screen (Launcher)
      GoRoute(
        path: '/',
        name: 'splash',
        builder: (context, state) => const SplashScreen(),
      ),

      // Login Screen
      GoRoute(
        path: '/login',
        name: 'login',
        builder: (context, state) => const LoginScreen(),
      ),

      // Admin Login Screen (Hidden)
      GoRoute(
        path: '/admin-login',
        name: 'adminLogin',
        builder: (context, state) => const AdminLoginScreen(),
      ),

      // Signup Screen
      GoRoute(
        path: '/signup',
        name: 'signup',
        builder: (context, state) => const SignupScreen(),
      ),

      // Main Menu (Home)
      GoRoute(
        path: '/home',
        name: 'home',
        pageBuilder: (context, state) => _buildPageTransition(
          state: state,
          fadeOnly: true,
          child: const MainMenuScreen(),
        ),
      ),

      // Map Screen
      GoRoute(
        path: '/map',
        name: 'map',
        pageBuilder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          return _buildPageTransition(
            state: state,
            child: MapScreen(
              focusLat: extra?['lat'] as double?,
              focusLng: extra?['lng'] as double?,
              focusName: extra?['name'] as String?,
            ),
          );
        },
      ),

      // Restaurant List Screen
      GoRoute(
        path: '/restaurants',
        name: 'restaurants',
        pageBuilder: (context, state) => _buildPageTransition(
          state: state,
          child: const RestaurantListScreen(),
        ),
      ),

      // Restaurant Detail Screen
      GoRoute(
        path: '/restaurant/:id',
        name: 'restaurantDetail',
        pageBuilder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
          return _buildPageTransition(
            state: state,
            child: RestaurantDetailScreen(restaurantId: id),
          );
        },
      ),

      // Admin Dashboard
      GoRoute(
        path: '/admin',
        name: 'admin',
        builder: (context, state) => const AdminDashboardScreen(),
      ),

      // Preferences
      GoRoute(
        path: '/preferences',
        name: 'preferences',
        builder: (context, state) => const PreferencesScreen(),
      ),

      // Privacy Policy
      GoRoute(
        path: '/privacy',
        name: 'privacy',
        builder: (context, state) => const PrivacyPolicyScreen(),
      ),

      // Metrics Dashboard (for thesis data)
      GoRoute(
        path: '/metrics',
        name: 'metrics',
        builder: (context, state) => const MetricsDashboardScreen(),
      ),

      // Favorites Screen
      GoRoute(
        path: '/favorites',
        name: 'favorites',
        pageBuilder: (context, state) => _buildPageTransition(
          state: state,
          child: const FavoritesScreen(),
        ),
      ),

      // Onboarding Screen
      GoRoute(
        path: '/onboarding',
        name: 'onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),

      // Photo Viewer Screen
      GoRoute(
        path: '/photos',
        name: 'photos',
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          return PhotoViewerScreen(
            photoUrls: (extra?['urls'] as List<String>?) ?? [],
            initialIndex: (extra?['index'] as int?) ?? 0,
            restaurantName: extra?['name'] as String?,
          );
        },
      ),

      // Reviews Screen
      GoRoute(
        path: '/reviews/:restaurantId',
        name: 'reviews',
        pageBuilder: (context, state) {
          final restaurantId =
              int.tryParse(state.pathParameters['restaurantId'] ?? '') ?? 0;
          final name = state.uri.queryParameters['name'] ?? 'Restaurant';
          return _buildPageTransition(
            state: state,
            child: ReviewsScreen(
              restaurantId: restaurantId,
              restaurantName: name,
            ),
          );
        },
      ),

      // ISO/IEC 25010 Quality Survey (Thesis Evaluation)
      GoRoute(
        path: '/survey',
        name: 'survey',
        pageBuilder: (context, state) => _buildPageTransition(
          state: state,
          child: const QualitySurveyScreen(),
        ),
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 64, color: Colors.red),
            const SizedBox(height: 16),
            Text(
              'Page not found',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text('Path: ${state.matchedLocation}'),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () => context.go('/'),
              child: const Text('Go Home'),
            ),
          ],
        ),
      ),
    ),
  ),);
