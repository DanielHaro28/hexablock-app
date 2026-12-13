import 'package:hexa_engine/hexa_engine.dart';

import '../active_game_session.dart';
import '../command_service.dart';
import '../either.dart';
import '../errors.dart';
import '../game_owner.dart';
import '../ports/saved_game_repository.dart';

/// Ends the game the player leaves: settles or removes its saved game and
/// closes the active engine session once (RN-COM-35, D-216, T-32).
final class LeaveGameUseCase<
  C extends Coord,
  TCell extends Object,
  TMove,
  TState extends GameState<C, TCell>
>
    implements ICommandService<(), ()> {
  /// Removes the saved game of [_owner] from [_savedGames] (D-243) and closes
  /// [_activeSession].
  LeaveGameUseCase(
    this._activeSession,
    this._savedGames,
    this._owner, {
    this.discard = false,
  });

  final ActiveGameSession<C, TCell, TMove, TState> _activeSession;
  final ISavedGameRepository<TState> _savedGames;
  final GameOwner _owner;
  final bool discard;

  @override
  Future<Either<AppFailure, ()>> execute(() command) async {
    final pending = _activeSession.pendingTurn;
    if (pending != null) await pending;
    final session = _activeSession.currentSession;
    if (session == null) {
      return const Right(());
    }
    final key = _owner.key;
    final completion = _activeSession.currentCompletion;
    final phase = session.engine.phase;
    final ended = switch (phase) {
      GameOverPhase() || VictoryPhase(canContinue: false) => true,
      _ => false,
    };

    if (!ended || completion == null) {
      if (!discard && completion != null) {
        final result = await completion.choose(session.engine.state);
        if (result case Left()) return result;
      } else {
        await _savedGames.ordered(
          key,
          () => _savedGames.writeImmediately(key, null),
        );
      }
    }

    if (phase is RescuePhase || phase == const PausedPhase(inRescue: true)) {
      session.engine.endRescue();
    }
    await _activeSession.closeCurrent();
    return const Right(());
  }
}
