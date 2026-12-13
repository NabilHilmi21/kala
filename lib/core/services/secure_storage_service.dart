import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Encrypted key-value storage wrapper for Moodle credentials and app settings.
class SecureStorageService {
  /// Creates a [SecureStorageService] backed by [FlutterSecureStorage].
  SecureStorageService([FlutterSecureStorage? storage])
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(),
            );

  /// Auth mode value when connected via Moodle REST Web Services.
  static const String authModeApi = 'API';

  /// Auth mode value when connected via Moodle iCal fallback feed.
  static const String authModeIcal = 'ICAL';

  /// Default periodic background sync interval in hours.
  static const int defaultSyncIntervalHours = 3;

  static const String _keyWsToken = 'kala_wstoken';
  static const String _keyPrivateToken = 'kala_privatetoken';
  static const String _keySiteUrl = 'kala_site_url';
  static const String _keyAuthMode = 'kala_auth_mode';
  static const String _keyIcalUrl = 'kala_ical_url';
  static const String _keySyncIntervalHours = 'kala_sync_interval_hours';
  static const String _keyIncludeUngradedPractice =
      'kala_include_ungraded_practice';
  static const String _keyOnboardingCompleted = 'kala_onboarding_completed';

  final FlutterSecureStorage _storage;

  /// Returns the stored Moodle `wstoken`, or `null` if not set.
  Future<String?> getWsToken() => _storage.read(key: _keyWsToken);

  /// Persists the Moodle `wstoken`, or deletes it when `null` or empty.
  Future<void> setWsToken(String? value) => _writeOrDelete(_keyWsToken, value);

  /// Returns the stored Moodle `privatetoken`, or `null` if not set.
  Future<String?> getPrivateToken() => _storage.read(key: _keyPrivateToken);

  /// Persists the Moodle `privatetoken`, or deletes it when `null` or empty.
  Future<void> setPrivateToken(String? value) =>
      _writeOrDelete(_keyPrivateToken, value);

  /// Returns the stored Moodle site base URL, or `null` if not set.
  Future<String?> getSiteUrl() => _storage.read(key: _keySiteUrl);

  /// Persists the Moodle site base URL, or deletes it when `null` or empty.
  Future<void> setSiteUrl(String? value) => _writeOrDelete(_keySiteUrl, value);

  /// Returns the active auth mode (`'API'` or `'ICAL'`), or `null` if unset.
  Future<String?> getAuthMode() => _storage.read(key: _keyAuthMode);

  /// Persists the active auth mode (`'API'` or `'ICAL'`), or deletes if `null`.
  Future<void> setAuthMode(String? mode) async {
    if (mode == null || mode.isEmpty) {
      await _storage.delete(key: _keyAuthMode);
      return;
    }
    if (mode != authModeApi && mode != authModeIcal) {
      throw ArgumentError.value(
        mode,
        'mode',
        'Auth mode must be "$authModeApi" or "$authModeIcal".',
      );
    }
    await _storage.write(key: _keyAuthMode, value: mode);
  }

  /// Returns the stored Moodle iCal feed URL, or `null` if not set.
  Future<String?> getIcalUrl() => _storage.read(key: _keyIcalUrl);

  /// Persists the Moodle iCal feed URL, or deletes it when `null` or empty.
  Future<void> setIcalUrl(String? value) => _writeOrDelete(_keyIcalUrl, value);

  /// Returns the background sync interval in hours (defaults to 3).
  Future<int> getSyncIntervalHours() async {
    final raw = await _storage.read(key: _keySyncIntervalHours);
    final parsed = raw == null ? null : int.tryParse(raw);
    if (parsed == null || parsed <= 0) {
      return defaultSyncIntervalHours;
    }
    return parsed;
  }

  /// Persists the background sync interval in hours (must be positive).
  Future<void> setSyncIntervalHours(int hours) async {
    if (hours <= 0) {
      throw ArgumentError.value(
        hours,
        'hours',
        'Sync interval must be greater than zero.',
      );
    }
    await _storage.write(
      key: _keySyncIntervalHours,
      value: hours.toString(),
    );
  }

  /// Returns whether ungraded practice items should be shown (defaults to false).
  Future<bool> getIncludeUngradedPractice() =>
      _readBool(_keyIncludeUngradedPractice, defaultValue: false);

  /// Persists whether ungraded practice items should be shown.
  Future<void> setIncludeUngradedPractice(bool value) =>
      _writeBool(_keyIncludeUngradedPractice, value);

  /// Returns whether onboarding has been completed (defaults to false).
  Future<bool> getOnboardingCompleted() =>
      _readBool(_keyOnboardingCompleted, defaultValue: false);

  /// Persists whether onboarding has been completed.
  Future<void> setOnboardingCompleted(bool value) =>
      _writeBool(_keyOnboardingCompleted, value);

  /// Removes all credentials and persisted preferences from secure storage.
  Future<void> clearAll() => _storage.deleteAll();

  Future<void> _writeOrDelete(String key, String? value) async {
    if (value == null || value.isEmpty) {
      await _storage.delete(key: key);
      return;
    }
    await _storage.write(key: key, value: value);
  }

  Future<bool> _readBool(String key, {required bool defaultValue}) async {
    final raw = await _storage.read(key: key);
    if (raw == null) {
      return defaultValue;
    }
    return raw == 'true';
  }

  Future<void> _writeBool(String key, bool value) =>
      _storage.write(key: key, value: value.toString());
}
