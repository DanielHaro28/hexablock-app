import 'package:drift/drift.dart';
import 'package:hexa_application/hexa_application.dart';

import 'app_database.dart';

/// Converts a record row, including its optional score without powers.
HighScoreProgress recordProgressOf(RecordRow row) {
  final ranked = switch ((row.rankedScore, row.rankedAchievedAt)) {
    (final score?, final achievedAt?) => (
      score: score,
      achievedAt: _instant(achievedAt),
    ),
    _ => null,
  };
  return HighScoreProgress.withRanked(
    row.score,
    _instant(row.achievedAt),
    ranked: ranked,
  );
}

/// Converts completed level rows and their optional attempts without powers.
LevelsProgress levelsProgressOf(Iterable<LevelResultRow> rows) {
  final levels = <String, LevelAttempt>{};
  final ranked = <String, LevelAttempt>{};
  for (final row in rows) {
    levels[row.levelId] = levelAttemptOf(row);
    if (rankedAttemptOf(row) case final attempt?) {
      ranked[row.levelId] = attempt;
    }
  }
  return LevelsProgress(levels, ranked: ranked);
}

/// Converts the overall best attempt on a row.
LevelAttempt levelAttemptOf(LevelResultRow row) => LevelAttempt(
  moves: row.moves,
  stars: row.stars,
  timeMs: row.timeMs,
  score: row.score,
  achievedAt: _instant(row.achievedAt),
);

/// Converts the best attempt without powers on a row, if there is one.
LevelAttempt? rankedAttemptOf(LevelResultRow row) =>
    switch ((row.rankedMoves, row.rankedAchievedAt)) {
      (final moves?, final achievedAt?) => LevelAttempt(
        moves: moves,
        stars: row.rankedStars,
        timeMs: row.rankedTimeMs,
        score: row.rankedScore,
        achievedAt: _instant(achievedAt),
      ),
      _ => null,
    };

/// Writes both record values together. A null revision leaves it untouched.
RecordsCompanion recordRowOf(
  ProfileId profile,
  GameKey game,
  HighScoreProgress progress, {
  required bool pending,
  int? revision,
}) => RecordsCompanion.insert(
  profileId: profile.value,
  gameId: game.gameId,
  topology: game.topologyId,
  score: progress.score,
  achievedAt: _millis(progress.achievedAt),
  rankedScore: Value(progress.ranked?.score),
  rankedAchievedAt: Value(_millisOrNull(progress.ranked?.achievedAt)),
  pending: Value(pending),
  revision: Value.absentIfNull(revision),
);

/// Writes both level attempts together. A null revision leaves it untouched.
LevelResultsCompanion levelRowOf(
  ProfileId profile,
  GameKey game,
  String levelId,
  LevelAttempt attempt,
  LevelAttempt? ranked, {
  required bool pending,
  int? revision,
}) => LevelResultsCompanion.insert(
  profileId: profile.value,
  gameId: game.gameId,
  topology: game.topologyId,
  levelId: levelId,
  moves: attempt.moves,
  stars: Value(attempt.stars),
  timeMs: Value(attempt.timeMs),
  score: Value(attempt.score),
  achievedAt: _millis(attempt.achievedAt),
  rankedMoves: Value(ranked?.moves),
  rankedStars: Value(ranked?.stars),
  rankedTimeMs: Value(ranked?.timeMs),
  rankedScore: Value(ranked?.score),
  rankedAchievedAt: Value(_millisOrNull(ranked?.achievedAt)),
  pending: Value(pending),
  revision: Value.absentIfNull(revision),
);

DateTime _instant(int millis) =>
    DateTime.fromMillisecondsSinceEpoch(millis, isUtc: true);

int _millis(DateTime instant) => instant.millisecondsSinceEpoch;

int? _millisOrNull(DateTime? instant) => instant?.millisecondsSinceEpoch;
