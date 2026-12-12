import 'package:hexa_engine/hexa_engine.dart';

import '../active_game_session.dart';
import '../command_service.dart';
import '../either.dart';
import '../errors.dart';
import '../game_owner.dart';
import '../ports/saved_game_repository.dart';

/// Pauses the game and writes it to the device (RF-05, RN-COM-32, 33).
final class PauseGameUseCase<
  C extends Coord,
  TCell extends Object,
  TMove,
  TState extends GameState<C, TCell>
>
    implements ICommandService<(), GameSnapshot<C, TState>> {
  /// Pauses the game of [_activeSession], saving it under the key of
  /// [_owner] (D-243).
  PauseGameUseCase(this._activeSession, this._savedGames, this._owner);

  final ActiveGameSession<C, TCell, TMove, TState> _activeSession;
  final ISavedGameRepository<TState> _savedGames;
  final GameOwner _owner;

  @override
  Future<Either<AppFailure, GameSnapshot<C, TState>>> execute(
    () command,
  ) async {
    final pending = _activeSession.pendingTurn;
    if (pending != null) await pending;
    final session = _activeSession.currentSession;
    if (session == null) {
      return const Left(RuleFailure(ActiveGameSession.noActiveSession));
    }
    final engine = session.engine;
    // Before any await: the board takes no moves from this call on.
    engine.pause();
    if (engine.phase is PausedPhase) {
      _savedGames.scheduleSave(_owner.key, session.snapshot());
      await _savedGames.flush();
    }
    final snapshot = _activeSession.snapshot;
    if (snapshot == null) {
      return const Left(RuleFailure(ActiveGameSession.noActiveSession));
    }
    return Right(snapshot);
  }
}
