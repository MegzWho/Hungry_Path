import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hungry_path/core/constants/app_strings.dart';
import 'package:hungry_path/core/constants/app_theme.dart';
import 'package:hungry_path/router/app_router.dart';

/// Root application widget for HungryPath
/// Configures theme, routing, and app-wide settings
class HungryPathApp extends ConsumerWidget {
  const HungryPathApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      // App Info
      title: AppStrings.appName,
      debugShowCheckedModeBanner: false,

      // Theme
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,

      // Routing
      routerConfig: router,

      // Builder for global overlays
      builder: (context, child) => MediaQuery(
          // Prevent text scaling from breaking layouts
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(
              MediaQuery.of(context).textScaler.scale(1).clamp(0.8, 1.2),
            ),
          ),
          child: child ?? const SizedBox.shrink(),
        ),
    );
  }
}
