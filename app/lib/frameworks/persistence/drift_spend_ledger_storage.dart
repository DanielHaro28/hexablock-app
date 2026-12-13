import 'package:drift/drift.dart';

import '../../adapters/repositories/stores/spend_ledger_storage.dart';
import 'app_database.dart';
import 'drift_error.dart';

/// Thin Drift driver implementing [SpendLedgerStorage] without domain rules
/// (ARQ-04 §2, §4).
final class DriftSpendLedgerStorage implements SpendLedgerStorage {
  /// Creates a Drift driver backed by [_db].
  const DriftSpendLedgerStorage(this._db);

  final AppDatabase _db;

  @override
  Future<void> insert(StoredSpendEntry entry) =>
      runDrift(() => _db.into(_db.spendEntries).insert(_companion(entry)));

  @override
  Future<List<StoredSpendEntry>> readAll(
    String profileId, {
    bool onlyPending = false,
  }) => runDrift(() async {
    final query = _db.select(_db.spendEntries)
      ..where((row) => row.profileId.equals(profileId));
    if (onlyPending) query.where((row) => row.pending.equals(true));
    query.orderBy([
      (row) => OrderingTerm(expression: row.createdAt),
      (row) => OrderingTerm(expression: row.rowId),
    ]);
    return [for (final row in await query.get()) _toStored(row)];
  });

  @override
  Future<void> markSent(String profileId, Iterable<String> ids) => runDrift(
    () =>
        (_db.update(_db.spendEntries)..where(
              (row) => row.profileId.equals(profileId) & row.id.isIn(ids),
            ))
            .write(const SpendEntriesCompanion(pending: Value(false))),
  );

  @override
  Future<void> deleteByIds(String profileId, Iterable<String> ids) => runDrift(
    () => (_db.delete(
      _db.spendEntries,
    )..where((row) => row.profileId.equals(profileId) & row.id.isIn(ids))).go(),
  );

  @override
  Future<void> insertAllIgnore(List<StoredSpendEntry> entries) => runDrift(
    () => _db.batch(
      (batch) => batch.insertAll(_db.spendEntries, [
        for (final entry in entries) _companion(entry),
      ], mode: InsertMode.insertOrIgnore),
    ),
  );

  @override
  Future<T> runInTransaction<T>(Future<T> Function() action) =>
      runDrift(() => _db.transaction(action));

  @override
  Future<void> deleteAll(String profileId) => runDrift(
    () => (_db.delete(
      _db.spendEntries,
    )..where((row) => row.profileId.equals(profileId))).go(),
  );

  static SpendEntriesCompanion _companion(StoredSpendEntry entry) =>
      SpendEntriesCompanion.insert(
        profileId: entry.profileId,
        id: entry.id,
        kind: entry.kind,
        itemId: entry.itemId,
        jars: entry.jars,
        units: entry.units,
        createdAt: entry.createdAtMs,
        pending: Value(entry.pending),
      );

  static StoredSpendEntry _toStored(SpendEntryRow row) => (
    profileId: row.profileId,
    id: row.id,
    kind: row.kind,
    itemId: row.itemId,
    jars: row.jars,
    units: row.units,
    createdAtMs: row.createdAt,
    pending: row.pending,
  );
}
