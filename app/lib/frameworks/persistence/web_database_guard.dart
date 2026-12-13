import 'package:drift_flutter/drift_flutter.dart';
import 'package:hexa_application/hexa_application.dart';

/// Web options for Drift's SQLite WASM backend (WEB-01).
///
/// Uses relative URIs so assets resolve under any `--base-href` (such as
/// `/hexablock-app/` on GitHub Pages) and rejects [WasmStorageImplementation.inMemory]
/// so `openApp` triggers the visible recovery flow instead of silently losing
/// progress when the browser blocks OPFS and IndexedDB.
DriftWebOptions webDatabaseOptions() => DriftWebOptions(
  sqlite3Wasm: Uri.parse('sqlite3.wasm'),
  driftWorker: Uri.parse('drift_worker.js'),
  onResult: requirePersistentWebStorage,
);

/// Rejects non-persistent web storage by throwing [PersistenceException].
void requirePersistentWebStorage(WasmDatabaseResult result) {
  if (result.chosenImplementation == WasmStorageImplementation.inMemory) {
    throw const PersistenceException();
  }
}
