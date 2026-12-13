import 'package:hexa_application/hexa_application.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../adapters/repositories/stores/key_value_store.dart';

/// Thin platform driver implementing [KeyValueStore] over
/// [SharedPreferencesAsync] (ARQ-03 §4, ADR-001).
///
/// Never used for credentials or session tokens (SEC-MOB-01).
final class PrefsKeyValueStore implements KeyValueStore {
  /// Creates a driver backed by [_preferences].
  const PrefsKeyValueStore(this._preferences);

  final SharedPreferencesAsync _preferences;

  @override
  Future<String?> getString(String key) =>
      _guard(() => _preferences.getString(key));

  @override
  Future<void> setString(String key, String value) =>
      _guard(() => _preferences.setString(key, value));

  @override
  Future<bool?> getBool(String key) => _guard(() => _preferences.getBool(key));

  @override
  Future<void> setBool(String key, bool value) =>
      _guard(() => _preferences.setBool(key, value));

  @override
  Future<void> remove(String key) => _guard(() => _preferences.remove(key));

  static Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on Exception {
      throw const PersistenceException();
    }
  }
}
