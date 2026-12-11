import '../command_service.dart';
import '../either.dart';
import '../errors.dart';
import '../ports/profile_repository.dart';
import '../ports/saved_game_repository.dart';
import '../ports/settings_repository.dart';
import '../settings.dart';

/// Makes one change in the settings and keeps it for the next time the app
/// opens (RF-03, RF-04, RF-09, RN-COM-110, 111, RN-TOP-30). It returns the
/// settings as they are now.
///
/// The cell shape does not change while the active profile has a game in
/// progress or paused (RN-TOP-31, RN-COM-113).
final class UpdateSettingsUseCase
    implements ICommandService<SettingsChange, Settings> {
  /// Changes the settings kept in [_settings], asking [_savedGames] whether
  /// the active profile of [_profiles] has a game.
  UpdateSettingsUseCase(this._settings, this._savedGames, this._profiles);

  /// The code of the [RuleFailure] of a cell shape that cannot change
  /// because a game is in progress.
  static const cellShapeLocked = 'cell-shape-locked';

  final ISettingsRepository _settings;
  final ISavedGameIndex _savedGames;
  final IProfileRepository _profiles;

  @override
  Future<Either<AppFailure, Settings>> execute(SettingsChange command) async {
    if (command is CellShapeChange) {
      final profile = await _profiles.active();
      if (await _savedGames.savedShapeOf(profile.id) != null) {
        return const Left(RuleFailure(cellShapeLocked));
      }
    }
    final updated = command.applyTo(await _settings.read());
    await _settings.write(updated);
    return Right(updated);
  }
}
