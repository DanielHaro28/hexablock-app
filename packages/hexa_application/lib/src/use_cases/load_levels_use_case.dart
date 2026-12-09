import '../command_service.dart';
import '../either.dart';
import '../errors.dart';
import '../game_keys.dart';
import '../level.dart';
import '../ports/level_repository.dart';
import '../ports/profile_repository.dart';
import '../ports/progress_repository.dart';
import '../progress.dart';

/// The list of the level selection of a game (RF-02, RN-HS-72, RN-HF-72):
/// its levels in order, each with where it stands for the active profile.
///
/// It joins the bundled and the downloaded levels (RN-COM-72) and marks as
/// completed the ones the active profile completed, by id, whatever their
/// version (RN-COM-74), with the stars of their best attempt if it has them
/// (RN-HF-72). The first level by order is always available, and
/// so is the one after a completed level; the rest are locked, each with
/// the level before it as the one that opens it (RN-COM-73).
/// A completed level is never locked again, since progress is never
/// deleted. The same rule serves every variant played by levels: it knows
/// no variant and never reads a level's section (RNF-07, D-185).
final class LoadLevelsUseCase
    implements ICommandService<GameKey, List<LevelSummary>> {
  /// Reads the levels from [_levels] and the progress of the active profile
  /// of [_profiles] from [_progress].
  LoadLevelsUseCase(this._levels, this._progress, this._profiles);

  final ILevelRepository _levels;
  final IProgressRepository _progress;
  final IProfileRepository _profiles;

  @override
  Future<Either<AppFailure, List<LevelSummary>>> execute(
    GameKey command,
  ) async {
    final levels = joinLevels(
      await _levels.bundled(command),
      await _levels.downloaded(command),
    );
    final profile = await _profiles.active();
    final completed = switch (await _progress.load(profile.id, command)) {
      LevelsProgress(:final levels) => levels,
      HighScoreProgress() || null => const <String, LevelAttempt>{},
    };
    return Right(
      List.unmodifiable([
        for (final (index, level) in levels.indexed)
          switch (completed[level.id]) {
            final best? => LevelSummary(
              level,
              LevelStatus.completed,
              stars: best.stars,
            ),
            _ when index == 0 || completed.containsKey(levels[index - 1].id) =>
              LevelSummary(level, LevelStatus.available),
            _ => LevelSummary(
              level,
              LevelStatus.locked,
              unlockedBy: levels[index - 1],
            ),
          },
      ]),
    );
  }
}
