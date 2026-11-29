import 'package:hexa_application/hexa_application.dart';

/// Valid progress for the tests, built in one place (D-176; Khorikov,
/// p. 45).
///
/// Every value has a default, so a test only names the data it is about.
/// What was saved before a test is dated [earlier]; what a test saves is
/// dated [now], the time the Testing APIs start their clock at.
abstract final class ProgressMother {
  /// When the progress that a test starts with was achieved.
  static final DateTime earlier = DateTime.utc(2026, 11, 20, 9);

  /// The time the Testing APIs start their clock at.
  static final DateTime now = DateTime.utc(2026, 11, 24, 18, 30);

  /// A record of [score] points, achieved [at] ([earlier] by default).
  static HighScoreProgress record({int score = 100, DateTime? at}) =>
      HighScoreProgress(score, at ?? earlier);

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
  static LevelsProgress levels(Map<String, LevelAttempt> attempts) =>
      LevelsProgress(attempts);
}
