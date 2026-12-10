import 'package:hexa_engine/hexa_engine.dart';

import '../command_service.dart';
import '../either.dart';
import '../errors.dart';
import '../game_owner.dart';
import '../ports/saved_game_repository.dart';

/// Redoes the last undone turn of any game that allows it, and keeps the
/// saved game up to date (RF-33, RF-53, RN-COM-60 to 63, RN-HF-80, D-33).
///
/// One is built per game, around its [GameSession]. It sees the redo only
/// as the session's `IUndoable` capability, so a game without redo (Hexa
/// Merge, RN-HM-80) or without undo (Hexa Lines) simply has nothing to
/// redo. When there is nothing to redo (no capability, no undone turn, a
/// new turn after the undo, RN-COM-62, or a phase that forbids it,
/// RN-COM-63) it returns a [RuleFailure] with [nothingToRedo] and changes
/// nothing.
///
/// The game is saved once the redo returned, so the snapshot has the
/// restored state and the history with that turn back among the ones that
/// can be undone, and not among the ones that can be redone (D-113,
/// ARQ-03 §3). It does not wait for the save (D-37).
final class RedoMoveUseCase<
  C extends Coord,
  TCell extends Object,
  TMove,
  TState extends GameState<C, TCell>
>
    implements ICommandService<(), TState> {
  /// Redoes the turns of [_session], saving it under the key of
  /// [_owner] (D-243).
  RedoMoveUseCase(this._session, this._savedGames, this._owner);

  /// The [RuleFailure] code when there is no turn to redo.
  static const nothingToRedo = 'nothing-to-redo';

  final GameSession<C, TCell, TMove, TState> _session;
  final ISavedGameRepository<TState> _savedGames;
  final GameOwner _owner;

  @override
  Future<Either<AppFailure, TState>> execute(() command) async {
    final undo = _session.undo;
    if (undo == null || !undo.canRedo) {
      return const Left(RuleFailure(nothingToRedo));
    }
    undo.redo();
    _savedGames.scheduleSave(_owner.key, _session.snapshot());
    return Right(_session.engine.state);
  }
}
