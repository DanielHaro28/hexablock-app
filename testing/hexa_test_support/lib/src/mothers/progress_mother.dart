import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';

import 'level_mother.dart';

/// Valid progress for the tests, built in one place (D-176; Khorikov,
/// p. 45).
///
/// Every value has a default, so a test only names the data it is about.
/// What was saved before a test is dated [earlier]; what a test saves is
/// dated [now], the time the Testing APIs start their clock at.
abstract final class ProgressMother {
  /// The game and shape of the progress of the tests: the fake game of
  /// [LevelMother], since this package names no variant (RNF-04).
  static const game = GameKey(LevelMother.gameId, LevelMother.topology);

  /// The same game as [game], played on another cell shape (D-27).
  static const otherShape = GameKey(LevelMother.gameId, 'other-shape');

  /// Another game, on the shape of [game].
  static const otherGame = GameKey('other-game', LevelMother.topology);

  /// When the progress that a test starts with was achieved.
  static final DateTime earlier = DateTime.utc(2026, 11, 20, 9);

  /// The time the Testing APIs start their clock at.
  static final DateTime now = DateTime.utc(2026, 11, 24, 18, 30);

  /// A record of [score] points, achieved [at] ([earlier] by default).
  static HighScoreProgress record({
    int score = 100,
    DateTime? at,
    ScoreRecord? ranked,
  }) => ranked == null
      ? HighScoreProgress(score, at ?? earlier)
      : HighScoreProgress.withRanked(score, at ?? earlier, ranked: ranked);

  /// An attempt at a level in [moves] moves, achieved [at] ([earlier] by
  /// default), with the stars, time and score of the variant if it has
  /// them.
  static LevelAttempt attempt({
    int moves = 3,
    int? stars,
    int? timeMs,
    int? score,
    DateTime? at,
  }) => LevelAttempt(
    moves: moves,
    stars: stars,
    timeMs: timeMs,
    score: score,
    achievedAt: at ?? earlier,
  );

  /// The progress of a game played by levels: the best attempt of each one.
  static LevelsProgress levels(
    Map<String, LevelAttempt> attempts, {
    Map<String, LevelAttempt>? ranked,
  }) => LevelsProgress(attempts, ranked: ranked);

  /// The time of an attempt without one: longer than any game.
  static const _noTime = 1 << 52;

  /// A rule of the best attempt that only counts moves: fewer is better.
  static final IProgressModel<LevelAttempt> fewestMoves = CriteriaProgressModel(
    [Criterion.fewer((LevelAttempt attempt) => attempt.moves)],
  );

  /// A rule of the best attempt by more stars, then less time, then fewer
  /// moves: the one of E-COM-2, without naming its variant (RNF-04). An
  /// attempt without stars or time compares as the worst, as in the rule
  /// the app registers, never as the best.
  static final IProgressModel<LevelAttempt> byStarsTimeMoves =
      CriteriaProgressModel([
        Criterion.more((LevelAttempt attempt) => attempt.stars ?? 0),
        Criterion.fewer((LevelAttempt attempt) => attempt.timeMs ?? _noTime),
        Criterion.fewer((LevelAttempt attempt) => attempt.moves),
      ]);
}
