import 'package:hexa_application/hexa_application.dart';

import 'progress_record_mapper.dart';
import 'stores/progress_storage.dart';

/// Sync queue of the device over [ProgressStorage] (ARQ-04 §2, §4, D-49).
final class LocalSyncOutbox implements ISyncOutbox {
  /// Creates a sync outbox backed by [_storage].
  const LocalSyncOutbox(this._storage);

  final ProgressStorage _storage;

  @override
  Future<List<PendingProgress>> pending(ProfileId profile) =>
      _storage.runInTransaction(() async {
        final records = await _storage.readPendingRecords(profile.value);
        final levels = await _storage.readPendingLevels(profile.value);
        final byGame = <GameKey, List<StoredLevelResult>>{};
        for (final row in levels) {
          (byGame[GameKey(row.gameId, row.topology)] ??= []).add(row);
        }
        return [
          for (final row in records)
            PendingProgress(
              GameKey(row.gameId, row.topology),
              recordProgressFrom(row),
              {const ResultKey.record(): row.revision},
            ),
          for (final MapEntry(key: game, value: rows) in byGame.entries)
            PendingProgress(game, levelsProgressFrom(rows), {
              for (final row in rows)
                ResultKey.level(row.levelId): row.revision,
            }),
        ];
      });

  @override
  Future<int> markSent(
    ProfileId profile,
    PendingProgress sent,
    VariantProgress consolidated,
  ) => _storage.runInTransaction(() async {
    var confirmed = 0;
    for (final MapEntry(key: result, value: revision)
        in sent.revisions.entries) {
      confirmed += switch ((result.levelId, consolidated)) {
        (null, final HighScoreProgress record) =>
          await _storage.updatePendingRecordIfRevision(
            storedRecordOf(
              profile,
              sent.game,
              record,
              pending: false,
              revision: revision,
            ),
            revision,
          ),
        (final String levelId, LevelsProgress(:final levels, :final ranked)) =>
          switch (levels[levelId]) {
            final LevelAttempt attempt =>
              await _storage.updatePendingLevelIfRevision(
                storedLevelOf(
                  profile,
                  sent.game,
                  levelId,
                  attempt,
                  ranked[levelId],
                  pending: false,
                  revision: revision,
                ),
                revision,
              ),
            null => 0,
          },
        _ => 0,
      };
    }
    return confirmed;
  });

  @override
  Future<int> keepConfirmed(
    ProfileId profile,
    GameKey game,
    VariantProgress results,
  ) => _storage.runInTransaction(() async {
    switch (results) {
      case final HighScoreProgress record:
        final before = await _storage.readRecord(profile.value, game);
        await _storage.upsertRecord(
          storedRecordOf(
            profile,
            game,
            record,
            pending: false,
            revision: (before?.revision ?? 0) + 1,
          ),
        );
        return 1;
      case LevelsProgress(:final levels, :final ranked):
        final before = {
          for (final row in await _storage.readLevels(profile.value, game))
            row.levelId: row.revision,
        };
        for (final MapEntry(key: levelId, value: attempt) in levels.entries) {
          await _storage.upsertLevel(
            storedLevelOf(
              profile,
              game,
              levelId,
              attempt,
              ranked[levelId],
              pending: false,
              revision: (before[levelId] ?? 0) + 1,
            ),
          );
        }
        return levels.length;
    }
  });
}
