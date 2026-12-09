import 'package:hexa_engine/hexa_engine.dart';

import '../command_service.dart';
import '../either.dart';
import '../errors.dart';
import '../game_owner.dart';
import '../ports/saved_game_repository.dart';

/// Undoes the last turn of any game that allows it, and keeps the saved
/// game up to date (RF-34, RF-53, RN-COM-60 to 63, D-33).
///
/// One is built per game, around its [GameSession]. It sees the undo only
/// as the session's `IUndoable` capability, so the same use case serves a
/// game with one undo (Hexa Merge, RN-HM-80) and one without a limit (Hexa
/// Fit, HF-05). When there is nothing to undo (no capability, the limit
/// reached, or a phase that forbids it, RN-COM-63) it returns a
/// [RuleFailure] with [nothingToUndo] and changes nothing.
///
/// The game is saved once the undo returned, so the snapshot has the
/// restored state and the history without that turn (D-113, ARQ-03 §3).
/// It does not wait for the save (D-37).
final class UndoMoveUseCase<
  C extends Coord,
  TCell extends Object,
  TMove,
  TState extends GameState<C, TCell>
>
    implements ICommandService<(), TState> {
  /// Undoes the turns of [_session], saving it under the key of
  /// [_owner] (D-243).
  UndoMoveUseCase(this._session, this._savedGames, this._owner);

  /// The [RuleFailure] code when there is no turn to undo.
  static const nothingToUndo = 'nothing-to-undo';

  final GameSession<C, TCell, TMove, TState> _session;
  final ISavedGameRepository<TState> _savedGames;
  final GameOwner _owner;

  @override
  Future<Either<AppFailure, TState>> execute(() command) async {
    final undo = _session.undo;
    if (undo == null || !undo.canUndo) {
      return const Left(RuleFailure(nothingToUndo));
    }
    undo.undo();
    _savedGames.scheduleSave(_owner.key, _session.snapshot());
    return Right(_session.engine.state);
  }
}
