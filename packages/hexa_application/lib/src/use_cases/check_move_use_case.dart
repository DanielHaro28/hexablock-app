import 'package:hexa_engine/hexa_engine.dart';

import '../active_game_session.dart';
import '../command_service.dart';
import '../either.dart';
import '../errors.dart';

/// Tells whether a move of any variant would be played, without playing it
/// (D-138, RNF-07): the preview of a drag (HL-02).
final class CheckMoveUseCase<
  C extends Coord,
  TCell extends Object,
  TMove,
  TState extends GameState<C, TCell>
>
    implements ICommandService<TMove, RejectionReason?> {
  /// Checks the moves of [_activeSession].
  const CheckMoveUseCase(this._activeSession);

  final ActiveGameSession<C, TCell, TMove, TState> _activeSession;

  @override
  Future<Either<AppFailure, RejectionReason?>> execute(TMove command) async {
    final session = _activeSession.currentSession;
    if (session == null) {
      return const Left(RuleFailure(ActiveGameSession.noActiveSession));
    }
    return Right(session.engine.check(command));
  }
}
