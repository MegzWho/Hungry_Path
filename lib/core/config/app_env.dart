import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class AppEnv {
  AppEnv._();

  static final Map<String, String> _values = {};
  static const String _envAssetPath = 'assets/env/.env';

  static const String _supabaseUrlFallback = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://knnplfowiajyqtltuffj.supabase.co',
  );

  static const String _supabaseAnonKeyFallback = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImtubnBsZm93aWFqeXF0bHR1ZmZqIiwicm9sZSI6ImFub24iLCJpYXQiOjE3Njk0MTQwNjAsImV4cCI6MjA4NDk5MDA2MH0.DIxMw2HUVw2Zg4SSjH5tr7boe5JilTv5POSqgcEv2hA',
  );

  static const String _mapsApiKeyFallback = String.fromEnvironment(
    'MAPS_API_KEY',
    defaultValue: 'AIzaSyADi6ImvZLLbgHd6Z0b5e0nTy3v3U_gTXQ',
  );

  static Future<void> init() async {
    await _loadFromAsset(_envAssetPath);
    if (!kIsWeb) {
      await _loadFromFile('.env');
    }
  }

  static Future<void> _loadFromAsset(String path) async {
    try {
      final contents = await rootBundle.loadString(path);
      _parseLines(contents.split('\n'));
    } on FlutterError {
      // Asset not available.
    } catch (_) {}
  }

  static Future<void> _loadFromFile(String path) async {
    try {
      final file = File(path);
      if (!await file.exists()) return;
      final lines = await file.readAsLines();
      _parseLines(lines);
    } catch (_) {}
  }

  static void _parseLines(Iterable<String> lines) {
    for (final rawLine in lines) {
      final line = rawLine.trim();
      if (line.isEmpty || line.startsWith('#')) continue;
      final separatorIndex = line.indexOf('=');
      if (separatorIndex <= 0) continue;
      final key = line.substring(0, separatorIndex).trim();
      var value = line.substring(separatorIndex + 1).trim();
      if (value.length >= 2) {
        if ((value.startsWith('"') && value.endsWith('"')) ||
            (value.startsWith("'") && value.endsWith("'"))) {
          value = value.substring(1, value.length - 1);
        }
      }
      _values[key] = value;
    }
  }

  static String get(String key) => _values[key] ?? '';

  static String get mapsApiKey => _values['MAPS_API_KEY'] ?? _mapsApiKeyFallback;
  static String get supabaseUrl => _values['SUPABASE_URL'] ?? _supabaseUrlFallback;
  static String get supabaseAnonKey =>
      _values['SUPABASE_ANON_KEY'] ?? _supabaseAnonKeyFallback;
}
