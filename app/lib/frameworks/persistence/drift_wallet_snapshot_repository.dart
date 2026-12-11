import 'dart:convert';

import 'package:hexa_application/hexa_application.dart';

import 'app_database.dart';
import 'drift_error.dart';

/// The last wallet the server sent for each account, over the table
/// `wallet_snapshot` (ARQ-04 §2, RN-ECO-31, D-263): one row per profile,
/// with the inventory as JSON `{itemId: units}`.
final class DriftWalletSnapshotRepository implements IWalletSnapshotRepository {
  /// The snapshots over [_db].
  const DriftWalletSnapshotRepository(this._db);

  final AppDatabase _db;

  @override
  Future<WalletSnapshot?> read(ProfileId profile) => runDrift(() async {
    final row = await (_db.select(
      _db.walletSnapshots,
    )..where((row) => row.profileId.equals(profile.value))).getSingleOrNull();
    return row == null ? null : _snapshotOf(row);
  });

  @override
  Future<void> write(ProfileId profile, WalletSnapshot snapshot) => runDrift(
    () => _db
        .into(_db.walletSnapshots)
        .insertOnConflictUpdate(
          WalletSnapshotsCompanion.insert(
            profileId: profile.value,
            earned: snapshot.earned,
            spent: snapshot.spent,
            inventoryJson: jsonEncode(snapshot.inventory),
            updatedAt: snapshot.updatedAt.toUtc().millisecondsSinceEpoch,
          ),
        ),
  );

  static WalletSnapshot _snapshotOf(WalletSnapshotRow row) => WalletSnapshot(
    earned: row.earned,
    spent: row.spent,
    inventory: switch (jsonDecode(row.inventoryJson)) {
      final Map<String, Object?> json => {
        for (final MapEntry(:key, :value) in json.entries)
          key: switch (value) {
            final int units => units,
            _ => throw const PersistenceException(),
          },
      },
      _ => throw const PersistenceException(),
    },
    updatedAt: DateTime.fromMillisecondsSinceEpoch(row.updatedAt, isUtc: true),
  );
}
