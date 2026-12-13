import 'package:hexa_application/hexa_application.dart';

/// Non-sensitive key-value storage on the device, such as user preferences
/// (ARQ-03 §4, ADR-001).
///
/// Implementations translate platform errors into [PersistenceException] (D-39).
/// Never used for credentials or session tokens (SEC-MOB-01).
abstract interface class KeyValueStore {
  /// Reads the string stored under [key], or `null` if absent.
  Future<String?> getString(String key);

  /// Stores [value] under [key].
  Future<void> setString(String key, String value);

  /// Reads the boolean stored under [key], or `null` if absent.
  Future<bool?> getBool(String key);

  /// Stores [value] under [key].
  Future<void> setBool(String key, bool value);

  /// Removes any value stored under [key].
  Future<void> remove(String key);
}
