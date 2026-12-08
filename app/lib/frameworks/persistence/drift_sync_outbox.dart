import 'package:drift/drift.dart';
import 'package:hexa_application/hexa_application.dart';

import 'app_database.dart';
import 'drift_error.dart';

/// The sync queue of the device over the `pending` and `revision` columns
/// of `records` and `level_results` (ARQ-04 §2 and §4, D-49).
///
/// `DriftProgressRepository.save` marks a result of an account as pending
/// and moves its revision; this outbox lists those results and, once the
/// server answers, keeps what it consolidated and clears the mark of each
/// result whose revision did not move in the meantime. That write and the
/// check of the revision are one `UPDATE … WHERE revision = …`, so a result
/// the player improved while the request travelled is never overwritten:
/// it keeps its newer value and stays pending (ARQ-04 §4, step 3). The
/// revision does not move when the answer is kept: it counts the changes
/// of the device, and the answer is not one.
///
/// What the download at sign-in takes from the server (RN-COM-90) is
/// written with `keepConfirmed`: without the mark, and moving the revision,
/// so an answer to a sync that left before it cannot overwrite it.
final class DriftSyncOutbox implements ISyncOutbox {
  /// The outbox over [_db].
  const DriftSyncOutbox(this._db);

  final AppDatabase _db;

  @override
  Future<List<PendingProgress>> pending(ProfileId profile) => runDrift(
    () => _db.transaction(() async {
      final records =
          await (_db.select(_db.records)
                ..where(
                  (row) =>
                      row.profileId.equals(profile.value) &
                      row.pending.equals(true),
                )
                ..orderBy([
                  (row) => OrderingTerm(expression: row.gameId),
                  (row) => OrderingTerm(expression: row.topology),
                ]))
              .get();
      final levels =
          await (_db.select(_db.levelResults)
                ..where(
                  (row) =>
                      row.profileId.equals(profile.value) &
                      row.pending.equals(true),
                )
                ..orderBy([
                  (row) => OrderingTerm(expression: row.gameId),
                  (row) => OrderingTerm(expression: row.topology),
                  (row) => OrderingTerm(expression: row.levelId),
                ]))
              .get();
      final byGame = <GameKey, List<LevelResultRow>>{};
      for (final row in levels) {
        (byGame[GameKey(row.gameId, row.topology)] ??= []).add(row);
      }
      return [
        for (final row in records)
          PendingProgress(
            GameKey(row.gameId, row.topology),
            HighScoreProgress(row.score, _instantOf(row.achievedAt)),
            {const ResultKey.record(): row.revision},
          ),
        for (final MapEntry(key: game, value: rows) in byGame.entries)
          PendingProgress(
            game,
            LevelsProgress({
              for (final row in rows) row.levelId: _attempt(row),
            }),
            {
              for (final row in rows)
                ResultKey.level(row.levelId): row.revision,
            },
          ),
      ];
    }),
  );

  @override
  Future<int> markSent(
    ProfileId profile,
    PendingProgress sent,
    VariantProgress consolidated,
  ) => runDrift(
    () => _db.transaction(() async {
      var confirmed = 0;
      for (final MapEntry(key: result, value: revision)
          in sent.revisions.entries) {
        confirmed += switch ((result.levelId, consolidated)) {
          (null, final HighScoreProgress record) => await _keepRecord(
            profile,
            sent.game,
            revision,
            record,
          ),
          (final String levelId, LevelsProgress(:final levels)) =>
            switch (levels[levelId]) {
              final LevelAttempt attempt => await _keepLevel(
                profile,
                sent.game,
                levelId,
                revision,
                attempt,
              ),
              null => 0,
            },
          _ => 0,
        };
      }
      return confirmed;
    }),
  );

  @override
  Future<int> keepConfirmed(
    ProfileId profile,
    GameKey game,
    VariantProgress results,
  ) => runDrift(
    () => _db.transaction(() async {
      switch (results) {
        case HighScoreProgress(:final score, :final achievedAt):
          final before =
              await (_db.select(_db.records)..where(
                    (row) =>
                        row.profileId.equals(profile.value) &
                        row.gameId.equals(game.gameId) &
                        row.topology.equals(game.topologyId),
                  ))
                  .getSingleOrNull();
          await _db
              .into(_db.records)
              .insertOnConflictUpdate(
                RecordsCompanion.insert(
                  profileId: profile.value,
                  gameId: game.gameId,
                  topology: game.topologyId,
                  score: score,
                  achievedAt: _millisOf(achievedAt),
                  pending: const Value(false),
                  revision: Value((before?.revision ?? 0) + 1),
                ),
              );
          return 1;
        case LevelsProgress(:final levels):
          final before = {
            for (final row
                in await (_db.select(_db.levelResults)..where(
                      (row) =>
                          row.profileId.equals(profile.value) &
                          row.gameId.equals(game.gameId) &
                          row.topology.equals(game.topologyId),
                    ))
                    .get())
              row.levelId: row.revision,
          };
          for (final MapEntry(key: levelId, value: attempt) in levels.entries) {
            await _db
                .into(_db.levelResults)
                .insertOnConflictUpdate(
                  LevelResultsCompanion.insert(
                    profileId: profile.value,
                    gameId: game.gameId,
                    topology: game.topologyId,
                    levelId: levelId,
                    stars: Value(attempt.stars),
                    timeMs: Value(attempt.timeMs),
                    moves: attempt.moves,
                    score: Value(attempt.score),
                    achievedAt: _millisOf(attempt.achievedAt),
                    pending: const Value(false),
                    revision: Value((before[levelId] ?? 0) + 1),
                  ),
                );
          }
          return levels.length;
      }
    }),
  );

  /// Keeps [record] and clears the mark if the record of [profile] in
  /// [game] is still pending at [revision]; gives how many rows changed. A
  /// row already confirmed is not counted again, even at the same revision.
  Future<int> _keepRecord(
    ProfileId profile,
    GameKey game,
    int revision,
    HighScoreProgress record,
  ) =>
      (_db.update(_db.records)..where(
            (row) =>
                row.profileId.equals(profile.value) &
                row.gameId.equals(game.gameId) &
                row.topology.equals(game.topologyId) &
                row.revision.equals(revision) &
                row.pending.equals(true),
          ))
          .write(
            RecordsCompanion(
              score: Value(record.score),
              achievedAt: Value(_millisOf(record.achievedAt)),
              pending: const Value(false),
            ),
          );

  /// Keeps [attempt] and clears the mark if level [levelId] of [profile]
  /// in [game] is still pending at [revision]; gives how many rows
  /// changed.
  Future<int> _keepLevel(
    ProfileId profile,
    GameKey game,
    String levelId,
    int revision,
    LevelAttempt attempt,
  ) =>
      (_db.update(_db.levelResults)..where(
            (row) =>
                row.profileId.equals(profile.value) &
                row.gameId.equals(game.gameId) &
                row.topology.equals(game.topologyId) &
                row.levelId.equals(levelId) &
                row.revision.equals(revision) &
                row.pending.equals(true),
          ))
          .write(
            LevelResultsCompanion(
              stars: Value(attempt.stars),
              timeMs: Value(attempt.timeMs),
              moves: Value(attempt.moves),
              score: Value(attempt.score),
              achievedAt: Value(_millisOf(attempt.achievedAt)),
              pending: const Value(false),
            ),
          );

  static LevelAttempt _attempt(LevelResultRow row) => LevelAttempt(
    moves: row.moves,
    stars: row.stars,
    timeMs: row.timeMs,
    score: row.score,
    achievedAt: _instantOf(row.achievedAt),
  );

  static DateTime _instantOf(int millis) =>
      DateTime.fromMillisecondsSinceEpoch(millis, isUtc: true);

  static int _millisOf(DateTime instant) =>
      instant.toUtc().millisecondsSinceEpoch;
}
