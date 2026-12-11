import 'package:drift/drift.dart';
import 'package:hexa_application/hexa_application.dart';

import 'app_database.dart';
import 'drift_error.dart';

/// The spend history of each profile over the table `spend_entries`
/// (ARQ-04 §2 and §4, RN-ECO-20, 30 to 35, D-263).
///
/// The rows with `pending` are the queue to the server, as the results are
/// (D-49). An entry is never changed: it is added, marked as sent, or
/// taken out if the server rejected it (RN-ECO-33). The history keeps the
/// order it was written in: by time, and by row when two share a time.
final class DriftSpendLedgerRepository implements ISpendLedgerRepository {
  /// The history over [_db].
  const DriftSpendLedgerRepository(this._db);

  final AppDatabase _db;

  @override
  Future<void> append(ProfileId profile, SpendEntry entry) => runDrift(
    () => _db
        .into(_db.spendEntries)
        .insert(_rowOf(profile, entry, pending: true)),
  );

  @override
  Future<List<SpendEntry>> all(ProfileId profile) =>
      runDrift(() => _read(profile));

  @override
  Future<List<SpendEntry>> pending(ProfileId profile) =>
      runDrift(() => _read(profile, onlyPending: true));

  @override
  Future<void> markSent(ProfileId profile, Iterable<String> ids) => runDrift(
    () =>
        (_db.update(_db.spendEntries)..where(
              (row) => row.profileId.equals(profile.value) & row.id.isIn(ids),
            ))
            .write(const SpendEntriesCompanion(pending: Value(false))),
  );

  @override
  Future<void> remove(ProfileId profile, Iterable<String> ids) => runDrift(
    () =>
        (_db.delete(_db.spendEntries)..where(
              (row) => row.profileId.equals(profile.value) & row.id.isIn(ids),
            ))
            .go(),
  );

  @override
  Future<void> merge(ProfileId profile, List<SpendEntry> entries) => runDrift(
    () => _db.batch(
      (batch) => batch.insertAll(_db.spendEntries, [
        for (final entry in entries) _rowOf(profile, entry, pending: false),
      ], mode: InsertMode.insertOrIgnore),
    ),
  );

  @override
  Future<void> moveTo(ProfileId from, ProfileId to) async {
    // Moving a history onto itself would delete it.
    if (from == to) return;
    await runDrift(
      () => _db.transaction(() async {
        final moved = await _read(from);
        await _db.batch(
          (batch) => batch.insertAll(_db.spendEntries, [
            for (final entry in moved) _rowOf(to, entry, pending: true),
          ], mode: InsertMode.insertOrIgnore),
        );
        await (_db.delete(
          _db.spendEntries,
        )..where((row) => row.profileId.equals(from.value))).go();
      }),
    );
  }

  Future<List<SpendEntry>> _read(
    ProfileId profile, {
    bool onlyPending = false,
  }) async {
    final query = _db.select(_db.spendEntries)
      ..where((row) => row.profileId.equals(profile.value));
    if (onlyPending) query.where((row) => row.pending.equals(true));
    query.orderBy([
      (row) => OrderingTerm(expression: row.createdAt),
      (row) => OrderingTerm(expression: row.rowId),
    ]);
    return [for (final row in await query.get()) _entryOf(row)];
  }

  static SpendEntriesCompanion _rowOf(
    ProfileId profile,
    SpendEntry entry, {
    required bool pending,
  }) => SpendEntriesCompanion.insert(
    profileId: profile.value,
    id: entry.id,
    kind: entry.kind.name,
    itemId: entry.item,
    jars: entry.jars,
    units: entry.units,
    createdAt: entry.createdAt.toUtc().millisecondsSinceEpoch,
    pending: Value(pending),
  );

  // A row no entry could have written is a broken device (D-39).
  static SpendEntry _entryOf(SpendEntryRow row) {
    final kind =
        SpendKind.values.asNameMap()[row.kind] ??
        (throw const PersistenceException());
    try {
      return SpendEntry(
        id: row.id,
        kind: kind,
        item: row.itemId,
        jars: row.jars,
        units: row.units,
        createdAt: DateTime.fromMillisecondsSinceEpoch(
          row.createdAt,
          isUtc: true,
        ),
      );
    } on ArgumentError {
      throw const PersistenceException();
    }
  }
}
