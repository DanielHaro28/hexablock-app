import '../command_service.dart';
import '../either.dart';
import '../errors.dart';
import '../game_owner.dart';
import '../ports/saved_game_repository.dart';

/// Ends the game the player leaves: its saved game is removed, so it is not
/// offered to continue (RN-COM-35, D-216).
///
/// The record of the game is kept by `SaveProgressUseCase` (RN-HL-71).
final class LeaveGameUseCase<TState> implements ICommandService<(), ()> {
  /// Removes the saved game of [_owner] from [_savedGames] (D-243).
  LeaveGameUseCase(
    this._savedGames,
    this._owner, {
    this._endRescue,
    this._finishGame,
  });

  final ISavedGameRepository<TState> _savedGames;
  final GameOwner _owner;
  final void Function()? _endRescue;
  final Future<Either<AppFailure, ()>> Function()? _finishGame;

  @override
  Future<Either<AppFailure, ()>> execute(() command) async {
    final key = _owner.key;
    final finish = _finishGame;
    if (finish != null) {
      final result = await finish();
      if (result case Left()) return result;
    } else {
      await _savedGames.ordered(
        key,
        () => _savedGames.writeImmediately(key, null),
      );
    }
    _endRescue?.call();
    return const Right(());
  }
}
