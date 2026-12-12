import 'package:hexa_engine/hexa_engine.dart';

import '../active_game_session.dart';
import '../command_service.dart';
import '../either.dart';
import '../errors.dart';

/// Resumes a paused game (RF-05, RN-COM-31).
final class ResumeGameUseCase<
  C extends Coord,
  TCell extends Object,
  TMove,
  TState extends GameState<C, TCell>
>
    implements ICommandService<(), GameSnapshot<C, TState>> {
  /// Resumes the game of [_activeSession].
  ResumeGameUseCase(this._activeSession);

  final ActiveGameSession<C, TCell, TMove, TState> _activeSession;

  @override
  Future<Either<AppFailure, GameSnapshot<C, TState>>> execute(
    () command,
  ) async {
    final session = _activeSession.currentSession;
    if (session == null) {
      return const Left(RuleFailure(ActiveGameSession.noActiveSession));
    }
    session.engine.resume();
    final snapshot = _activeSession.snapshot;
    if (snapshot == null) {
      return const Left(RuleFailure(ActiveGameSession.noActiveSession));
    }
    return Right(snapshot);
  }
}
