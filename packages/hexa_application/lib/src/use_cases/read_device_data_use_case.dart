import '../command_service.dart';
import '../either.dart';
import '../errors.dart';
import '../ports/profile_repository.dart';
import '../ports/progress_repository.dart';
import '../ports/saved_game_repository.dart';
import '../ports/settings_repository.dart';
import '../ports/theme_repository.dart';
import '../settings.dart';

/// Reads what the device keeps and the home screen needs, so the app knows
/// whether it can open with the data of the player (PRG-05, RN-COM-114).
///
/// It returns the settings, so the loading screen speaks the chosen language.
/// It only reads: if anything cannot be read, the error of the adapter goes
/// through (D-39) and the app offers to try again instead of writing over
/// what it could not read (RNF-35).
final class ReadDeviceDataUseCase implements ICommandService<(), Settings> {
  /// Reads the data of the device from these repositories.
  ReadDeviceDataUseCase(
    this._settings,
    this._profiles,
    this._progress,
    this._savedGames,
    this._themes,
  );

  final ISettingsRepository _settings;
  final IProfileRepository _profiles;
  final IProgressRepository _progress;
  final ISavedGameIndex _savedGames;
  final IThemeRepository _themes;

  @override
  Future<Either<AppFailure, Settings>> execute(() command) async {
    final settings = await _settings.read();
    final profile = (await _profiles.active()).id;
    await _progress.all(profile);
    await _savedGames.savedShapeOf(profile);
    await _themes.themeOf(profile);
    return Right(settings);
  }
}
