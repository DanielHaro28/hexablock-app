import 'package:hexa_engine/hexa_engine.dart';

import '../active_game_session.dart';
import '../command_service.dart';
import '../either.dart';
import '../errors.dart';
import '../game_owner.dart';
import '../ports/saved_game_repository.dart';

/// Ends a rescue phase and settles the game in domain without fabricating moves
/// (RN-POD-22, T-32).
final class EndRescueUseCase<
  C extends Coord,
  TCell extends Object,
  TMove,
  TState extends GameState<C, TCell>
>
    implements ICommandService<(), EndRescueOutcome<C, TState>> {
  EndRescueUseCase(this._activeSession, this._savedGames, this._owner);

  static const notInRescue = 'not-in-rescue';

  final ActiveGameSession<C, TCell, TMove, TState> _activeSession;
  final ISavedGameRepository<TState> _savedGames;
  final GameOwner _owner;

  @override
  Future<Either<AppFailure, EndRescueOutcome<C, TState>>> execute(
    () command,
  ) async {
    final session = _activeSession.currentSession;
    if (session == null) {
      return const Left(RuleFailure(ActiveGameSession.noActiveSession));
    }
    if (session.engine.phase is! RescuePhase) {
      return const Left(RuleFailure(notInRescue));
    }
    final completion = _activeSession.currentCompletion;
    return _activeSession.runTurn(() async {
      if (completion != null) {
        final settled = await completion.choose(session.engine.state);
        if (settled case Left(:final value)) return Left(value);
      } else {
        final key = _owner.key;
        await _savedGames.ordered(
          key,
          () => _savedGames.writeImmediately(key, null),
        );
      }
      session.engine.endRescue();
      final snapshot = _activeSession.snapshot;
      if (snapshot == null) {
        return const Left(RuleFailure(ActiveGameSession.noActiveSession));
      }
      return Right(
        EndRescueOutcome(
          snapshot: snapshot,
          progress: completion?.progress,
          completedLevelId: completion?.levelId,
        ),
      );
    });
  }
}
