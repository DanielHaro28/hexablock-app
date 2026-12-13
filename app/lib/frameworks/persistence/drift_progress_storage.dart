import 'package:drift/drift.dart';
import 'package:hexa_application/hexa_application.dart';

import '../../adapters/repositories/stores/progress_storage.dart';
import 'app_database.dart';
import 'drift_error.dart';

/// Thin Drift driver implementing [ProgressStorage] without domain rules
/// (ARQ-04 §2-§4).
final class DriftProgressStorage implements ProgressStorage {
  /// Creates a Drift driver backed by [_db].
  const DriftProgressStorage(this._db);

  final AppDatabase _db;

  @override
  Future<T> runInTransaction<T>(Future<T> Function() action) =>
      runDrift(() => _db.transaction(action));

  @override
  Future<StoredRecord?> readRecord(String profileId, GameKey game) =>
      runDrift(() async {
        final row = await (_db.select(
          _db.records,
        )..where((r) => _matchesRecord(r, profileId, game))).getSingleOrNull();
        return row == null ? null : _toStoredRecord(row);
      });

  @override
  Future<List<StoredLevelResult>> readLevels(String profileId, GameKey game) =>
      runDrift(() async {
        final rows = await (_db.select(
          _db.levelResults,
        )..where((r) => _matchesLevelGame(r, profileId, game))).get();
        return [for (final row in rows) _toStoredLevel(row)];
      });

  @override
  Future<({List<StoredRecord> records, List<StoredLevelResult> levels})>
  readAllForProfile(String profileId) => runDrift(
    () => _db.transaction(() async {
      final records = await (_db.select(
        _db.records,
      )..where((r) => r.profileId.equals(profileId))).get();
      final levels = await (_db.select(
        _db.levelResults,
      )..where((r) => r.profileId.equals(profileId))).get();
      return (
        records: [for (final r in records) _toStoredRecord(r)],
        levels: [for (final l in levels) _toStoredLevel(l)],
      );
    }),
  );

  @override
  Future<void> removeGame(String profileId, GameKey game) => runDrift(
    () => _db.transaction(() async {
      await (_db.delete(
        _db.records,
      )..where((r) => _matchesRecord(r, profileId, game))).go();
      await (_db.delete(
        _db.levelResults,
      )..where((r) => _matchesLevelGame(r, profileId, game))).go();
    }),
  );

  @override
  Future<void> upsertRecord(StoredRecord record) => runDrift(
    () => _db
        .into(_db.records)
        .insertOnConflictUpdate(
          _recordCompanion(record, includeRevision: true),
        ),
  );

  @override
  Future<void> upsertLevel(StoredLevelResult level) => runDrift(
    () => _db
        .into(_db.levelResults)
        .insertOnConflictUpdate(_levelCompanion(level, includeRevision: true)),
  );

  @override
  Future<List<StoredRecord>> readPendingRecords(String profileId) =>
      runDrift(() async {
        final rows =
            await (_db.select(_db.records)
                  ..where(
                    (r) =>
                        r.profileId.equals(profileId) & r.pending.equals(true),
                  )
                  ..orderBy([
                    (r) => OrderingTerm(expression: r.gameId),
                    (r) => OrderingTerm(expression: r.topology),
                  ]))
                .get();
        return [for (final r in rows) _toStoredRecord(r)];
      });

  @override
  Future<List<StoredLevelResult>> readPendingLevels(String profileId) =>
      runDrift(() async {
        final rows =
            await (_db.select(_db.levelResults)
                  ..where(
                    (r) =>
                        r.profileId.equals(profileId) & r.pending.equals(true),
                  )
                  ..orderBy([
                    (r) => OrderingTerm(expression: r.gameId),
                    (r) => OrderingTerm(expression: r.topology),
                    (r) => OrderingTerm(expression: r.levelId),
                  ]))
                .get();
        return [for (final l in rows) _toStoredLevel(l)];
      });

  @override
  Future<int> updatePendingRecordIfRevision(
    StoredRecord record,
    int expectedRevision,
  ) => runDrift(
    () =>
        (_db.update(_db.records)..where(
              (r) =>
                  r.profileId.equals(record.profileId) &
                  r.gameId.equals(record.gameId) &
                  r.topology.equals(record.topology) &
                  r.revision.equals(expectedRevision) &
                  r.pending.equals(true),
            ))
            .write(_recordCompanion(record, includeRevision: false)),
  );

  @override
  Future<int> updatePendingLevelIfRevision(
    StoredLevelResult level,
    int expectedRevision,
  ) => runDrift(
    () =>
        (_db.update(_db.levelResults)..where(
              (r) =>
                  r.profileId.equals(level.profileId) &
                  r.gameId.equals(level.gameId) &
                  r.topology.equals(level.topology) &
                  r.levelId.equals(level.levelId) &
                  r.revision.equals(expectedRevision) &
                  r.pending.equals(true),
            ))
            .write(_levelCompanion(level, includeRevision: false)),
  );

  static Expression<bool> _matchesRecord(
    Records row,
    String profileId,
    GameKey game,
  ) =>
      row.profileId.equals(profileId) &
      row.gameId.equals(game.gameId) &
      row.topology.equals(game.topologyId);

  static Expression<bool> _matchesLevelGame(
    LevelResults row,
    String profileId,
    GameKey game,
  ) =>
      row.profileId.equals(profileId) &
      row.gameId.equals(game.gameId) &
      row.topology.equals(game.topologyId);

  static StoredRecord _toStoredRecord(RecordRow row) => (
    profileId: row.profileId,
    gameId: row.gameId,
    topology: row.topology,
    score: row.score,
    achievedAtMs: row.achievedAt,
    rankedScore: row.rankedScore,
    rankedAchievedAtMs: row.rankedAchievedAt,
    pending: row.pending,
    revision: row.revision,
  );

  static StoredLevelResult _toStoredLevel(LevelResultRow row) => (
    profileId: row.profileId,
    gameId: row.gameId,
    topology: row.topology,
    levelId: row.levelId,
    moves: row.moves,
    stars: row.stars,
    timeMs: row.timeMs,
    score: row.score,
    achievedAtMs: row.achievedAt,
    rankedMoves: row.rankedMoves,
    rankedStars: row.rankedStars,
    rankedTimeMs: row.rankedTimeMs,
    rankedScore: row.rankedScore,
    rankedAchievedAtMs: row.rankedAchievedAt,
    pending: row.pending,
    revision: row.revision,
  );

  static RecordsCompanion _recordCompanion(
    StoredRecord record, {
    required bool includeRevision,
  }) => RecordsCompanion.insert(
    profileId: record.profileId,
    gameId: record.gameId,
    topology: record.topology,
    score: record.score,
    achievedAt: record.achievedAtMs,
    rankedScore: Value(record.rankedScore),
    rankedAchievedAt: Value(record.rankedAchievedAtMs),
    pending: Value(record.pending),
    revision: includeRevision ? Value(record.revision) : const Value.absent(),
  );

  static LevelResultsCompanion _levelCompanion(
    StoredLevelResult level, {
    required bool includeRevision,
  }) => LevelResultsCompanion.insert(
    profileId: level.profileId,
    gameId: level.gameId,
    topology: level.topology,
    levelId: level.levelId,
    moves: level.moves,
    stars: Value(level.stars),
    timeMs: Value(level.timeMs),
    score: Value(level.score),
    achievedAt: level.achievedAtMs,
    rankedMoves: Value(level.rankedMoves),
    rankedStars: Value(level.rankedStars),
    rankedTimeMs: Value(level.rankedTimeMs),
    rankedScore: Value(level.rankedScore),
    rankedAchievedAt: Value(level.rankedAchievedAtMs),
    pending: Value(level.pending),
    revision: includeRevision ? Value(level.revision) : const Value.absent(),
  );
}
