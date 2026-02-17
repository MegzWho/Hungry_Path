import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:hungry_path/data/models/restaurant.dart';
import 'package:hungry_path/data/models/restaurant_submission.dart';
import 'package:hungry_path/providers/service_providers.dart';

final adminSubmissionLimitProvider = StateProvider<int>((ref) => 50);

final adminRestaurantsProvider = FutureProvider<List<Restaurant>>((ref) async {
  final client = ref.watch(supabaseClientProvider);
  if (client == null) {
    return [];
  }

  final data = await client.from('restaurants').select().order('name');
  final rows = (data as List<dynamic>).cast<Map<String, dynamic>>();

  return rows.map((row) => Restaurant(
      id: row['id'] as int,
      name: row['name'] as String? ?? '',
      address: row['address'] as String? ?? '',
      latitude: (row['latitude'] as num?)?.toDouble() ?? 0,
      longitude: (row['longitude'] as num?)?.toDouble() ?? 0,
      cuisine: row['cuisine'] as String? ?? '',
      phone: row['phone'] as String? ?? '',
      openTime: row['open_time'] as String? ?? '',
      closeTime: row['close_time'] as String? ?? '',
      openingHours: row['opening_hours'] as String?,
      services: (row['services'] as List<dynamic>? ?? [])
          .map((value) => value.toString())
          .toList(),
      priceLevel: (row['price_level'] as num?)?.toInt(),
    ),).toList();
});

final adminSubmissionsProvider =
    FutureProvider<List<RestaurantSubmission>>((ref) async {
  final client = ref.watch(supabaseClientProvider);
  if (client == null) {
    return [];
  }
  final limit = ref.watch(adminSubmissionLimitProvider);

  final data = await client
      .from('restaurant_submissions')
      .select()
      .order('created_at', ascending: false)
      .limit(limit);
  final rows = (data as List<dynamic>).cast<Map<String, dynamic>>();
  return rows.map(RestaurantSubmission.fromMap).toList();
});
