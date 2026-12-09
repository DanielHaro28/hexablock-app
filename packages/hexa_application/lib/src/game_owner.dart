import 'game_keys.dart';
import 'ports/profile_repository.dart';

/// Whose game is being played: the profile that was active when it
/// started (H-01, D-243).
///
/// One is built per game screen, around its [game]. `StartGameUseCase`
/// reads the active profile with [resolve] each time a game starts; the
/// use cases of the game that is being played (move, undo, pause, keep
/// playing, leave) save it under [key] without reading it again. So a move
/// waits for no read of the device, a save and a removal keep their order
/// (D-37, D-110), and a game stays with the profile that started it.
final class GameOwner {
  /// The owner of the games of [game], read from [_profiles].
  GameOwner(this._profiles, this.game);

  final IProfileRepository _profiles;

  /// Which variant and cell shape.
  final GameKey game;

  SavedGameKey? _key;

  /// Reads the active profile, which owns the game that starts now, and
  /// gives the key of its saved game.
  Future<SavedGameKey> resolve() async =>
      _key = await _profiles.savedGameKey(game);

  /// The key of the saved game of the profile that started the game.
  ///
  /// Throws a [StateError] before [resolve]: a game is always started
  /// before it is played.
  SavedGameKey get key =>
      _key ?? (throw StateError('the game has not started: call resolve'));
}
