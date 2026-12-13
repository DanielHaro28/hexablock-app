import 'command_service.dart';
import 'either.dart';
import 'errors.dart';
import 'game_keys.dart';
import 'ports/profile_repository.dart';

/// Whose game is being played: the profile that was active when it
/// started (H-01, D-243).
///
/// One is built per game screen, around its [game]. `StartGameUseCase`
/// reads the active profile with [resolve] when the screen starts; the
/// use cases of the game that is being played (move, undo, pause, keep
/// playing, leave) save it under [key] without reading it again. So a move
/// waits for no read of the device, a save and a removal keep their order
/// (D-37, D-110), and a game stays with the profile that started it.
final class GameOwner {
  /// A replacement or a paid action belongs to another player.
  static const changed = 'game-owner-changed';

  /// The owner of the games of [game], read from [_profiles].
  GameOwner(this._profiles, this.game);

  final IProfileRepository _profiles;

  /// Which variant and cell shape.
  final GameKey game;

  SavedGameKey? _key;

  /// Pins the first profile for this screen. A replacement requested by
  /// another player cannot take over this game or delete either save.
  Future<SavedGameKey?> resolve() async {
    final active = await _profiles.savedGameKey(game);
    _key ??= active;
    return _key == active ? active : null;
  }

  /// Checks ownership without changing it, including after reauthentication.
  Future<bool> isActive() async => (await _profiles.active()).id == key.profile;

  /// The key of the saved game of the profile that started the game.
  ///
  /// Throws a [StateError] before [resolve]: a game is always started
  /// before it is played.
  SavedGameKey get key =>
      _key ?? (throw StateError('the game has not started: call resolve'));
}

/// Checks whether the game may be shown again after visiting Account.
final class CheckGameOwnerUseCase implements ICommandService<(), bool> {
  /// Checks the profile pinned by [_owner].
  CheckGameOwnerUseCase(this._owner);

  final GameOwner _owner;

  @override
  Future<Either<AppFailure, bool>> execute(() command) async =>
      Right(await _owner.isActive());
}
