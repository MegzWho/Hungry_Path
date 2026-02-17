import 'package:hungry_path/services/supabase_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Session service migrated from UserSession.java
/// Manages user authentication state using SharedPreferences
class SessionService {
  SupabaseClient? get _client =>
      SupabaseService.isInitialized ? SupabaseService.client : null;

  /// Check if user is logged in
  /// Matches isLoggedIn() from Java
  Future<bool> isLoggedIn() async => _client?.auth.currentSession != null;

  /// Synchronous check (after init)
  bool get isLoggedInSync => _client?.auth.currentSession != null;

  /// Login user with email/password
  Future<AuthResponse> signIn(String email, String password) async {
    final client = _client;
    if (client == null) {
      throw const AuthException('Supabase is not configured.');
    }
    return client.auth.signInWithPassword(email: email, password: password);
  }

  Future<void> requestEmailOtp({
    required String email,
    bool shouldCreateUser = false,
    String? name,
  }) async {
    final client = _client;
    if (client == null) {
      throw const AuthException('Supabase is not configured.');
    }

    await client.auth.signInWithOtp(
      email: email,
      shouldCreateUser: shouldCreateUser,
      data: name == null ? null : {'display_name': name},
    );
  }

  Future<AuthResponse> verifyEmailOtp({
    required String email,
    required String token,
  }) async {
    final client = _client;
    if (client == null) {
      throw const AuthException('Supabase is not configured.');
    }

    return client.auth.verifyOTP(
      email: email,
      token: token,
      type: OtpType.email,
    );
  }

  Future<void> updateProfileName(String name) async {
    final client = _client;
    final user = client?.auth.currentUser;
    if (client == null || user == null) return;

    await client.from('user_profiles').update({
      'display_name': name,
    }).eq('id', user.id);
  }

  /// Signup user with email/password
  Future<AuthResponse> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    final client = _client;
    if (client == null) {
      throw const AuthException('Supabase is not configured.');
    }
    final response = await client.auth.signUp(
      email: email,
      password: password,
      data: {
        'display_name': name,
      },
    );

    final user = response.user;
    if (user != null) {
      await client.from('user_profiles').update({
        'display_name': name,
      }).eq('id', user.id);
    }

    return response;
  }

  /// Logout user
  Future<void> logout() async {
    await _client?.auth.signOut();
  }

  /// Get user name
  String get nameSync {
    final user = _client?.auth.currentUser;
    final metadata = user?.userMetadata ?? {};
    return (metadata['display_name'] as String?) ??
        user?.email ??
        'Guest';
  }

  /// Synchronous get email
  String get emailSync => _client?.auth.currentUser?.email ?? '';

  /// Current user id
  String get userIdSync => _client?.auth.currentUser?.id ?? '';

  Stream<AuthState> get authStateChanges {
    final client = _client;
    if (client == null) {
      return const Stream<AuthState>.empty();
    }
    return client.auth.onAuthStateChange;
  }
}
