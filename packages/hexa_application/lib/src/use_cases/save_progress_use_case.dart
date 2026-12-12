import '../command_service.dart';
import '../either.dart';
import '../errors.dart';
import '../game_keys.dart';
import '../ports/clock.dart';
import '../ports/profile_repository.dart';
import '../ports/progress_repository.dart';
import '../ports/unit_of_work.dart';
import '../progress.dart';
import '../progress_consolidation.dart';

/// Keeps the result of a finished game or level for the active profile if it
/// improves the saved progress (RF-24, RF-60, RN-COM-80, 83).
///
/// For a record (D-143), the score is kept only if it beats the saved one, or
/// if there is none yet, dated with [_clock]. For a level, the attempt is
/// compared against the saved one with the result's `IProgressModel`. Both go
/// through [ProgressConsolidation], the same consolidation as the server's,
/// so on a tie the result saved first stays (RN-COM-105, D-213). It returns
/// the progress that is kept, new or not.
///
/// Reading, comparing and writing run as one [IUnitOfWork], so a result
/// saved at the same time (by a sync or a guest import) cannot be lost
/// between the read and the write (ARQ-04 §3, D-158).
///
/// Saving the progress also queues it to sync (ARQ-04 §4), so a result
/// that equals the saved one is not written again. The saved game is
/// removed by `ApplyMoveUseCase` when the game ends (D-110).
final class SaveProgressUseCase
    implements ICommandService<GameResult, VariantProgress> {
  /// Keeps the results of the active profile from [_profiles] in [_progress],
  /// dated by [_clock], each one inside a unit of [_unitOfWork].
  SaveProgressUseCase(
    this._progress,
    this._profiles,
    this._clock,
    this._unitOfWork,
  );

  final IProgressRepository _progress;
  final IProfileRepository _profiles;
  final IClock _clock;
  final IUnitOfWork _unitOfWork;

  @override
  Future<Either<AppFailure, VariantProgress>> execute(
    GameResult command,
  ) async => Right(
    await _unitOfWork.run(
      () async => consolidateFor((await _profiles.active()).id, command),
    ),
  );

  /// Merges a result inside the caller's unit, under the game's owner.
  Future<VariantProgress> consolidateFor(
    ProfileId profile,
    GameResult input,
  ) async {
    final saved = await _progress.load(profile, input.game);
    // Exhaustive over both the incoming result and the saved progress shape
    // (D-45).
    final updated = switch ((input, saved)) {
      (
        HighScoreResult(:final score, :final powersUsed),
        final HighScoreProgress? current,
      ) =>
        _mergeRecord(score, powersUsed, current),
      (final LevelCompletedResult result, final LevelsProgress? current) =>
        _mergeLevel(result, current),
      _ => throw StateError('Progress shape mismatch for ${input.game}'),
    };
    if (updated != saved) await _progress.save(profile, input.game, updated);
    return updated;
  }

  HighScoreProgress _mergeRecord(
    int score,
    int powersUsed,
    HighScoreProgress? current,
  ) {
    final achievedAt = _clock.now();
    final result = HighScoreProgress.withRanked(
      score,
      achievedAt,
      ranked: powersUsed == 0 ? (score: score, achievedAt: achievedAt) : null,
    );
    return current == null
        ? result
        : ProgressConsolidation.bestRecord(current, result);
  }

  LevelsProgress _mergeLevel(
    LevelCompletedResult result,
    LevelsProgress? current,
  ) {
    final attempts = {result.levelId: _attemptOf(result)};
    final progress = LevelsProgress(
      attempts,
      ranked: result.powersUsed == 0 ? attempts : {},
    );
    return current == null
        ? progress
        : ProgressConsolidation.bestLevels(current, progress, result.model);
  }

  LevelAttempt _attemptOf(LevelCompletedResult result) => LevelAttempt(
    moves: result.moves,
    stars: result.stars,
    timeMs: result.timeMs,
    score: result.score,
    achievedAt: _clock.now(),
  );
}
