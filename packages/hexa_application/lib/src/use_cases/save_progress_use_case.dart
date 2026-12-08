import '../command_service.dart';
import '../either.dart';
import '../errors.dart';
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
  ) async => Right(await _unitOfWork.run(() => _consolidate(command)));

  Future<VariantProgress> _consolidate(GameResult input) async {
    final profile = (await _profiles.active()).id;
    final saved = await _progress.load(profile, input.game);
    // Exhaustive over both the incoming result and the saved progress shape
    // (D-45).
    switch ((input, saved)) {
      case (
        HighScoreResult(:final game, :final score),
        final HighScoreProgress? current,
      ):
        final record = HighScoreProgress(score, _clock.now());
        // Compared by value with the saved one: one that equals it is not
        // written again, so it is not queued to sync again either.
        if (current != null &&
            ProgressConsolidation.bestRecord(current, record) == current) {
          return current;
        }
        await _progress.save(profile, game, record);
        return record;
      case (final LevelCompletedResult result, final LevelsProgress? current):
        final attempt = _attemptOf(result);
        final existing = current?.levels[result.levelId];
        if (current != null &&
            existing != null &&
            ProgressConsolidation.bestAttempt(
                  existing,
                  attempt,
                  result.model,
                ) ==
                existing) {
          return current;
        }
        final updated = LevelsProgress({
          ...?current?.levels,
          result.levelId: attempt,
        });
        await _progress.save(profile, result.game, updated);
        return updated;
      case (HighScoreResult(), LevelsProgress()) ||
          (LevelCompletedResult(), HighScoreProgress()):
        throw StateError('Progress shape mismatch for ${input.game}');
    }
  }

  LevelAttempt _attemptOf(LevelCompletedResult result) => LevelAttempt(
    moves: result.moves,
    stars: result.stars,
    timeMs: result.timeMs,
    score: result.score,
    achievedAt: _clock.now(),
  );
}
