import 'package:hexa_engine/hexa_engine.dart';

import '../command_service.dart';
import '../either.dart';
import '../errors.dart';

/// Resumes a paused game (RF-05, RN-COM-31).
///
/// One is built per game, around its [GameSession]. In any other phase the
/// game stays as it is. It saves nothing: the saved game is already the one
/// on screen.
final class ResumeGameUseCase<
  C extends Coord,
  TCell extends Object,
  TMove,
  TState extends GameState<C, TCell>
>
    implements ICommandService<(), GamePhase> {
  /// Resumes the game of [_session].
  ResumeGameUseCase(this._session);

  final GameSession<C, TCell, TMove, TState> _session;

  @override
  Future<Either<AppFailure, GamePhase>> execute(() command) async {
    final engine = _session.engine..resume();
    return Right(engine.phase);
  }
}
