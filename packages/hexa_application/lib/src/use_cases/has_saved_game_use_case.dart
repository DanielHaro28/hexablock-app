import '../command_service.dart';
import '../either.dart';
import '../errors.dart';
import '../game_keys.dart';
import '../ports/profile_repository.dart';
import '../ports/saved_game_repository.dart';

/// Says whether a game can be continued, so the home screen offers it
/// (RN-COM-34, DIS-11, D-218).
final class HasSavedGameUseCase implements ICommandService<GameKey, bool> {
  /// Asks [_savedGames] for the game of the active profile in [_profiles]
  /// (D-243).
  HasSavedGameUseCase(this._savedGames, this._profiles);

  final ISavedGameIndex _savedGames;
  final IProfileRepository _profiles;

  @override
  Future<Either<AppFailure, bool>> execute(GameKey command) async =>
      Right(await _savedGames.contains(await _profiles.savedGameKey(command)));
}
