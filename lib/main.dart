import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hungry_path/app.dart';
import 'package:hungry_path/core/analytics/analytics_service.dart';
import 'package:hungry_path/core/analytics/performance_event.dart';
import 'package:hungry_path/core/analytics/performance_tracker.dart';
import 'package:hungry_path/core/config/app_env.dart';
import 'package:hungry_path/data/local/hive_service.dart';
import 'package:hungry_path/services/map_tile_cache_service.dart';
import 'package:hungry_path/services/supabase_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    final startupTimer = Stopwatch()..start();

    // 1. Initialize Environment
    await AppEnv.init();
    
    // 2. Initialize Supabase
    await SupabaseService.init();
    final supabaseOk = SupabaseService.isInitialized;

    // 3. Initialize local services (Wrap in sub-try to continue if storage fails)
    try {
      await HiveService.init();
      await MapTileCacheService.init();
    } catch (e) {
      debugPrint('Local services init failed: $e');
    }

    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);

    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.white,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
    );

    AnalyticsService.instance.startSession();
    startupTimer.stop();
    
    await PerformanceTracker.instance.track(
      PerformanceEventType.appStartup,
      startupTimer.elapsedMilliseconds,
      metadata: {'cold_start': true, 'supabase_ok': supabaseOk},
    );

    runApp(
      ProviderScope(
        child: supabaseOk 
          ? const HungryPathApp()
          : const _StartupErrorApp(
              title: 'Connection Error',
              message: 'The app could not connect to Supabase. Check your internet or API keys.',
            ),
      ),
    );
  } catch (error) {
    debugPrint('CRITICAL STARTUP ERROR: $error');
    runApp(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: _StartupErrorApp(
          title: 'Startup Failed',
          message: 'An error occurred during initialization: $error',
        ),
      ),
    );
  }
}

class _StartupErrorApp extends StatelessWidget {
  final String title;
  final String message;

  const _StartupErrorApp({required this.title, required this.message});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 80, color: Colors.red),
              const SizedBox(height: 24),
              Text(
                title,
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.black54),
              ),
              const SizedBox(height: 32),
              ElevatedButton(
                onPressed: () => SystemNavigator.pop(),
                child: const Text('Close App'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
