import 'package:shared_preferences/shared_preferences.dart';

class OnboardingService {
  static const _onboardingCompleteKey = 'onboarding_complete';
  static const _onboardingVersionKey = 'onboarding_version';
  static const currentOnboardingVersion = 1;

  Future<bool> hasCompletedOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    final complete = prefs.getBool(_onboardingCompleteKey) ?? false;
    final version = prefs.getInt(_onboardingVersionKey) ?? 0;
    return complete && version >= currentOnboardingVersion;
  }

  Future<void> completeOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_onboardingCompleteKey, true);
    await prefs.setInt(_onboardingVersionKey, currentOnboardingVersion);
  }

  Future<void> resetOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_onboardingCompleteKey);
    await prefs.remove(_onboardingVersionKey);
  }
}
