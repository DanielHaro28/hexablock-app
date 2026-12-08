import '../command_service.dart';
import '../either.dart';
import '../errors.dart';
import '../game_keys.dart';
import '../ports/saved_game_repository.dart';

/// Ends the game the player leaves: its saved game is removed, so it is not
/// offered to continue (RN-COM-35, D-216).
///
/// The record of the game is kept by `SaveProgressUseCase` (RN-HL-71).
final class LeaveGameUseCase<TState> implements ICommandService<(), ()> {
  /// Removes the saved game of [_key] from [_savedGames].
  LeaveGameUseCase(this._savedGames, this._key);

  final ISavedGameRepository<TState> _savedGames;
  final SavedGameKey _key;

  @override
  Future<Either<AppFailure, ()>> execute(() command) async {
    _savedGames.delete(_key);
    return const Right(());
  }
}
