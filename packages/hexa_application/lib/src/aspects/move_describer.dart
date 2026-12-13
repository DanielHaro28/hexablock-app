import 'package:hexa_engine/hexa_engine.dart';

import '../active_game_session.dart';
import '../use_cases/use_power_use_case.dart';
import 'command_describer.dart';

/// Describes a move of any variant for the log: the move with the board
/// before it, and the board, score and events after it (D-40, ARQ-03
/// §5.1; the board dump of section 3.5 of the assignment).
///
/// `LoggingAspect` only asks it in development builds (SEC-MOB-05). The
/// board is its occupied cells, as their own text, so it works with any
/// topology and any cell content (RNF-07).
final class MoveDescriber<
  C extends Coord,
  TCell extends Object,
  TMove,
  TState extends GameState<C, TCell>
>
    implements CommandDescriber<TMove, GameTurnOutcome<C, TState>> {
  /// Describes the moves of [_activeSession], reading the board before each one.
  const MoveDescriber(this._activeSession);

  final ActiveGameSession<C, TCell, TMove, TState> _activeSession;

  @override
  Map<String, Object?> command(TMove command) => {
    'move': '$command',
    'board': '${_activeSession.snapshot?.state.board.contents}',
  };

  @override
  Map<String, Object?> result(GameTurnOutcome<C, TState> result) =>
      switch (result.move) {
        AcceptedMove(:final state, :final events, :final outcome) => {
          'outcome': 'accepted $outcome',
          'board': '${state.board.contents}',
          'score': state.score,
          'events': [for (final event in events) '$event'],
        },
        RejectedMove(:final reason) => {
          'outcome': 'rejected',
          'reason': '$reason',
        },
      };
}

/// Describes a paid move just like a normal turn, with its power id.
final class PowerMoveDescriber<
  C extends Coord,
  TCell extends Object,
  TMove,
  TState extends GameState<C, TCell>
>
    implements CommandDescriber<UsePower<TMove>, GameTurnOutcome<C, TState>> {
  PowerMoveDescriber(ActiveGameSession<C, TCell, TMove, TState> activeSession)
    : _move = MoveDescriber(activeSession);

  final MoveDescriber<C, TCell, TMove, TState> _move;

  @override
  Map<String, Object?> command(UsePower<TMove> command) => {
    'power': command.powerId,
    ..._move.command(command.move),
  };

  @override
  Map<String, Object?> result(GameTurnOutcome<C, TState> result) =>
      _move.result(result);
}
