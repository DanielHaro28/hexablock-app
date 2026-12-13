import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_secure_storage_platform_interface/flutter_secure_storage_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexablock_app/adapters/repositories/local_session_store.dart';
import 'package:hexablock_app/frameworks/platform/flutter_secure_key_value_store.dart';

/// The account session in the secure storage of the device, as a test sees
/// it (D-176, ESTRATEGIA-PRUEBAS §5.1).
///
/// `given…` sets what the storage holds or how it fails and returns this
/// API so the calls chain; `when…` reads, saves or clears, each time with a
/// new store, as after reopening the app; `then…` checks what was read and
/// what the storage holds. The storage is in memory, behind the platform
/// interface of the plugin.
final class SessionStoreTestApi {
  /// Starts with an empty storage.
  SessionStoreTestApi() {
    final previous = FlutterSecureStoragePlatform.instance;
    FlutterSecureStoragePlatform.instance = _storage;
    addTearDown(() => FlutterSecureStoragePlatform.instance = previous);
  }

  final _storage = _InMemorySecureStorage();
  Session? _read;
  Object? _error;

  /// The storage holds [value] as the session, as written by another
  /// version of the app or damaged.
  SessionStoreTestApi givenTheStoredValueIs(String value) {
    _storage.data[LocalSessionStore.sessionKey] = value;
    return this;
  }

  /// [session] was saved before.
  Future<SessionStoreTestApi> givenTheSessionWasSaved(Session session) async {
    await _store().write(session);
    return this;
  }

  /// Reading the storage fails, as with a locked keychain.
  SessionStoreTestApi givenReadingFails() {
    _storage.readFails = true;
    return this;
  }

  /// Writing to the storage and deleting from it fail.
  SessionStoreTestApi givenWritingFails() {
    _storage.writeFails = true;
    return this;
  }

  /// The app reads the session.
  Future<void> whenTheSessionIsRead() => _run(() async {
    _read = await _store().read();
  });

  /// The app saves [session] and, after reopening, reads it.
  Future<void> whenTheSessionIsSavedAndReadAgain(Session session) =>
      _run(() async {
        await _store().write(session);
        _read = await _store().read();
      });

  /// The app saves [session].
  Future<void> whenTheSessionIsSaved(Session session) =>
      _run(() => _store().write(session));

  /// The app clears the session and, after reopening, reads it.
  Future<void> whenTheSessionIsClearedAndReadAgain() => _run(() async {
    await _store().clear();
    _read = await _store().read();
  });

  /// The app clears the session.
  Future<void> whenTheSessionIsCleared() => _run(() => _store().clear());

  /// The session read is [session].
  void thenTheSessionReadIs(Session session) {
    expect(_error, isNull, reason: 'the store threw $_error');
    expect(_read, session);
  }

  /// No session was read, and nothing was thrown (D-174).
  void thenNoSessionIsRead() {
    expect(_error, isNull, reason: 'the store threw $_error');
    expect(_read, isNull);
  }

  /// The storage no longer holds a session.
  void thenTheStorageHoldsNoSession() {
    expect(_storage.data, isNot(contains(LocalSessionStore.sessionKey)));
  }

  /// The storage still holds [value] as the session.
  void thenTheStorageStillHolds(String value) {
    expect(_storage.data[LocalSessionStore.sessionKey], value);
  }

  /// The store threw a [PersistenceException] (D-39).
  void thenAPersistenceErrorIsThrown() {
    expect(_error, isA<PersistenceException>());
  }

  LocalSessionStore _store() => const LocalSessionStore(
    FlutterSecureKeyValueStore(FlutterSecureStorage()),
  );

  Future<void> _run(Future<void> Function() action) async {
    try {
      await action();
    } on Object catch (error) {
      _error = error;
    }
  }
}

/// The secure storage of the platform, in memory, which can fail like a
/// locked keychain (D-56).
final class _InMemorySecureStorage extends FlutterSecureStoragePlatform {
  final data = <String, String>{};
  bool readFails = false;
  bool writeFails = false;

  @override
  Future<String?> read({
    required String key,
    required Map<String, String> options,
  }) async => readFails ? throw _failure() : data[key];

  @override
  Future<void> write({
    required String key,
    required String value,
    required Map<String, String> options,
  }) async {
    if (writeFails) throw _failure();
    data[key] = value;
  }

  @override
  Future<void> delete({
    required String key,
    required Map<String, String> options,
  }) async {
    if (writeFails) throw _failure();
    data.remove(key);
  }

  @override
  Future<bool> containsKey({
    required String key,
    required Map<String, String> options,
  }) async => data.containsKey(key);

  @override
  Future<Map<String, String>> readAll({
    required Map<String, String> options,
  }) async => Map.of(data);

  @override
  Future<void> deleteAll({required Map<String, String> options}) async =>
      data.clear();

  static Exception _failure() => Exception('the keychain is locked');
}
