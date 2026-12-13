import 'package:hexa_application/hexa_application.dart';

/// Encrypted key-value storage on the device (Keystore on Android, Keychain on
/// iOS) for sensitive credentials such as the session JWT (SEC-MOB-01).
///
/// Kept strictly separate from [KeyValueStore] so unencrypted preferences can
/// never be wired in place of secure storage. Implementations translate
/// platform errors into [PersistenceException] (D-39).
abstract interface class SecureKeyValueStore {
  /// Reads the secret stored under [key], or `null` if absent.
  Future<String?> read(String key);

  /// Stores [value] securely under [key].
  Future<void> write(String key, String value);

  /// Removes the value stored under [key].
  Future<void> delete(String key);
}
