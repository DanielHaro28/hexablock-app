import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:hexa_application/hexa_application.dart';

import '../../adapters/repositories/stores/secure_key_value_store.dart';

/// Thin platform driver implementing [SecureKeyValueStore] over
/// [FlutterSecureStorage] (Keystore on Android, Keychain on iOS; SEC-MOB-01).
final class FlutterSecureKeyValueStore implements SecureKeyValueStore {
  /// Creates a driver backed by [_storage].
  const FlutterSecureKeyValueStore(this._storage);

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read(String key) => _guard(() => _storage.read(key: key));

  @override
  Future<void> write(String key, String value) =>
      _guard(() => _storage.write(key: key, value: value));

  @override
  Future<void> delete(String key) => _guard(() => _storage.delete(key: key));

  static Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on Exception {
      throw const PersistenceException();
    } on UnsupportedError {
      throw const PersistenceException();
    }
  }
}
