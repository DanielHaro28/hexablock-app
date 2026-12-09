import 'package:hexa_engine/hexa_engine.dart';

import '../command_service.dart';
import '../either.dart';
import '../errors.dart';
import '../game_owner.dart';
import '../ports/saved_game_repository.dart';

/// Pauses the game and writes it to the device (RF-05, RN-COM-32, 33).
///
/// One is built per game, around its [GameSession]. The pause comes from the
/// player or from the app going to the background. A paused game is saved
/// again, so the active time played since the last turn is kept, and the
/// queue is flushed. A game that cannot be paused (won or lost) stays as it
/// is and nothing is saved (D-110, D-112). The answer is the phase the game
/// ends in; if the device cannot write, `flush` throws and the game stays
/// paused (D-172).
final class PauseGameUseCase<
  C extends Coord,
  TCell extends Object,
  TMove,
  TState extends GameState<C, TCell>
>
    implements ICommandService<(), GamePhase> {
  /// Pauses the game of [_session], saving it under the key of
  /// [_owner] (D-243).
  PauseGameUseCase(this._session, this._savedGames, this._owner);

  final GameSession<C, TCell, TMove, TState> _session;
  final ISavedGameRepository<TState> _savedGames;
  final GameOwner _owner;

  @override
  Future<Either<AppFailure, GamePhase>> execute(() command) async {
    final engine = _session.engine;
    // Before any await: the board takes no moves from this call on.
    engine.pause();
    if (engine.phase is PausedPhase) {
      _savedGames.scheduleSave(_owner.key, _session.snapshot());
      await _savedGames.flush();
    }
    return Right(engine.phase);
  }
}
