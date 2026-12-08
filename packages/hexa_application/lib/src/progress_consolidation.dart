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
    (LevelsProgress(levels: final a), LevelsProgress(levels: final b)) =>
      LevelsProgress({
        for (final levelId in {...a.keys, ...b.keys})
          levelId: switch ((a[levelId], b[levelId])) {
            (final first?, final second?) => bestAttempt(
              first,
              second,
              model ??
                  (throw ArgumentError.notNull('model of the best attempt')),
            ),
            (final only?, null) || (null, final only?) => only,
            (null, null) => throw StateError('unreachable: $levelId'),
          },
      }),
    _ => throw ArgumentError.value(
      b,
      'b',
      'has a different shape than ${a.runtimeType}',
    ),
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

  /// The higher of [a] and [b]; on a tie, the one achieved first
  /// (RN-COM-105), and [a] if that ties too.
  static HighScoreProgress bestRecord(
    HighScoreProgress a,
    HighScoreProgress b,
  ) {
    if (a.score != b.score) return a.score > b.score ? a : b;
    return b.achievedAt.isBefore(a.achievedAt) ? b : a;
  }
}
