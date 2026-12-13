import 'package:hexa_application/hexa_application.dart';

/// Plain storage record for a spend ledger entry (`spend_entries` table,
/// ARQ-04 §2, D-263).
typedef StoredSpendEntry = ({
  String profileId,
  String id,
  String kind,
  String itemId,
  int jars,
  int units,
  int createdAtMs,
  bool pending,
});

/// Persistence driver for the local spend ledger (ARQ-04 §2, §4).
///
/// Implementations translate storage errors into [PersistenceException] (D-39).
abstract interface class SpendLedgerStorage {
  /// Inserts [entry] into the ledger.
  Future<void> insert(StoredSpendEntry entry);

  /// Reads entries for [profileId] ordered by creation time and insertion
  /// order, optionally filtered to [onlyPending].
  Future<List<StoredSpendEntry>> readAll(
    String profileId, {
    bool onlyPending = false,
  });

  /// Marks entries matching [ids] for [profileId] as sent (`pending = false`).
  Future<void> markSent(String profileId, Iterable<String> ids);

  /// Deletes entries matching [ids] for [profileId].
  Future<void> deleteByIds(String profileId, Iterable<String> ids);

  /// Inserts [entries], ignoring rows whose primary key already exists.
  Future<void> insertAllIgnore(List<StoredSpendEntry> entries);

  /// Atomically moves all entries from [fromProfileId] to [toProfileId] as
  /// pending.
  Future<void> moveProfileEntries(String fromProfileId, String toProfileId);
}
