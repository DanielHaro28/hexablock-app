import '../command_service.dart';
import '../either.dart';
import '../errors.dart';
import '../game_keys.dart';
import '../ports/saved_game_repository.dart';

/// Says whether a game can be continued, so the home screen offers it
/// (RN-COM-34, DIS-11, D-218).
final class HasSavedGameUseCase implements ICommandService<SavedGameKey, bool> {
  /// Asks [_savedGames].
  HasSavedGameUseCase(this._savedGames);

  final ISavedGameIndex _savedGames;

  @override
  Future<Either<AppFailure, bool>> execute(SavedGameKey command) async =>
      Right(await _savedGames.contains(command));
}
