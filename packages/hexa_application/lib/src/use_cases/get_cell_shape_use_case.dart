import '../command_service.dart';
import '../either.dart';
import '../errors.dart';
import '../ports/profile_repository.dart';
import '../ports/saved_game_repository.dart';
import '../ports/settings_repository.dart';
import '../settings.dart';

/// Says which cell shape the app plays with (RF-09, RN-TOP-30, 31).
///
/// While the active profile has a saved game it is the shape of that game,
/// locked, even if the player chose another one with a different profile:
/// so the game can always be continued (D-275). Otherwise it is the one the
/// player chose, if any.
final class GetCellShapeUseCase
    implements ICommandService<(), CellShapeChoice> {
  /// Reads the choice from [_settings] and the saved game of the active
  /// profile of [_profiles] from [_savedGames].
  GetCellShapeUseCase(this._settings, this._savedGames, this._profiles);

  final ISettingsRepository _settings;
  final ISavedGameIndex _savedGames;
  final IProfileRepository _profiles;

  @override
  Future<Either<AppFailure, CellShapeChoice>> execute(() command) async {
    final profile = await _profiles.active();
    final saved = await _savedGames.savedShapeOf(profile.id);
    if (saved != null) return Right(CellShapeChoice(saved, locked: true));
    final chosen = (await _settings.read()).cellShape;
    return Right(CellShapeChoice(chosen, locked: false));
  }
}
