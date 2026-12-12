/// The consolidation of the progress: how two versions of the same
/// progress become one (RN-COM-83, 84, 105, D-213).
library;

import 'package:hexa_engine/hexa_engine.dart';

import 'progress.dart';

/// Combines two versions of the progress of one game and shape (the device
/// and the server, or the guest and the account): the levels completed are
/// the union, the record is the maximum and the best attempt of each level
/// is the better of the two by the variant's rule, taken whole (RN-COM-83).
///
/// When two results tie in every criterion, the one achieved first wins
/// (RN-COM-105), so the answer does not depend on the order of the
/// arguments, and consolidating the answer again changes nothing
/// (RN-COM-84). It gives the same result as `progress-consolidator.ts` in
/// `hexablock-api` (E-COM-2, D-213).
///
/// It is the only consolidation of the app: the download at sign-in, the
/// import of the guest's progress and `SaveProgressUseCase` use it
/// (D-213).
abstract final class ProgressConsolidation {
  /// [a] and [b] consolidated; [model] compares the attempts of a game
  /// played by levels.
  ///
  /// Throws an [ArgumentError] if [a] and [b] have different shapes, or if
  /// they are levels and there is no [model]: neither can be consolidated.
  static VariantProgress of(
    VariantProgress a,
    VariantProgress b, {
    IProgressModel<LevelAttempt>? model,
  }) => switch ((a, b)) {
    (final HighScoreProgress a, final HighScoreProgress b) => bestRecord(a, b),
    (final LevelsProgress a, final LevelsProgress b) => bestLevels(
      a,
      b,
      model ?? (throw ArgumentError.notNull('model')),
    ),
    _ => throw ArgumentError.value(
      b,
      'b',
      'has a different shape than ${a.runtimeType}',
    ),
  };

  /// The levels of [a] and of [b], each with the better of its two attempts
  /// by [model] (RN-COM-83).
  static LevelsProgress bestLevels(
    LevelsProgress a,
    LevelsProgress b,
    IProgressModel<LevelAttempt> model,
  ) => LevelsProgress(
    _mergeAttempts(a.levels, b.levels, model),
    ranked: _mergeAttempts(a.ranked, b.ranked, model),
  );

  static Map<String, LevelAttempt> _mergeAttempts(
    Map<String, LevelAttempt> a,
    Map<String, LevelAttempt> b,
    IProgressModel<LevelAttempt> model,
  ) => {
    ...a,
    for (final MapEntry(key: levelId, value: attempt) in b.entries)
      levelId: switch (a[levelId]) {
        final other? => bestAttempt(other, attempt, model),
        null => attempt,
      },
  };

  /// The better of [a] and [b] by [model], whole; on a tie, the one
  /// achieved first (RN-COM-105), and [a] if that ties too.
  static LevelAttempt bestAttempt(
    LevelAttempt a,
    LevelAttempt b,
    IProgressModel<LevelAttempt> model,
  ) {
    final order = model.compare(a, b);
    if (order != 0) return order < 0 ? a : b;
    return b.achievedAt.isBefore(a.achievedAt) ? b : a;
  }

  /// The highest overall and ranked scores from [a] and [b], compared
  /// separately. For each tie, the score achieved first wins (RN-COM-105).
  static HighScoreProgress bestRecord(
    HighScoreProgress a,
    HighScoreProgress b,
  ) {
    final best = _bestScore(a.best, b.best);
    final ranked = switch ((a.ranked, b.ranked)) {
      (final a?, final b?) => _bestScore(a, b),
      (final a, final b) => a ?? b,
    };
    return HighScoreProgress.withRanked(
      best.score,
      best.achievedAt,
      ranked: ranked,
    );
  }

  static ScoreRecord _bestScore(ScoreRecord a, ScoreRecord b) {
    if (a.score != b.score) return a.score > b.score ? a : b;
    return b.achievedAt.isBefore(a.achievedAt) ? b : a;
  }
}
