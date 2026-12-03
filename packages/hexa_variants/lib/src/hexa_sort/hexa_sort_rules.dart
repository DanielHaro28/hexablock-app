import 'package:hexa_engine/hexa_engine.dart';

import 'color_stack.dart';
import 'sort_level.dart';
import 'sort_state.dart';

/// The source of the stacks of a level: the strategy that draws the stack
/// the tray offers (RN-HS-21, D-186).
typedef StackSourceOf<C extends Coord> = IPieceSource<ColorStack> Function(
  SortLevel<C> level,
);

/// The rules of Hexa Sort (ARQ-02 §4.2): the steps of the turn that
/// [GameRules.playTurn] runs in order (D-36).
///
/// A turn places the stack of the tray on an empty cell (`apply`,
/// RN-HS-30, 31) and then draws the next stack with the game's generator
/// (`afterResolve`, RN-HS-20, 21). The end of the game is, for now, the
/// default `evaluate`: a defeat when no cell is empty. The cascade
/// (RN-HS-40 to 45) comes with HS-03, the goals (RN-HS-50, 51) with HS-04
/// and the victory (RN-HS-52 to 54) with HS-05.
final class HexaSortRules<C extends Coord>
    extends GameRules<C, ColorStack, PlaceStack<C>, SortState<C>> {
  /// The rules of Hexa Sort, drawing the stacks of a level from the source
  /// that [stacksOf] gives for it (D-100, D-186: the factory chooses it).
  const HexaSortRules(this._stacksOf);

  final StackSourceOf<C> _stacksOf;

  /// A stack on every empty cell, in reading order (RN-HS-30). Lazy, so
  /// asking whether there is one stops at the first.
  @override
  Iterable<PlaceStack<C>> validMoves(SortState<C> state) =>
      state.board.emptyCells.map(PlaceStack.new);

  /// [InvalidMove] if the cell is off the board or holds a stack
  /// (RN-HS-31); nothing changes then (RN-COM-21).
  @override
  RejectionReason? rejectionOf(SortState<C> state, PlaceStack<C> move) {
    final board = state.board;
    return board.contains(move.cell) && board.cell(move.cell) == null
        ? null
        : const InvalidMove();
  }

  /// Puts the stack of the tray on the cell (RN-HS-30). Placing scores
  /// nothing: only transfers and goals do (RN-HS-60).
  @override
  Step<C, SortState<C>> apply(SortState<C> state, PlaceStack<C> move) => Step(
    state.copyWith(board: state.board.withCells({move.cell: state.tray})),
    [StackPlaced(move.cell, state.tray)],
  );

  /// Draws the next stack of the tray from the game's generator, with the
  /// source of the level, and keeps the generator after the draw
  /// (RN-HS-20, 21, RN-COM-42).
  @override
  Step<C, SortState<C>> afterResolve(SortState<C> state) {
    final (stack, random) = _stacksOf(state.level).next(state.random);
    return Step(state.copyWith(tray: stack, random: random), [
      StackOffered(stack),
    ]);
  }
}
