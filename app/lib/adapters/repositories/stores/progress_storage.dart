import 'package:hexa_application/hexa_application.dart';

/// Plain storage record for a high-score game (`records` table, ARQ-04 §2).
typedef StoredRecord = ({
  String profileId,
  String gameId,
  String topology,
  int score,
  int achievedAtMs,
  int? rankedScore,
  int? rankedAchievedAtMs,
  bool pending,
  int revision,
});

/// Plain storage record for a completed level (`level_results` table, ARQ-04 §2).
typedef StoredLevelResult = ({
  String profileId,
  String gameId,
  String topology,
  String levelId,
  int moves,
  int? stars,
  int? timeMs,
  int? score,
  int achievedAtMs,
  int? rankedMoves,
  int? rankedStars,
  int? rankedTimeMs,
  int? rankedScore,
  int? rankedAchievedAtMs,
  bool pending,
  int revision,
});

/// Persistence driver for game records, level results, and sync marks
/// (ARQ-04 §2-§4, D-49).
///
/// Implementations execute queries and transactions without domain rules and
/// translate storage errors into [PersistenceException] (D-39).
abstract interface class ProgressStorage {
  /// Runs [action] inside a single atomic storage transaction.
  Future<T> runInTransaction<T>(Future<T> Function() action);

  /// Reads the record for [profileId] and [game], or `null` if absent.
  Future<StoredRecord?> readRecord(String profileId, GameKey game);

  /// Reads all level results for [profileId] and [game].
  Future<List<StoredLevelResult>> readLevels(String profileId, GameKey game);

  /// Reads every record and level result belonging to [profileId] inside a
  /// single consistent snapshot/transaction.
  Future<({List<StoredRecord> records, List<StoredLevelResult> levels})>
  readAllForProfile(String profileId);

  /// Deletes both records and level results for [profileId] and [game].
  Future<void> removeGame(String profileId, GameKey game);

  /// Inserts or updates [record].
  Future<void> upsertRecord(StoredRecord record);

  /// Inserts or updates [level].
  Future<void> upsertLevel(StoredLevelResult level);

  /// Reads all pending records for [profileId], ordered deterministically.
  Future<List<StoredRecord>> readPendingRecords(String profileId);

  /// Reads all pending level results for [profileId], ordered deterministically.
  Future<List<StoredLevelResult>> readPendingLevels(String profileId);

  /// Updates [record] and clears its pending flag only if the stored row is
  /// still pending at [expectedRevision]; returns the number of updated rows.
  Future<int> updatePendingRecordIfRevision(
    StoredRecord record,
    int expectedRevision,
  );

  /// Updates [level] and clears its pending flag only if the stored row is
  /// still pending at [expectedRevision]; returns the number of updated rows.
  Future<int> updatePendingLevelIfRevision(
    StoredLevelResult level,
    int expectedRevision,
  );
}
