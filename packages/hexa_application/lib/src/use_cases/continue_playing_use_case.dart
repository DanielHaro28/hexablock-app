import 'package:hexa_engine/hexa_engine.dart';

import '../active_game_session.dart';
import '../command_service.dart';
import '../either.dart';
import '../errors.dart';
import '../game_owner.dart';
import '../ports/saved_game_repository.dart';

/// Keeps playing after a victory that allows it, such as reaching the
/// target tile of Hexa Merge (RN-COM-31, RN-HM-51), and saves the game.
final class ContinuePlayingUseCase<
  C extends Coord,
  TCell extends Object,
  TMove,
  TState extends GameState<C, TCell>
>
    implements ICommandService<(), GameSnapshot<C, TState>> {
  /// Continues the game of [_activeSession], saving it under the key of
  /// [_owner] (D-243).
  ContinuePlayingUseCase(this._activeSession, this._savedGames, this._owner);

  /// The [RuleFailure] code when the game is not at a victory that lets the
  /// player go on.
  static const cannotContinue = 'cannot-continue';

  final ActiveGameSession<C, TCell, TMove, TState> _activeSession;
  final ISavedGameRepository<TState> _savedGames;
  final GameOwner _owner;

  @override
  Future<Either<AppFailure, GameSnapshot<C, TState>>> execute(
    () command,
  ) async {
    final session = _activeSession.currentSession;
    if (session == null) {
      return const Left(RuleFailure(ActiveGameSession.noActiveSession));
    }
    final engine = session.engine;
    if (engine.phase case VictoryPhase(canContinue: true)) {
      final completion = _activeSession.currentCompletion;
      if (completion != null && completion.awaitingPayment) {
        return _activeSession.runTurn(() async {
          final choice = await completion.choose(
            engine.state,
            continuing: session.snapshot(),
          );
          if (choice case Left(:final value)) return Left(value);
          engine.continuePlaying();
          final snapshot = _activeSession.snapshot;
          if (snapshot == null) {
            return const Left(RuleFailure(ActiveGameSession.noActiveSession));
          }
          return Right(snapshot);
        });
      }
      engine.continuePlaying();
      _savedGames.scheduleSave(_owner.key, session.snapshot());
      final snapshot = _activeSession.snapshot;
      if (snapshot == null) {
        return const Left(RuleFailure(ActiveGameSession.noActiveSession));
      }
      return Right(snapshot);
    }
    return const Left(RuleFailure(cannotContinue));
  }
}
