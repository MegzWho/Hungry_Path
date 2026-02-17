import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hungry_path/data/models/user_profile.dart';
import 'package:hungry_path/providers/service_providers.dart';
import 'package:hungry_path/services/session_service.dart';
import 'package:hungry_path/services/supabase_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SessionNotifier extends StateNotifier<SessionState> {
  SessionNotifier(this._sessionService) : super(const SessionState());

  final SessionService _sessionService;
  StreamSubscription<AuthState>? _authSubscription;

  Future<void> init() async {
    _authSubscription ??= _sessionService.authStateChanges.listen((state) {
      _updateFromAuth(state.session);
    });
    _updateFromAuth(
      SupabaseService.isInitialized
          ? SupabaseService.client.auth.currentSession
          : null,
    );
  }

  Future<void> login(String email, String password) async {
    await _sessionService.signIn(email, password);
    _updateFromAuth(SupabaseService.client.auth.currentSession);
  }

  Future<void> requestLoginOtp(String email) async {
    await _sessionService.requestEmailOtp(email: email);
  }

  Future<void> verifyLoginOtp(String email, String code) async {
    await _sessionService.verifyEmailOtp(email: email, token: code);
    _updateFromAuth(SupabaseService.client.auth.currentSession);
  }

  Future<void> signUp(String name, String email, String password) async {
    await _sessionService.signUp(
      name: name,
      email: email,
      password: password,
    );
    _updateFromAuth(SupabaseService.client.auth.currentSession);
  }

  Future<void> requestSignupOtp(String name, String email) async {
    await _sessionService.requestEmailOtp(
      email: email,
      shouldCreateUser: true,
      name: name,
    );
  }

  Future<void> verifySignupOtp(String name, String email, String code) async {
    await _sessionService.verifyEmailOtp(email: email, token: code);
    await _sessionService.updateProfileName(name);
    _updateFromAuth(SupabaseService.client.auth.currentSession);
  }

  Future<void> logout() async {
    await _sessionService.logout();
    state = const SessionState(
      isInitialized: true,
    );
  }

  void _updateFromAuth(Session? session) {
    final user = session?.user;
    state = SessionState(
      isLoggedIn: user != null,
      userName: user?.userMetadata?['display_name'] as String? ??
          user?.email ??
          'Guest',
      userEmail: user?.email ?? '',
      userId: user?.id ?? '',
      isInitialized: true,
    );
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }
}

class SessionState {
  const SessionState({
    this.isLoggedIn = false,
    this.userName = 'Guest',
    this.userEmail = '',
    this.userId = '',
    this.isInitialized = false,
  });

  final bool isLoggedIn;
  final String userName;
  final String userEmail;
  final String userId;
  final bool isInitialized;
}

final sessionProvider =
    StateNotifierProvider<SessionNotifier, SessionState>((ref) => SessionNotifier(ref.watch(sessionServiceProvider)));

final currentUserProfileProvider = FutureProvider<UserProfile?>((ref) async {
  // FIX: Watch the session state. Whenever session changes (login/logout),
  // this provider will now re-run and fetch the correct data.
  final session = ref.watch(sessionProvider);

  if (!session.isLoggedIn) {
    return null;
  }

  final client = ref.watch(supabaseClientProvider);
  if (client == null) return null;

  final data = await client
      .from('user_profiles')
      .select()
      .eq('id', session.userId)
      .maybeSingle();

  if (data == null) {
    return null;
  }

  final favoriteCuisines = (data['favorite_cuisines'] as List<dynamic>? ?? [])
      .map((value) => value.toString())
      .toList();
  final recentCuisines = (data['recent_cuisines'] as List<dynamic>? ?? [])
      .map((value) => value.toString())
      .toList();
  final preferredDistanceMeters =
      (data['preferred_distance_meters'] as num?)?.toInt();
  final prefOpenNow = data['pref_open_now'] as bool? ?? false;
  final prefHiddenOnly = data['pref_hidden_only'] as bool? ?? false;

  return UserProfile(
    id: data['id'] as String? ?? session.userId,
    displayName: data['display_name'] as String? ?? session.userEmail,
    role: data['role'] as String? ?? 'user',
    favoriteCuisines: favoriteCuisines,
    recentCuisines: recentCuisines,
    preferredDistanceMeters: preferredDistanceMeters,
    prefOpenNow: prefOpenNow,
    prefHiddenOnly: prefHiddenOnly,
  );
});
