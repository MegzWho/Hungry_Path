import 'package:hungry_path/core/utils/cuisine_utils.dart';
import 'package:hungry_path/data/models/restaurant.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const int _maxFavoriteCuisines = 5;

class UserPreferenceService {
  UserPreferenceService({required SupabaseClient? client}) : _client = client;

  final SupabaseClient? _client;

  Future<void> recordRestaurantView(Restaurant restaurant) async {
    if (_client == null) return;
    final user = _client.auth.currentUser;
    if (user == null) return;

    final canonical = CuisineUtils.canonicalize(restaurant.cuisine, fallback: '');
    if (canonical.isEmpty || canonical.toLowerCase() == 'unknown') {
      return;
    }
    final cuisine = canonical.toLowerCase();

    final data = await _client
        .from('user_profiles')
        .select('favorite_cuisines, recent_cuisines')
        .eq('id', user.id)
        .maybeSingle();

    final recent = (data?['recent_cuisines'] as List<dynamic>? ?? [])
        .map((value) => value.toString().toLowerCase())
        .toList();

    recent.removeWhere((item) => item == cuisine);
    recent.insert(0, cuisine);
    if (recent.length > 20) {
      recent.removeRange(20, recent.length);
    }

    final counts = <String, int>{};
    for (final item in recent) {
      counts[item] = (counts[item] ?? 0) + 1;
    }
    final favorites = counts.entries.toList()
      ..sort((a, b) {
        final cmp = b.value.compareTo(a.value);
        if (cmp != 0) return cmp;
        return recent.indexOf(a.key).compareTo(recent.indexOf(b.key));
      });

    final favoriteList =
        favorites.take(_maxFavoriteCuisines).map((entry) => entry.key).toList();

    await _client.from('user_profiles').update({
      'recent_cuisines': recent,
      'favorite_cuisines': favoriteList,
    }).eq('id', user.id);
  }

  Future<void> saveFavoriteCuisines(List<String> cuisines) async {
    if (_client == null) return;
    final user = _client.auth.currentUser;
    if (user == null) return;

    final normalized = cuisines
        .map((value) => CuisineUtils.canonicalize(value, fallback: ''))
        .map((value) => value.trim())
        .where((value) => value.isNotEmpty)
        .toSet()
        .toList();

    await _client.from('user_profiles').update({
      'favorite_cuisines': normalized,
    }).eq('id', user.id);
  }

  Future<void> updateFilterPreferences({
    required int? maxDistanceMeters,
    required bool openNow,
    required bool hiddenOnly,
  }) async {
    if (_client == null) return;
    final user = _client.auth.currentUser;
    if (user == null) return;

    await _client.from('user_profiles').update({
      'preferred_distance_meters': maxDistanceMeters,
      'pref_open_now': openNow,
      'pref_hidden_only': hiddenOnly,
    }).eq('id', user.id);
  }
}
