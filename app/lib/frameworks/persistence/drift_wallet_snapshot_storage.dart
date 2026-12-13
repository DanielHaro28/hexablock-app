import '../../adapters/repositories/stores/wallet_snapshot_storage.dart';
import 'app_database.dart';
import 'drift_error.dart';

/// Thin Drift driver implementing [WalletSnapshotStorage] without domain rules
/// (ARQ-04 §2, D-263).
final class DriftWalletSnapshotStorage implements WalletSnapshotStorage {
  /// Creates a Drift driver backed by [_db].
  const DriftWalletSnapshotStorage(this._db);

  final AppDatabase _db;

  @override
  Future<StoredWalletSnapshot?> read(String profileId) => runDrift(() async {
    final row = await (_db.select(
      _db.walletSnapshots,
    )..where((row) => row.profileId.equals(profileId))).getSingleOrNull();
    return row == null
        ? null
        : (
            profileId: row.profileId,
            earned: row.earned,
            spent: row.spent,
            inventoryJson: row.inventoryJson,
            updatedAtMs: row.updatedAt,
          );
  });

  @override
  Future<void> upsert(StoredWalletSnapshot snapshot) => runDrift(
    () => _db
        .into(_db.walletSnapshots)
        .insertOnConflictUpdate(
          WalletSnapshotsCompanion.insert(
            profileId: snapshot.profileId,
            earned: snapshot.earned,
            spent: snapshot.spent,
            inventoryJson: snapshot.inventoryJson,
            updatedAt: snapshot.updatedAtMs,
          ),
        ),
  );
}
