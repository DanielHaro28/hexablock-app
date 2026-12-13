import 'package:hexa_application/hexa_application.dart';

import 'stores/progress_storage.dart';

/// Shared pure-Dart conversion between [ProgressStorage] records and domain
/// progress models, used by both `LocalProgressRepository` and
/// `LocalSyncOutbox` (DRY).
HighScoreProgress recordProgressFrom(StoredRecord row) {
  final ranked = switch ((row.rankedScore, row.rankedAchievedAtMs)) {
    (final score?, final achievedAtMs?) => (
      score: score,
      achievedAt: instantFromMs(achievedAtMs),
    ),
    _ => null,
  };
  return HighScoreProgress.withRanked(
    row.score,
    instantFromMs(row.achievedAtMs),
    ranked: ranked,
  );
}

/// Converts [rows] into a [LevelsProgress] including any ranked attempts.
LevelsProgress levelsProgressFrom(Iterable<StoredLevelResult> rows) {
  final levels = <String, LevelAttempt>{};
  final ranked = <String, LevelAttempt>{};
  for (final row in rows) {
    levels[row.levelId] = levelAttemptFrom(row);
    if (rankedAttemptFrom(row) case final attempt?) {
      ranked[row.levelId] = attempt;
    }
  }
  return LevelsProgress(levels, ranked: ranked);
}

/// Converts the overall best attempt of [row].
LevelAttempt levelAttemptFrom(StoredLevelResult row) => LevelAttempt(
  moves: row.moves,
  stars: row.stars,
  timeMs: row.timeMs,
  score: row.score,
  achievedAt: instantFromMs(row.achievedAtMs),
);

/// Converts the best attempt without powers of [row], if present.
LevelAttempt? rankedAttemptFrom(StoredLevelResult row) =>
    switch ((row.rankedMoves, row.rankedAchievedAtMs)) {
      (final moves?, final achievedAtMs?) => LevelAttempt(
        moves: moves,
        stars: row.rankedStars,
        timeMs: row.rankedTimeMs,
        score: row.rankedScore,
        achievedAt: instantFromMs(achievedAtMs),
      ),
      _ => null,
    };

/// Converts [progress] into a [StoredRecord] for [profile] and [game].
StoredRecord storedRecordOf(
  ProfileId profile,
  GameKey game,
  HighScoreProgress progress, {
  required bool pending,
  required int revision,
}) => (
  profileId: profile.value,
  gameId: game.gameId,
  topology: game.topologyId,
  score: progress.score,
  achievedAtMs: progress.achievedAt.millisecondsSinceEpoch,
  rankedScore: progress.ranked?.score,
  rankedAchievedAtMs: progress.ranked?.achievedAt.millisecondsSinceEpoch,
  pending: pending,
  revision: revision,
);

/// Converts [attempt] and optional [ranked] into a [StoredLevelResult].
StoredLevelResult storedLevelOf(
  ProfileId profile,
  GameKey game,
  String levelId,
  LevelAttempt attempt,
  LevelAttempt? ranked, {
  required bool pending,
  required int revision,
}) => (
  profileId: profile.value,
  gameId: game.gameId,
  topology: game.topologyId,
  levelId: levelId,
  moves: attempt.moves,
  stars: attempt.stars,
  timeMs: attempt.timeMs,
  score: attempt.score,
  achievedAtMs: attempt.achievedAt.millisecondsSinceEpoch,
  rankedMoves: ranked?.moves,
  rankedStars: ranked?.stars,
  rankedTimeMs: ranked?.timeMs,
  rankedScore: ranked?.score,
  rankedAchievedAtMs: ranked?.achievedAt.millisecondsSinceEpoch,
  pending: pending,
  revision: revision,
);

/// Converts UTC milliseconds since epoch into a UTC [DateTime].
DateTime instantFromMs(int millis) =>
    DateTime.fromMillisecondsSinceEpoch(millis, isUtc: true);
