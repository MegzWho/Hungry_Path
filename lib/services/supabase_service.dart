import 'package:flutter/foundation.dart';
import 'package:hungry_path/core/config/app_env.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Supabase backend service for authentication and database access.
///
/// This singleton service manages the Supabase client connection
/// for the HungryPath Flutter application.
class SupabaseService {
  SupabaseService._();

  static bool _initialized = false;

  /// Returns whether the Supabase client has been successfully initialized.
  static bool get isInitialized => _initialized;

  /// Returns the Supabase client instance.
  ///
  /// Throws if accessed before [init] is called.
  static SupabaseClient get client => Supabase.instance.client;

  /// Initializes the Supabase client with credentials from environment.
  ///
  /// This must be called during app startup before accessing [client].
  /// If credentials are missing, initialization is skipped silently.
  static Future<void> init() async {
    final url = AppEnv.supabaseUrl;
    final anonKey = AppEnv.supabaseAnonKey;

    if (url.isEmpty || anonKey.isEmpty) {
      debugPrint('SupabaseService.init: Missing URL or anonKey, skipping initialization');
      return;
    }

    try {
      await Supabase.initialize(
        url: url,
        anonKey: anonKey,
      );
      _initialized = true;
      debugPrint('SupabaseService.init: Supabase initialized successfully');
    } on Exception catch (error, stackTrace) {
      debugPrint('SupabaseService.init failed: $error');
      debugPrint('Stack trace: $stackTrace');
      _initialized = false;
    }
  }
}
