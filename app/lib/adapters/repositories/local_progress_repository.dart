import 'package:hexa_application/hexa_application.dart';

import 'progress_record_mapper.dart';
import 'stores/progress_storage.dart';

/// Persists variant progress over [ProgressStorage] (ARQ-04 §2, RN-COM-80,
/// RN-COM-81, RNF-35).
final class LocalProgressRepository implements IProgressRepository {
  /// Creates a progress repository backed by [_storage].
  const LocalProgressRepository(this._storage);

  final ProgressStorage _storage;

  @override
  Future<VariantProgress?> load(ProfileId profile, GameKey game) async {
    final record = await _storage.readRecord(profile.value, game);
    if (record != null) return recordProgressFrom(record);

    final levelRows = await _storage.readLevels(profile.value, game);
    return levelRows.isEmpty ? null : levelsProgressFrom(levelRows);
  }

  @override
  Future<Map<GameKey, VariantProgress>> all(ProfileId profile) =>
      _storage.runInTransaction(() async {
        final data = await _storage.readAllForProfile(profile.value);
        final levelsByGame = <GameKey, List<StoredLevelResult>>{};
        for (final row in data.levels) {
          (levelsByGame[GameKey(row.gameId, row.topology)] ??= []).add(row);
        }
        return {
          for (final MapEntry(key: game, value: rows) in levelsByGame.entries)
            game: levelsProgressFrom(rows),
          for (final row in data.records)
            GameKey(row.gameId, row.topology): recordProgressFrom(row),
        };
      });

  @override
  Future<void> remove(ProfileId profile, GameKey game) =>
      _storage.removeGame(profile.value, game);

  @override
  Future<void> save(
    ProfileId profile,
    GameKey game,
    VariantProgress progress,
  ) => _storage.runInTransaction(() async {
    // Guest progress stays strictly local and never enters the sync queue
    // (RN-COM-81, RN-COM-107, D-49, D-209).
    final isPending = profile != ProfileId.guest;
    switch (progress) {
      case final HighScoreProgress record:
        final existing = await _storage.readRecord(profile.value, game);
        if (existing != null &&
            existing.score == record.score &&
            existing.achievedAtMs == record.achievedAt.millisecondsSinceEpoch &&
            existing.rankedScore == record.ranked?.score &&
            existing.rankedAchievedAtMs ==
                record.ranked?.achievedAt.millisecondsSinceEpoch) {
          return;
        }
        await _storage.upsertRecord(
          storedRecordOf(
            profile,
            game,
            record,
            pending: isPending,
            revision: (existing?.revision ?? 0) + 1,
          ),
        );
      case LevelsProgress(:final levels, :final ranked):
        final existingRows = await _storage.readLevels(profile.value, game);
        final existingById = {for (final row in existingRows) row.levelId: row};
        for (final entry in levels.entries) {
          final attempt = entry.value;
          final previous = existingById[entry.key];
          final rankedAttempt = ranked[entry.key];
          if (previous != null &&
              _sameAttempt(levelAttemptFrom(previous), attempt) &&
              _sameAttempt(rankedAttemptFrom(previous), rankedAttempt)) {
            continue;
          }
          await _storage.upsertLevel(
            storedLevelOf(
              profile,
              game,
              entry.key,
              attempt,
              rankedAttempt,
              pending: isPending,
              revision: (previous?.revision ?? 0) + 1,
            ),
          );
        }
    }
  });

  static bool _sameAttempt(LevelAttempt? stored, LevelAttempt? incoming) {
    if (stored == null || incoming == null) return stored == incoming;
    return stored.moves == incoming.moves &&
        stored.stars == incoming.stars &&
        stored.timeMs == incoming.timeMs &&
        stored.score == incoming.score &&
        stored.achievedAt.millisecondsSinceEpoch ==
            incoming.achievedAt.millisecondsSinceEpoch;
  }
}
