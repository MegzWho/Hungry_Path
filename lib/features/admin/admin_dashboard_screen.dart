import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import 'package:hungry_path/core/config/app_env.dart';
import 'package:hungry_path/core/constants/app_colors.dart';
import 'package:hungry_path/core/constants/app_spacing.dart';
import 'package:hungry_path/core/constants/geo_bounds.dart';
import 'package:hungry_path/core/utils/cuisine_utils.dart';
import 'package:hungry_path/core/utils/data_verification.dart' hide GeoBounds;
import 'package:hungry_path/data/models/restaurant.dart';
import 'package:hungry_path/data/models/restaurant_submission.dart';
import 'package:hungry_path/providers/providers.dart';
import 'package:hungry_path/services/places_service.dart';
import 'package:hungry_path/widgets/common/app_card.dart';
import 'package:hungry_path/widgets/common/app_text_field.dart';

enum _SubmissionFilter { all, pending, needsDetails }

class AdminDashboardScreen extends ConsumerStatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  ConsumerState<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends ConsumerState<AdminDashboardScreen> {
  bool _isMutating = false;
  _SubmissionFilter _submissionFilter = _SubmissionFilter.all;
  final Dio _dio = Dio();
  final PlacesApi _placesApi = PlacesApi();
  static const double _duplicateDistanceMeters = 150;

  Future<void> _openRestaurantForm({Restaurant? restaurant}) async {
    final client = ref.read(supabaseClientProvider);
    final session = ref.read(sessionProvider);
    if (client == null || !session.isLoggedIn) {
      _showMessage('Login required.');
      return;
    }

    final result = await showDialog<_RestaurantFormResult>(
      context: context,
      builder: (context) => _RestaurantFormDialog(restaurant: restaurant),
    );

    if (result == null) return;

    setState(() => _isMutating = true);
    try {
      final payload = result.toPayload();
      if (restaurant == null) {
        await client.from('restaurants').insert(payload);
      } else {
        await client.from('restaurants').update(payload).eq('id', restaurant.id);
      }
      ref.invalidate(adminRestaurantsProvider);
      _showMessage(restaurant == null ? 'Restaurant created.' : 'Restaurant updated.');
    } on Exception catch (error) {
      _showMessage('Save failed: $error');
    } finally {
      if (mounted) {
        setState(() => _isMutating = false);
      }
    }
  }

  Map<String, dynamic> _buildSubmissionPayload(RestaurantSubmission submission) => {
      'restaurant_id': submission.restaurantId,
      'name': submission.name,
      'address': submission.address,
      'latitude': submission.latitude,
      'longitude': submission.longitude,
      'cuisine': CuisineUtils.canonicalize(submission.cuisine),
      'phone': submission.phone,
      'open_time': submission.openTime,
      'close_time': submission.closeTime,
      'opening_hours': submission.openingHours,
      'services': submission.services,
      'price_level': submission.priceLevel,
      'google_place_id': submission.googlePlaceId,
      'submission_type': submission.submissionType,
    };

  Future<Map<String, dynamic>?> _fetchOsmPrefill(RestaurantSubmission submission) async {
    final placeId = submission.googlePlaceId ?? '';
    if (placeId.isEmpty) return null;

    try {
      final details = await _placesApi.fetchOsmDetails(placeId);
      if (details == null) return null;

      return {
        'name': details.name,
        'address': details.address,
        'latitude': details.latitude,
        'longitude': details.longitude,
        'cuisine': details.cuisine,
        'phone': details.phone,
        'opening_hours': details.openingHours,
      };
    } on Exception {
      return null;
    }
  }

  String _normalizeName(String name) {
    final normalized = name.toLowerCase().replaceAll(RegExp('[^a-z0-9 ]'), ' ');
    return normalized.replaceAll(RegExp(r'\\s+'), ' ').trim();
  }

  bool _isSimilarName(String a, String b) {
    if (a.isEmpty || b.isEmpty) return false;
    if (a == b) return true;
    return a.contains(b) || b.contains(a);
  }

  Future<Map<String, dynamic>?> _findDuplicateRestaurant(
    Map<String, dynamic> payload,
  ) async {
    final client = ref.read(supabaseClientProvider);
    if (client == null) return null;

    final placeId = (payload['google_place_id'] ?? '').toString();
    if (placeId.isNotEmpty) {
      final existing = await client
          .from('restaurants')
          .select(
            'id,name,address,latitude,longitude,phone,cuisine,open_time,close_time,opening_hours,services,price_level,google_place_id',
          )
          .eq('google_place_id', placeId)
          .maybeSingle();
      if (existing != null) {
        return existing;
      }
    }

    final name = (payload['name'] ?? '').toString().trim();
    final lat = payload['latitude'] as num?;
    final lng = payload['longitude'] as num?;
    if (name.isEmpty || lat == null || lng == null) return null;

    final candidates = await client
        .from('restaurants')
        .select(
          'id,name,address,latitude,longitude,phone,cuisine,open_time,close_time,opening_hours,services,price_level,google_place_id',
        )
        .ilike('name', '%$name%')
        .limit(12);

    final normalized = _normalizeName(name);
    for (final row in (candidates as List<dynamic>)) {
      final candidate = row as Map<String, dynamic>;
      final candidateName = _normalizeName(candidate['name'] as String? ?? '');
      if (!_isSimilarName(normalized, candidateName)) {
        continue;
      }
      final cLat = (candidate['latitude'] as num?)?.toDouble();
      final cLng = (candidate['longitude'] as num?)?.toDouble();
      if (cLat == null || cLng == null) continue;
      final distance = Geolocator.distanceBetween(
        lat.toDouble(),
        lng.toDouble(),
        cLat,
        cLng,
      );
      if (distance <= _duplicateDistanceMeters) {
        return candidate;
      }
    }

    return null;
  }

  Map<String, dynamic> _mergeRestaurantPayload(
    Map<String, dynamic> existing,
    Map<String, dynamic> payload,
  ) {
    String pickString(String key) {
      final incoming = payload[key]?.toString().trim();
      if (incoming != null && incoming.isNotEmpty) {
        return incoming;
      }
      return (existing[key] as String? ?? '').trim();
    }

    return {
      'name': pickString('name'),
      'address': pickString('address'),
      'latitude': (payload['latitude'] ?? existing['latitude']) as num?,
      'longitude': (payload['longitude'] ?? existing['longitude']) as num?,
      'cuisine': pickString('cuisine'),
      'phone': pickString('phone'),
      'open_time': pickString('open_time'),
      'close_time': pickString('close_time'),
      'opening_hours':
          (payload['opening_hours'] ?? existing['opening_hours']) as String?,
      'services': payload['services'] ?? existing['services'] ?? <String>[],
      'price_level': payload['price_level'] ?? existing['price_level'],
      'google_place_id':
          payload['google_place_id'] ?? existing['google_place_id'],
      'is_verified': true,
      'is_active': true,
    };
  }

  List<String> _missingNewSubmissionFields(RestaurantSubmission submission) {
    final missing = <String>[];
    if ((submission.name ?? '').trim().isEmpty) missing.add('Name');
    if ((submission.address ?? '').trim().isEmpty) missing.add('Address');
    if ((submission.cuisine ?? '').trim().isEmpty) missing.add('Cuisine');
    if ((submission.phone ?? '').trim().isEmpty) missing.add('Phone');
    final hasOpeningHours = (submission.openingHours ?? '').trim().isNotEmpty;
    if (!hasOpeningHours) {
      if ((submission.openTime ?? '').trim().isEmpty) missing.add('Open time');
      if ((submission.closeTime ?? '').trim().isEmpty) missing.add('Close time');
    }
    if (submission.latitude == null) missing.add('Latitude');
    if (submission.longitude == null) missing.add('Longitude');
    return missing;
  }

  Future<void> _approveSubmissionWithDetails(RestaurantSubmission submission) async {
    if (submission.submissionType != 'new') {
      await _approveSubmission(submission.id, _buildSubmissionPayload(submission));
      return;
    }

    final missing = _missingNewSubmissionFields(submission);
    if (missing.isNotEmpty) {
      final prefill = await _fetchOsmPrefill(submission);
      final result = await showDialog<_SubmissionApprovalResult>(
        context: context,
        builder: (context) => _SubmissionApprovalDialog(
          submission: submission,
          prefill: prefill,
        ),
      );
      if (result == null) {
        _showMessage('Approval cancelled.');
        return;
      }
      await _approveSubmission(submission.id, result.toPayload(submission));
      return;
    }

    await _approveSubmission(submission.id, _buildSubmissionPayload(submission));
  }

  Future<void> _openApprovalDialog(RestaurantSubmission submission) async {
    final prefill = await _fetchOsmPrefill(submission);
    final result = await showDialog<_SubmissionApprovalResult>(
      context: context,
      builder: (context) => _SubmissionApprovalDialog(
        submission: submission,
        prefill: prefill,
      ),
    );
    if (result == null) return;
    await _approveSubmission(submission.id, result.toPayload(submission));
  }

  Future<void> _checkDuplicateAndApprove(RestaurantSubmission submission) async {
    if (submission.submissionType == 'report') {
      _showMessage('Duplicate check not available for reports.');
      return;
    }

    setState(() => _isMutating = true);
    try {
      final payload = _buildSubmissionPayload(submission);
      final duplicate = await _findDuplicateRestaurant(payload);
      if (duplicate == null) {
        _showMessage('No duplicate found.');
        return;
      }
      final duplicateId = (duplicate['id'] as num?)?.toInt();
      if (duplicateId == null) {
        _showMessage('Duplicate is missing an ID.');
        return;
      }

      final distanceMeters = _distanceBetween(
        submission.latitude,
        submission.longitude,
        (duplicate['latitude'] as num?)?.toDouble(),
        (duplicate['longitude'] as num?)?.toDouble(),
      );

      final confirm = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Possible duplicate found'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Restaurant: ${duplicate['name'] ?? 'Unknown'}'),
              if ((duplicate['address'] as String? ?? '').isNotEmpty)
                Text('Address: ${duplicate['address']}'),
              if (distanceMeters != null)
                Text('Distance: ${distanceMeters.toStringAsFixed(0)} m'),
              const SizedBox(height: 8),
              const Text('Link submission to this restaurant?'),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Link & Approve'),
            ),
          ],
        ),
      );

      if (confirm != true) return;

      final merged = _mergeRestaurantPayload(duplicate, payload);
      final mergedPayload = {
        ...payload,
        ...merged,
        'restaurant_id': duplicateId,
      };
      await _approveSubmission(submission.id, mergedPayload);
    } finally {
      if (mounted) {
        setState(() => _isMutating = false);
      }
    }
  }

  double? _distanceBetween(
    double? latA,
    double? lngA,
    double? latB,
    double? lngB,
  ) {
    if (latA == null || lngA == null || latB == null || lngB == null) {
      return null;
    }
    return Geolocator.distanceBetween(latA, lngA, latB, lngB);
  }

  Future<void> _approveSubmission(String submissionId, Map<String, dynamic> payload) async {
    final client = ref.read(supabaseClientProvider);
    final session = ref.read(sessionProvider);
    if (client == null || !session.isLoggedIn) {
      _showMessage('Login required.');
      return;
    }

    setState(() => _isMutating = true);
    try {
      final submissionType = payload['submission_type'] as String? ?? 'new';
      String? reviewNotes;
      final approvalPayload = Map<String, dynamic>.from(payload);

      if (submissionType != 'report' && approvalPayload['restaurant_id'] == null) {
        final duplicate = await _findDuplicateRestaurant(approvalPayload);
        if (duplicate != null) {
          final duplicateId = (duplicate['id'] as num?)?.toInt();
          if (duplicateId == null) {
            throw StateError('Duplicate restaurant missing id.');
          }
          final merged = _mergeRestaurantPayload(duplicate, approvalPayload);
          approvalPayload
            ..addAll(merged)
            ..['restaurant_id'] = duplicateId;
          reviewNotes = 'Linked to existing restaurant #$duplicateId.';
        }
      }

      await client.rpc<void>('approve_submission', params: {
        'p_submission_id': submissionId,
        'p_payload': approvalPayload,
        'p_review_notes': reviewNotes,
        'p_review_source': 'human',
      },);

      ref
        ..invalidate(adminRestaurantsProvider)
        ..invalidate(adminSubmissionsProvider);
      _showMessage('Submission approved.');
    } on Exception catch (error) {
      _showMessage('Approve failed: $error');
    } finally {
      if (mounted) {
        setState(() => _isMutating = false);
      }
    }
  }

  Future<void> _rejectSubmission(String submissionId, String reviewNotes) async {
    final client = ref.read(supabaseClientProvider);
    if (client == null || !ref.read(sessionProvider).isLoggedIn) {
      _showMessage('Login required.');
      return;
    }

    setState(() => _isMutating = true);
    try {
      await client.rpc<void>('reject_submission', params: {
        'p_submission_id': submissionId,
        'p_review_notes': reviewNotes,
        'p_review_source': 'human',
      },);

      ref.invalidate(adminSubmissionsProvider);
      _showMessage('Submission rejected.');
    } on Exception catch (error) {
      _showMessage('Reject failed: $error');
    } finally {
      if (mounted) {
        setState(() => _isMutating = false);
      }
    }
  }

  Future<void> _promptRejectSubmission(RestaurantSubmission submission) async {
    final controller = TextEditingController();
    var showError = false;

    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
              title: const Text('Reject submission'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(submission.name ?? 'Unnamed submission'),
                  const SizedBox(height: 8),
                  TextField(
                    controller: controller,
                    decoration: InputDecoration(
                      labelText: 'Reason for rejection',
                      errorText: showError ? 'Reason required' : null,
                    ),
                    maxLines: 3,
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () {
                    final reason = controller.text.trim();
                    if (reason.isEmpty) {
                      setDialogState(() => showError = true);
                      return;
                    }
                    Navigator.of(dialogContext).pop(reason);
                  },
                  child: const Text('Reject'),
                ),
              ],
            ),
        ),
    );

    if (result == null) return;
    await _rejectSubmission(submission.id, result);
  }

  Future<void> _runAiReview(RestaurantSubmission submission) async {
    final client = ref.read(supabaseClientProvider);
    final session = ref.read(sessionProvider);
    if (client == null || !session.isLoggedIn) {
      _showMessage('Login required.');
      return;
    }

    final accessToken = client.auth.currentSession?.accessToken;
    if (accessToken == null || accessToken.isEmpty) {
      _showMessage('Session expired. Please log in again.');
      return;
    }
    final anonKey = AppEnv.supabaseAnonKey;
    if (anonKey.isEmpty) {
      _showMessage('Supabase config missing. Check .env.');
      return;
    }
    final reviewToken = AppEnv.get('AI_REVIEW_INTERNAL_TOKEN');

    final functionUrl = _buildFunctionUrl();
    if (functionUrl == null) {
      _showMessage('Supabase URL invalid. Check .env.');
      return;
    }
    debugPrint('AI review function URL: $functionUrl');
    debugPrint(
      'AI review token set: ${reviewToken.isNotEmpty}, anon key length: ${anonKey.length}',
    );

    setState(() => _isMutating = true);
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        functionUrl,
        data: {'submission_id': submission.id},
        options: Options(
          validateStatus: (status) => true,
          headers: {
            'Authorization': 'Bearer $accessToken',
            'apikey': anonKey,
            if (reviewToken.isNotEmpty) 'X-Review-Token': reviewToken,
          },
        ),
      );
      final status = response.statusCode ?? 0;
      if (status != 200) {
        _showMessage('AI review failed: $status ${response.data ?? ''}');
      } else {
        ref.invalidate(adminSubmissionsProvider);
        _showMessage('AI review completed.');
      }
    } on Exception catch (error) {
      _showMessage('AI review failed: $error');
    } finally {
      if (mounted) {
        setState(() => _isMutating = false);
      }
    }
  }

  Future<void> _runAiReviewBulk() async {
    final client = ref.read(supabaseClientProvider);
    final session = ref.read(sessionProvider);
    if (client == null || !session.isLoggedIn) {
      _showMessage('Login required.');
      return;
    }

    final accessToken = client.auth.currentSession?.accessToken;
    if (accessToken == null || accessToken.isEmpty) {
      _showMessage('Session expired. Please log in again.');
      return;
    }
    final anonKey = AppEnv.supabaseAnonKey;
    if (anonKey.isEmpty) {
      _showMessage('Supabase config missing. Check .env.');
      return;
    }
    final reviewToken = AppEnv.get('AI_REVIEW_INTERNAL_TOKEN');

    final functionUrl = _buildFunctionUrl();
    if (functionUrl == null) {
      _showMessage('Supabase URL invalid. Check .env.');
      return;
    }

    setState(() => _isMutating = true);
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        functionUrl,
        data: {'bulk': true, 'limit': 50},
        options: Options(
          validateStatus: (status) => true,
          headers: {
            'Authorization': 'Bearer $accessToken',
            'apikey': anonKey,
            if (reviewToken.isNotEmpty) 'X-Review-Token': reviewToken,
          },
        ),
      );
      final status = response.statusCode ?? 0;
      if (status != 200) {
        _showMessage('AI bulk review failed: $status ${response.data ?? ''}');
      } else {
        ref.invalidate(adminSubmissionsProvider);
        final reason = response.data is Map
            ? (response.data as Map)['reason']?.toString()
            : null;
        _showMessage(reason ?? 'AI bulk review completed.');
      }
    } on Exception catch (error) {
      _showMessage('AI bulk review failed: $error');
    } finally {
      if (mounted) {
        setState(() => _isMutating = false);
      }
    }
  }

  String? _buildFunctionUrl() {
    final supabaseUrl = AppEnv.supabaseUrl;
    if (supabaseUrl.isEmpty) return null;
    final uri = Uri.tryParse(supabaseUrl);
    if (uri == null || uri.host.isEmpty) return null;
    if (uri.host.contains('localhost')) {
      return uri
          .replace(path: '/functions/v1/ai-review-submission')
          .toString();
    }
    final functionHost =
        uri.host.replaceFirst('.supabase.co', '.functions.supabase.co');
    return uri.replace(host: functionHost, path: '/ai-review-submission').toString();
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  List<RestaurantSubmission> _applySubmissionFilter(
    List<RestaurantSubmission> submissions,
  ) {
    switch (_submissionFilter) {
      case _SubmissionFilter.pending:
        return submissions.where((item) => item.status == 'pending').toList();
      case _SubmissionFilter.needsDetails:
        return submissions
            .where((item) => item.status == 'needs_details')
            .toList();
      case _SubmissionFilter.all:
        return submissions;
    }
  }

  Widget _buildSubmissionFilterBar(
    int totalCount,
    int pendingCount,
    int needsDetailsCount,
  ) => SegmentedButton<_SubmissionFilter>(
      segments: [
        ButtonSegment(
          value: _SubmissionFilter.all,
          label: Text('All ($totalCount)'),
        ),
        ButtonSegment(
          value: _SubmissionFilter.pending,
          label: Text('Pending ($pendingCount)'),
        ),
        ButtonSegment(
          value: _SubmissionFilter.needsDetails,
          label: Text('Needs details ($needsDetailsCount)'),
        ),
      ],
      selected: {_submissionFilter},
      onSelectionChanged: (selection) {
        setState(() => _submissionFilter = selection.first);
      },
    );

  @override
  Widget build(BuildContext context) {
    final client = ref.watch(supabaseClientProvider);
    final profile = ref.watch(currentUserProfileProvider);
    final restaurants = ref.watch(adminRestaurantsProvider);
    final submissions = ref.watch(adminSubmissionsProvider);
    final submissionLimit = ref.watch(adminSubmissionLimitProvider);

    if (client == null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Admin Dashboard'),
        ),
        body: const Center(
          child: Text('Supabase is not configured.'),
        ),
      );
    }

    return profile.when(
      data: (user) {
        if (user == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Admin Dashboard')),
            body: const Center(child: Text('Please log in to continue.')),
          );
        }
        if (!user.isAdmin) {
          return Scaffold(
            appBar: AppBar(title: const Text('Admin Dashboard')),
            body: const Center(child: Text('Not authorized.')),
          );
        }

        return DefaultTabController(
          length: 3,
          child: Scaffold(
            appBar: AppBar(
              title: const Text('Admin Dashboard'),
              actions: [
                IconButton(
                  onPressed: _isMutating
                      ? null
                      : () {
                          ref.invalidate(adminRestaurantsProvider);
                          ref.invalidate(adminSubmissionsProvider);
                        },
                  icon: const Icon(Icons.refresh),
                ),
                IconButton(
                  onPressed: _isMutating ? null : _runAiReviewBulk,
                  icon: const Icon(Icons.auto_awesome),
                  tooltip: 'AI review pending submissions',
                ),
              ],
              bottom: const TabBar(
                tabs: [
                  Tab(text: 'Restaurants'),
                  Tab(text: 'Submissions'),
                  Tab(text: 'Verify Data'),
                ],
              ),
            ),
            floatingActionButton: FloatingActionButton(
              onPressed: () {
                if (_isMutating) return;
                _openRestaurantForm();
              },
              child: const Icon(Icons.add),
            ),
            body: TabBarView(
              children: [
                restaurants.when(
                  data: (items) {
                    if (items.isEmpty) {
                      return const Center(child: Text('No restaurants found.'));
                    }
                    return ListView.separated(
                      padding: AppSpacing.screenPadding,
                      itemCount: items.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final restaurant = items[index];
                        return AppCard(
                          elevation: AppCardElevation.low,
                          padding: EdgeInsets.zero,
                          onTap: () {
                            if (_isMutating) return;
                            _openRestaurantForm(restaurant: restaurant);
                          },
                          child: ListTile(
                            title: Text(restaurant.name),
                            subtitle: Text(restaurant.address),
                            trailing: Icon(
                              Icons.chevron_right,
                              color: context.appColors.textSecondary,
                            ),
                          ),
                        );
                      },
                    );
                  },
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (error, _) => Center(child: Text('Error: $error')),
                ),
                submissions.when(
                  data: (items) {
                    if (items.isEmpty) {
                      return const Center(child: Text('No submissions found.'));
                    }

                    final pendingCount =
                        items.where((item) => item.status == 'pending').length;
                    final needsDetailsCount = items
                        .where((item) => item.status == 'needs_details')
                        .length;
                    final filteredItems = _applySubmissionFilter(items);
                    final showLoadMore =
                        filteredItems.isNotEmpty && items.length >= submissionLimit;

                    return RefreshIndicator(
                      onRefresh: () async {
                        ref.invalidate(adminSubmissionsProvider);
                      },
                      child: ListView.separated(
                        padding: AppSpacing.screenPadding,
                        itemCount: filteredItems.isEmpty
                            ? 2
                            : filteredItems.length + 1 + (showLoadMore ? 1 : 0),
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          if (index == 0) {
                            return _buildSubmissionFilterBar(
                              items.length,
                              pendingCount,
                              needsDetailsCount,
                            );
                          }
                          if (filteredItems.isEmpty) {
                            return const Padding(
                              padding: EdgeInsets.only(top: 24),
                              child: Center(
                                child: Text('No submissions for this filter.'),
                              ),
                            );
                          }
                          if (showLoadMore &&
                              index == filteredItems.length + 1) {
                            return Center(
                              child: TextButton.icon(
                                onPressed: _isMutating
                                    ? null
                                    : () {
                                        ref
                                            .read(
                                              adminSubmissionLimitProvider
                                                  .notifier,
                                            )
                                            .state += 50;
                                      },
                                icon: const Icon(Icons.add),
                                label: const Text('Load more'),
                              ),
                            );
                          }
                          final submission = filteredItems[index - 1];
                          final isPending = submission.status == 'pending' ||
                              submission.status == 'needs_details';
                          final missingFields = submission.submissionType == 'new'
                              ? _missingNewSubmissionFields(submission)
                              : <String>[];
                          final approveLabel = missingFields.isNotEmpty
                              ? 'Complete & Approve'
                              : 'Approve';
                          return AppCard(
                            elevation: AppCardElevation.low,
                            padding: const EdgeInsets.all(AppSpacing.sm + AppSpacing.xs),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  submission.name ?? 'Unnamed submission',
                                  style: Theme.of(context).textTheme.titleMedium,
                                ),
                                const SizedBox(height: 4),
                                Text(submission.address ?? 'No address'),
                                const SizedBox(height: 4),
                                Text('Type: ${submission.submissionType}'),
                                const SizedBox(height: 4),
                                Text('Status: ${submission.status}'),
                                if (submission.status == 'needs_details') ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    'Needs details (missing fields).',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(color: Colors.orange),
                                  ),
                                ],
                                if (missingFields.isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    'Missing: ${missingFields.join(', ')}',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(color: Colors.orange),
                                  ),
                                ],
                                if (submission.submitterNotes != null &&
                                    submission.submitterNotes!.isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text('Notes: ${submission.submitterNotes}'),
                                ],
                                if (submission.aiRecommendation != null) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    'AI: ${submission.aiRecommendation} '
                                    '(${submission.aiScore ?? 0})',
                                  ),
                                ],
                                if (submission.aiReason != null &&
                                    submission.aiReason!.isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text('AI reason: ${submission.aiReason}'),
                                ],
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    Expanded(
                                      child: OutlinedButton(
                                        onPressed: _isMutating || !isPending
                                            ? null
                                            : () => _promptRejectSubmission(
                                                  submission,
                                                ),
                                        child: const Text('Reject'),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: ElevatedButton(
                                        onPressed: _isMutating || !isPending
                                            ? null
                                            : () => _approveSubmissionWithDetails(
                                                  submission,
                                                ),
                                        child: Text(approveLabel),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    Expanded(
                                      child: OutlinedButton.icon(
                                        onPressed: _isMutating || !isPending
                                            ? null
                                            : () => _openApprovalDialog(
                                                  submission,
                                                ),
                                        icon: const Icon(Icons.edit_note),
                                        label: const Text('Review details'),
                                      ),
                                    ),
                                    if (submission.submissionType != 'report') ...[
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: OutlinedButton.icon(
                                          onPressed: _isMutating || !isPending
                                              ? null
                                              : () => _checkDuplicateAndApprove(
                                                    submission,
                                                  ),
                                          icon: const Icon(Icons.merge_type),
                                          label: const Text('Check duplicate'),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                const SizedBox(height: 8),
                                SizedBox(
                                  width: double.infinity,
                                  child: OutlinedButton.icon(
                                    onPressed: _isMutating
                                        ? null
                                        : () => _runAiReview(submission),
                                    icon: const Icon(Icons.auto_awesome),
                                    label: const Text('AI Review'),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    );
                  },
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (error, _) => Center(child: Text('Error: $error')),
                ),
                // Data Verification Tab
                _DataVerificationTab(restaurants: restaurants),
              ],
            ),
          ),
        );
      },
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (error, _) => Scaffold(
        appBar: AppBar(title: const Text('Admin Dashboard')),
        body: Center(child: Text('Error: $error')),
      ),
    );
  }
}

class _RestaurantFormDialog extends StatefulWidget {

  const _RestaurantFormDialog({this.restaurant});
  final Restaurant? restaurant;

  @override
  State<_RestaurantFormDialog> createState() => _RestaurantFormDialogState();
}

class _RestaurantFormDialogState extends State<_RestaurantFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _addressController;
  late final TextEditingController _latController;
  late final TextEditingController _lngController;
  late final TextEditingController _cuisineController;
  late final TextEditingController _phoneController;
  late final TextEditingController _openTimeController;
  late final TextEditingController _closeTimeController;
  late final TextEditingController _openingHoursController;
  late final TextEditingController _servicesController;
  late final TextEditingController _priceLevelController;

  @override
  void initState() {
    super.initState();
    final restaurant = widget.restaurant;
    _nameController = TextEditingController(text: restaurant?.name ?? '');
    _addressController = TextEditingController(text: restaurant?.address ?? '');
    _latController =
        TextEditingController(text: restaurant?.latitude.toString() ?? '');
    _lngController =
        TextEditingController(text: restaurant?.longitude.toString() ?? '');
    _cuisineController = TextEditingController(text: restaurant?.cuisine ?? '');
    _phoneController = TextEditingController(text: restaurant?.phone ?? '');
    _openTimeController =
        TextEditingController(text: restaurant?.openTime ?? '');
    _closeTimeController =
        TextEditingController(text: restaurant?.closeTime ?? '');
    _openingHoursController =
        TextEditingController(text: restaurant?.openingHours ?? '');
    _servicesController =
        TextEditingController(text: restaurant?.services.join(', ') ?? '');
    _priceLevelController = TextEditingController(
      text: restaurant?.priceLevel?.toString() ?? '',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    _latController.dispose();
    _lngController.dispose();
    _cuisineController.dispose();
    _phoneController.dispose();
    _openTimeController.dispose();
    _closeTimeController.dispose();
    _openingHoursController.dispose();
    _servicesController.dispose();
    _priceLevelController.dispose();
    super.dispose();
  }

  String? _required(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Required';
    }
    return null;
  }

  String? _requiredTimeField(String? value) {
    if (_openingHoursController.text.trim().isNotEmpty) {
      return null;
    }
    if (value == null || value.trim().isEmpty) {
      return 'Required';
    }
    return null;
  }

  String? _parseDouble(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Required';
    }
    final parsed = double.tryParse(value);
    if (parsed == null) {
      return 'Invalid number';
    }
    return null;
  }

  String? _parsePriceLevel(String? value) {
    if (value == null || value.trim().isEmpty) {
      return null;
    }
    final parsed = int.tryParse(value);
    if (parsed == null || parsed < 1 || parsed > 4) {
      return 'Use 1-4';
    }
    return null;
  }

  void _submit() {
    final isValid = _formKey.currentState?.validate() ?? false;
    if (!isValid) return;

    Navigator.of(context).pop(
      _RestaurantFormResult(
        name: _nameController.text.trim(),
        address: _addressController.text.trim(),
        latitude: double.parse(_latController.text.trim()),
        longitude: double.parse(_lngController.text.trim()),
        cuisine: _cuisineController.text.trim(),
        phone: _phoneController.text.trim(),
        openTime: _openTimeController.text.trim(),
        closeTime: _closeTimeController.text.trim(),
        openingHours: _openingHoursController.text.trim().isEmpty
            ? null
            : _openingHoursController.text.trim(),
        services: _servicesController.text
            .split(',')
            .map((service) => service.trim())
            .where((service) => service.isNotEmpty)
            .toList(),
        priceLevel: _priceLevelController.text.trim().isEmpty
            ? null
            : int.tryParse(_priceLevelController.text.trim()),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
      title: Text(widget.restaurant == null ? 'New Restaurant' : 'Edit Restaurant'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppTextField(
                controller: _nameController,
                label: 'Name',
                validator: _required,
              ),
              AppTextField(
                controller: _addressController,
                label: 'Address',
                validator: _required,
              ),
              AppTextField(
                controller: _latController,
                label: 'Latitude',
                keyboardType: TextInputType.number,
                validator: _parseDouble,
              ),
              AppTextField(
                controller: _lngController,
                label: 'Longitude',
                keyboardType: TextInputType.number,
                validator: _parseDouble,
              ),
              AppTextField(
                controller: _cuisineController,
                label: 'Cuisine',
                validator: _required,
              ),
              AppTextField(
                controller: _phoneController,
                label: 'Phone',
                validator: _required,
              ),
              AppTextField(
                controller: _openTimeController,
                label: 'Open time (HH:mm)',
                validator: _requiredTimeField,
              ),
              AppTextField(
                controller: _closeTimeController,
                label: 'Close time (HH:mm)',
                validator: _requiredTimeField,
              ),
              AppTextField(
                controller: _openingHoursController,
                label: 'Opening hours (optional)',
              ),
              AppTextField(
                controller: _servicesController,
                label: 'Services (comma separated)',
              ),
              AppTextField(
                controller: _priceLevelController,
                label: 'Price level (1-4)',
                keyboardType: TextInputType.number,
                validator: _parsePriceLevel,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _submit,
          child: const Text('Save'),
        ),
      ],
    );
}

class _RestaurantFormResult {

  const _RestaurantFormResult({
    required this.name,
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.cuisine,
    required this.phone,
    required this.openTime,
    required this.closeTime,
    required this.openingHours,
    required this.services,
    required this.priceLevel,
  });
  final String name;
  final String address;
  final double latitude;
  final double longitude;
  final String cuisine;
  final String phone;
  final String openTime;
  final String closeTime;
  final String? openingHours;
  final List<String> services;
  final int? priceLevel;

  Map<String, dynamic> toPayload() => {
      'name': name,
      'address': address,
      'latitude': latitude,
      'longitude': longitude,
      'cuisine': CuisineUtils.canonicalize(cuisine),
      'phone': phone,
      'open_time': openTime,
      'close_time': closeTime,
      'opening_hours': openingHours,
      'services': services,
      'price_level': priceLevel,
      'is_verified': true,
      'is_active': true,
    };
}

class _SubmissionApprovalDialog extends StatefulWidget {

  const _SubmissionApprovalDialog({
    required this.submission,
    this.prefill,
  });
  final RestaurantSubmission submission;
  final Map<String, dynamic>? prefill;

  @override
  State<_SubmissionApprovalDialog> createState() => _SubmissionApprovalDialogState();
}

class _SubmissionApprovalDialogState extends State<_SubmissionApprovalDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _addressController;
  late final TextEditingController _latController;
  late final TextEditingController _lngController;
  late final TextEditingController _cuisineController;
  late final TextEditingController _phoneController;
  late final TextEditingController _openTimeController;
  late final TextEditingController _closeTimeController;
  late final TextEditingController _openingHoursController;
  late final TextEditingController _servicesController;
  late final TextEditingController _priceLevelController;

  @override
  void initState() {
    super.initState();
    final submission = widget.submission;
    final prefill = widget.prefill ?? {};
    _nameController = TextEditingController(
      text: _prefillString(submission.name, prefill['name']),
    );
    _addressController = TextEditingController(
      text: _prefillString(submission.address, prefill['address']),
    );
    _latController = TextEditingController(
      text: _prefillNum(submission.latitude, prefill['latitude']),
    );
    _lngController = TextEditingController(
      text: _prefillNum(submission.longitude, prefill['longitude']),
    );
    _cuisineController = TextEditingController(
      text: _prefillString(submission.cuisine, prefill['cuisine']),
    );
    _phoneController = TextEditingController(
      text: _prefillString(submission.phone, prefill['phone']),
    );
    _openTimeController =
        TextEditingController(text: submission.openTime ?? '');
    _closeTimeController =
        TextEditingController(text: submission.closeTime ?? '');
    _openingHoursController = TextEditingController(
      text: _prefillString(submission.openingHours, prefill['opening_hours']),
    );
    _servicesController =
        TextEditingController(text: submission.services.join(', '));
    _priceLevelController =
        TextEditingController(text: submission.priceLevel?.toString() ?? '');
  }

  String _prefillString(String? primary, Object? fallback) {
    final value = (primary ?? '').trim();
    if (value.isNotEmpty) return value;
    return (fallback?.toString() ?? '').trim();
  }

  String _prefillNum(num? primary, Object? fallback) {
    if (primary != null) return primary.toString();
    if (fallback == null) return '';
    final parsed = num.tryParse(fallback.toString());
    return parsed?.toString() ?? '';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    _latController.dispose();
    _lngController.dispose();
    _cuisineController.dispose();
    _phoneController.dispose();
    _openTimeController.dispose();
    _closeTimeController.dispose();
    _openingHoursController.dispose();
    _servicesController.dispose();
    _priceLevelController.dispose();
    super.dispose();
  }

  String? _required(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Required';
    }
    return null;
  }

  String? _requiredTimeField(String? value) {
    if (_openingHoursController.text.trim().isNotEmpty) {
      return null;
    }
    if (value == null || value.trim().isEmpty) {
      return 'Required';
    }
    return null;
  }

  String? _parseLat(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Required';
    }
    final parsed = double.tryParse(value);
    if (parsed == null) {
      return 'Invalid number';
    }
    if (parsed < GeoBounds.minLat || parsed > GeoBounds.maxLat) {
      return 'Out of Sta. Maria bounds';
    }
    return null;
  }

  String? _parseLng(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Required';
    }
    final parsed = double.tryParse(value);
    if (parsed == null) {
      return 'Invalid number';
    }
    if (parsed < GeoBounds.minLng || parsed > GeoBounds.maxLng) {
      return 'Out of Sta. Maria bounds';
    }
    return null;
  }

  String? _parsePriceLevel(String? value) {
    if (value == null || value.trim().isEmpty) {
      return null;
    }
    final parsed = int.tryParse(value);
    if (parsed == null || parsed < 1 || parsed > 4) {
      return 'Use 1-4';
    }
    return null;
  }

  void _submit() {
    final isValid = _formKey.currentState?.validate() ?? false;
    if (!isValid) return;

    Navigator.of(context).pop(
      _SubmissionApprovalResult(
        name: _nameController.text.trim(),
        address: _addressController.text.trim(),
        latitude: double.parse(_latController.text.trim()),
        longitude: double.parse(_lngController.text.trim()),
        cuisine: _cuisineController.text.trim(),
        phone: _phoneController.text.trim(),
        openTime: _openTimeController.text.trim(),
        closeTime: _closeTimeController.text.trim(),
        openingHours: _openingHoursController.text.trim().isEmpty
            ? null
            : _openingHoursController.text.trim(),
        services: _servicesController.text
            .split(',')
            .map((service) => service.trim())
            .where((service) => service.isNotEmpty)
            .toList(),
        priceLevel: _priceLevelController.text.trim().isEmpty
            ? null
            : int.tryParse(_priceLevelController.text.trim()),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasPrefill = widget.prefill != null && widget.prefill!.isNotEmpty;
    return AlertDialog(
      title: const Text('Complete submission details'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (hasPrefill) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.teal.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.teal.withValues(alpha: 0.4)),
                  ),
                  child: Text(
                    'Prefilled from OpenStreetMap. Please review.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Colors.teal.shade700,
                        ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              AppTextField(
                controller: _nameController,
                label: 'Name',
                validator: _required,
              ),
              AppTextField(
                controller: _addressController,
                label: 'Address',
                validator: _required,
              ),
              AppTextField(
                controller: _latController,
                label: 'Latitude',
                keyboardType: TextInputType.number,
                validator: _parseLat,
              ),
              AppTextField(
                controller: _lngController,
                label: 'Longitude',
                keyboardType: TextInputType.number,
                validator: _parseLng,
              ),
              AppTextField(
                controller: _cuisineController,
                label: 'Cuisine',
                validator: _required,
              ),
              AppTextField(
                controller: _phoneController,
                label: 'Phone',
                validator: _required,
              ),
              AppTextField(
                controller: _openTimeController,
                label: 'Open time (HH:mm)',
                validator: _requiredTimeField,
              ),
              AppTextField(
                controller: _closeTimeController,
                label: 'Close time (HH:mm)',
                validator: _requiredTimeField,
              ),
              AppTextField(
                controller: _openingHoursController,
                label: 'Opening hours (optional)',
              ),
              AppTextField(
                controller: _servicesController,
                label: 'Services (comma separated)',
              ),
              AppTextField(
                controller: _priceLevelController,
                label: 'Price level (1-4)',
                keyboardType: TextInputType.number,
                validator: _parsePriceLevel,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _submit,
          child: const Text('Approve'),
        ),
      ],
    );
  }
}

class _SubmissionApprovalResult {

  const _SubmissionApprovalResult({
    required this.name,
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.cuisine,
    required this.phone,
    required this.openTime,
    required this.closeTime,
    required this.openingHours,
    required this.services,
    required this.priceLevel,
  });
  final String name;
  final String address;
  final double latitude;
  final double longitude;
  final String cuisine;
  final String phone;
  final String openTime;
  final String closeTime;
  final String? openingHours;
  final List<String> services;
  final int? priceLevel;

  Map<String, dynamic> toPayload(RestaurantSubmission submission) => {
      'restaurant_id': submission.restaurantId,
      'name': name,
      'address': address,
      'latitude': latitude,
      'longitude': longitude,
      'cuisine': CuisineUtils.canonicalize(cuisine),
      'phone': phone,
      'open_time': openTime,
      'close_time': closeTime,
      'opening_hours': openingHours,
      'services': services,
      'price_level': priceLevel,
      'google_place_id': submission.googlePlaceId,
      'submission_type': submission.submissionType,
    };
}

/// Data Verification Tab for validating restaurant data integrity.
class _DataVerificationTab extends StatefulWidget {
  const _DataVerificationTab({required this.restaurants});

  final AsyncValue<List<Restaurant>> restaurants;

  @override
  State<_DataVerificationTab> createState() => _DataVerificationTabState();
}

class _DataVerificationTabState extends State<_DataVerificationTab> {
  VerificationReport? _report;
  bool _isVerifying = false;

  void _runVerification(List<Restaurant> restaurants) {
    setState(() {
      _isVerifying = true;
    });

    // Run verification asynchronously to avoid UI freeze
    Future.delayed(Duration.zero, () {
      final report = DataVerification.verifyRestaurants(restaurants);
      if (mounted) {
        setState(() {
          _report = report;
          _isVerifying = false;
        });
      }
    });
  }

  Color _getIssueTypeColor(IssueType type) {
    switch (type) {
      case IssueType.missingField:
        return Colors.orange;
      case IssueType.invalidCoordinates:
        return Colors.red;
      case IssueType.duplicate:
        return Colors.purple;
      case IssueType.invalidFormat:
        return Colors.blue;
    }
  }

  IconData _getIssueTypeIcon(IssueType type) {
    switch (type) {
      case IssueType.missingField:
        return Icons.warning_amber_rounded;
      case IssueType.invalidCoordinates:
        return Icons.location_off;
      case IssueType.duplicate:
        return Icons.content_copy;
      case IssueType.invalidFormat:
        return Icons.error_outline;
    }
  }

  @override
  Widget build(BuildContext context) => widget.restaurants.when(
        data: (restaurants) => SingleChildScrollView(
          padding: AppSpacing.screenPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Card
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.verified_outlined,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Data Verification',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Verify restaurant data integrity against thesis requirements. '
                      'Checks coordinates, required fields, and duplicates.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: context.appColors.textSecondary,
                          ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _isVerifying
                            ? null
                            : () => _runVerification(restaurants),
                        icon: _isVerifying
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.play_arrow),
                        label: Text(
                          _isVerifying
                              ? 'Verifying...'
                              : 'Run Verification (${restaurants.length} restaurants)',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Results
              if (_report != null) ...[
                // Summary Card
                AppCard(
                  elevation: AppCardElevation.low,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Verification Summary',
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      const SizedBox(height: 12),
                      _buildSummaryRow(
                        context,
                        'Total Restaurants',
                        '${_report!.totalRestaurants}',
                        Icons.restaurant,
                      ),
                      _buildSummaryRow(
                        context,
                        'Valid Restaurants',
                        '${_report!.validCount}',
                        Icons.check_circle_outline,
                        color: Colors.green,
                      ),
                      _buildSummaryRow(
                        context,
                        'With Issues',
                        '${_report!.issuesByRestaurant.length}',
                        Icons.error_outline,
                        color: _report!.hasIssues ? Colors.orange : Colors.green,
                      ),
                      _buildSummaryRow(
                        context,
                        'Total Issues',
                        '${_report!.issues.length}',
                        Icons.bug_report_outlined,
                        color: _report!.hasIssues ? Colors.red : Colors.green,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Generated: ${_report!.timestamp.toString().substring(0, 19)}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: context.appColors.textSecondary,
                            ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Issues by Type
                if (_report!.hasIssues) ...[
                  Text(
                    'Issues by Type',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _report!.issuesByType.entries.map((entry) => Chip(
                        avatar: Icon(
                          _getIssueTypeIcon(entry.key),
                          size: 18,
                          color: _getIssueTypeColor(entry.key),
                        ),
                        label: Text('${entry.key.name}: ${entry.value}'),
                        backgroundColor:
                            _getIssueTypeColor(entry.key).withAlpha(25),
                      ),).toList(),
                  ),
                  const SizedBox(height: 16),

                  // Issue List
                  Text(
                    'Detailed Issues (${_report!.issues.length})',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 8),
                  ..._report!.issues.take(50).map((issue) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: AppCard(
                          elevation: AppCardElevation.low,
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                _getIssueTypeIcon(issue.type),
                                color: _getIssueTypeColor(issue.type),
                                size: 20,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      issue.restaurantName.isNotEmpty
                                          ? issue.restaurantName
                                          : 'ID: ${issue.restaurantId}',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.w500,
                                          ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      issue.message,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(
                                            color:
                                                context.appColors.textSecondary,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),),
                  if (_report!.issues.length > 50)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        '... and ${_report!.issues.length - 50} more issues',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: context.appColors.textSecondary,
                              fontStyle: FontStyle.italic,
                            ),
                      ),
                    ),
                ] else ...[
                  // All Good!
                  AppCard(
                    elevation: AppCardElevation.low,
                    child: Row(
                      children: [
                        const Icon(
                          Icons.check_circle,
                          color: Colors.green,
                          size: 48,
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'All Restaurants Valid!',
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(color: Colors.green),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'No data integrity issues found. All restaurants meet thesis requirements.',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ],
          ),
        ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(child: Text('Error: $error')),
      );

  Widget _buildSummaryRow(
    BuildContext context,
    String label,
    String value,
    IconData icon, {
    Color? color,
  }) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Icon(icon, size: 18, color: color ?? context.appColors.textSecondary),
            const SizedBox(width: 8),
            Text(label),
            const Spacer(),
            Text(
              value,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: color,
                  ),
            ),
          ],
        ),
      );
}
