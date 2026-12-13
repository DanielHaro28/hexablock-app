import 'package:hexa_engine/hexa_engine.dart';

import '../active_game_session.dart';
import '../command_service.dart';
import '../either.dart';
import '../errors.dart';
import '../game_owner.dart';
import '../ports/saved_game_repository.dart';

/// Redoes the last undone turn of any game that allows it, and keeps the
/// saved game up to date (RF-33, RF-53, RN-COM-60 to 63, RN-HF-80, D-33).
final class RedoMoveUseCase<
  C extends Coord,
  TCell extends Object,
  TMove,
  TState extends GameState<C, TCell>
>
    implements ICommandService<(), GameSnapshot<C, TState>> {
  /// Redoes the turns of [_activeSession], saving it under [_owner] (D-243).
  RedoMoveUseCase(this._activeSession, this._savedGames, this._owner);

  /// The [RuleFailure] code when there is no turn to redo.
  static const nothingToRedo = 'nothing-to-redo';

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
    final undo = session.undo;
    if (undo == null || !undo.canRedo) {
      return const Left(RuleFailure(nothingToRedo));
    }
    undo.redo();
    _savedGames.scheduleSave(_owner.key, session.snapshot());
    final snapshot = _activeSession.snapshot;
    if (snapshot == null) {
      return const Left(RuleFailure(ActiveGameSession.noActiveSession));
    }
    return Right(snapshot);
  }
}
