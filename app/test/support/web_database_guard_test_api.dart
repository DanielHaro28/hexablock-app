import 'package:drift/drift.dart' hide isNull;
import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexablock_app/frameworks/persistence/web_database_guard.dart';

/// Testing API for the web database storage guard (D-176, WEB-01).
final class WebDatabaseGuardTestApi {
  /// Persistent browser storage implementations accepted by the guard.
  static const persistentBackends = [
    'opfsShared',
    'opfsLocks',
    'sharedIndexedDb',
    'unsafeIndexedDb',
  ];

  Object? _error;
  DriftWebOptions? _options;

  /// Checks the guard when the browser falls back to in-memory storage.
  void whenCheckingInMemoryStorage() {
    _check(_result(WasmStorageImplementation.inMemory));
  }

  /// Checks the guard when the browser provides persistent [backend].
  void whenCheckingPersistentStorage(String backend) {
    final implementation = WasmStorageImplementation.values.byName(backend);
    _check(_result(implementation));
  }

  /// Builds `webDatabaseOptions()` and invokes its `onResult` callback with
  /// either in-memory or persistent storage.
  void whenBuildingWebOptions({bool inMemory = false}) {
    final options = webDatabaseOptions();
    _options = options;
    _error = null;
    try {
      options.onResult?.call(
        _result(
          inMemory
              ? WasmStorageImplementation.inMemory
              : WasmStorageImplementation.opfsShared,
        ),
      );
    } on Object catch (error) {
      _error = error;
    }
  }

  /// The guard rejected the storage with [PersistenceException].
  void thenItRejectedWithPersistenceException() {
    expect(_error, isA<PersistenceException>());
  }

  /// The guard accepted the storage without throwing.
  void thenItAllowedStorage() {
    expect(_error, isNull);
  }

  /// Both `sqlite3.wasm` and `drift_worker.js` URIs are relative to base href.
  void thenResourceUrisAreRelative() {
    final options =
        _options ?? fail('Call whenBuildingWebOptions before asserting URIs');
    expect(options.sqlite3Wasm.toString(), 'sqlite3.wasm');
    expect(options.driftWorker.toString(), 'drift_worker.js');
    expect(options.sqlite3Wasm.path.startsWith('/'), isFalse);
    expect(options.driftWorker.path.startsWith('/'), isFalse);
  }

  void _check(WasmDatabaseResult result) {
    _error = null;
    try {
      requirePersistentWebStorage(result);
    } on Object catch (error) {
      _error = error;
    }
  }

  static WasmDatabaseResult _result(WasmStorageImplementation implementation) =>
      WasmDatabaseResult(
        DatabaseConnection(_UnusedExecutor()),
        implementation,
        const <MissingBrowserFeature>{},
      );
}

final class _UnusedExecutor extends QueryExecutor {
  @override
  SqlDialect get dialect => SqlDialect.sqlite;

  @override
  Future<bool> ensureOpen(QueryExecutorUser user) async => true;

  @override
  Future<void> runBatched(BatchedStatements statements) async {}

  @override
  Future<int> runDelete(String statement, List<Object?> args) async => 0;

  @override
  Future<int> runInsert(String statement, List<Object?> args) async => 0;

  @override
  Future<List<Map<String, Object?>>> runSelect(
    String statement,
    List<Object?> args,
  ) async => const [];

  @override
  Future<int> runUpdate(String statement, List<Object?> args) async => 0;

  @override
  Future<void> runCustom(String statement, [List<Object?>? args]) async {}

  @override
  TransactionExecutor beginTransaction() =>
      throw UnsupportedError('Unused in guard test');

  @override
  QueryExecutor beginExclusive() =>
      throw UnsupportedError('Unused in guard test');

  @override
  Future<void> close() async {}
}
