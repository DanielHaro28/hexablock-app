import 'package:hexa_application/hexa_application.dart';

import 'stores/spend_ledger_storage.dart';

/// Spend history of each profile over [SpendLedgerStorage] (ARQ-04 §2, §4,
/// RN-ECO-20, 30-35, D-263).
final class LocalSpendLedgerRepository implements ISpendLedgerRepository {
  /// Creates a spend ledger repository backed by [_storage].
  const LocalSpendLedgerRepository(this._storage);

  final SpendLedgerStorage _storage;

  @override
  Future<void> append(ProfileId profile, SpendEntry entry) =>
      _storage.insert(_rowOf(profile, entry, pending: true));

  @override
  Future<List<SpendEntry>> all(ProfileId profile) async => [
    for (final row in await _storage.readAll(profile.value)) _entryOf(row),
  ];

  @override
  Future<List<SpendEntry>> pending(ProfileId profile) async => [
    for (final row in await _storage.readAll(profile.value, onlyPending: true))
      _entryOf(row),
  ];

  @override
  Future<void> markSent(ProfileId profile, Iterable<String> ids) =>
      _storage.markSent(profile.value, ids);

  @override
  Future<void> remove(ProfileId profile, Iterable<String> ids) =>
      _storage.deleteByIds(profile.value, ids);

  @override
  Future<void> merge(ProfileId profile, List<SpendEntry> entries) =>
      _storage.insertAllIgnore([
        for (final entry in entries) _rowOf(profile, entry, pending: false),
      ]);

  @override
  Future<void> moveTo(ProfileId from, ProfileId to) async {
    // Moving a history onto itself would delete it.
    if (from == to) return;
    await _storage.runInTransaction(() async {
      final rows = await _storage.readAll(from.value);
      if (rows.isEmpty) return;
      final entries = [for (final row in rows) _entryOf(row)];
      await _storage.insertAllIgnore([
        for (final entry in entries) _rowOf(to, entry, pending: true),
      ]);
      await _storage.deleteAll(from.value);
    });
  }

  static StoredSpendEntry _rowOf(
    ProfileId profile,
    SpendEntry entry, {
    required bool pending,
  }) => (
    profileId: profile.value,
    id: entry.id,
    kind: entry.kind.name,
    itemId: entry.item,
    jars: entry.jars,
    units: entry.units,
    createdAtMs: entry.createdAt.toUtc().millisecondsSinceEpoch,
    pending: pending,
  );

  static SpendEntry _entryOf(StoredSpendEntry row) {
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
          row.createdAtMs,
          isUtc: true,
        ),
      );
    } on ArgumentError {
      throw const PersistenceException();
    }
  }
}
