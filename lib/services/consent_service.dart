import 'package:shared_preferences/shared_preferences.dart';

class ConsentService {
  static const _consentKey = 'privacy_consent_accepted';
  static const _consentVersionKey = 'privacy_consent_version';
  static const _consentTimestampKey = 'privacy_consent_timestamp';
  static const currentConsentVersion = 1;

  Future<bool> hasAcceptedCurrentConsent() async {
    final prefs = await SharedPreferences.getInstance();
    final accepted = prefs.getBool(_consentKey) ?? false;
    final version = prefs.getInt(_consentVersionKey) ?? 0;
    return accepted && version >= currentConsentVersion;
  }

  Future<void> recordConsent() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_consentKey, true);
    await prefs.setInt(_consentVersionKey, currentConsentVersion);
    await prefs.setString(_consentTimestampKey, DateTime.now().toIso8601String());
  }

  Future<void> revokeConsent() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_consentKey);
    await prefs.remove(_consentVersionKey);
    await prefs.remove(_consentTimestampKey);
  }

  Future<DateTime?> getConsentTimestamp() async {
    final prefs = await SharedPreferences.getInstance();
    final timestamp = prefs.getString(_consentTimestampKey);
    if (timestamp == null) return null;
    return DateTime.tryParse(timestamp);
  }

  Future<void> clearAllUserData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }
}
