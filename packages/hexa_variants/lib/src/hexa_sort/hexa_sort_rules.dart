import 'package:hexa_engine/hexa_engine.dart';

import 'color_stack.dart';
import 'sort_state.dart';

/// The rules of Hexa Sort (ARQ-02 §4.2): the steps of the turn that
/// [GameRules.playTurn] runs in order (D-36).
///
/// For now a level is only seen (HS-01): every move is rejected and there
/// is no valid move. Placing a stack (RN-HS-30, 31) comes with HS-02, the
/// cascade (RN-HS-40 to 45) with HS-03, the goals (RN-HS-50, 51) with HS-04
/// and the end of the game (RN-HS-52 to 54) with HS-05.
final class HexaSortRules<C extends Coord>
    extends GameRules<C, ColorStack, PlaceStack<C>, SortState<C>> {
  /// The rules of Hexa Sort.
  const HexaSortRules();

  @override
  Iterable<PlaceStack<C>> validMoves(SortState<C> state) => const [];

  @override
  RejectionReason? rejectionOf(SortState<C> state, PlaceStack<C> move) =>
      const InvalidMove();

  /// Never called: [rejectionOf] rejects every move until HS-02.
  @override
  Step<C, SortState<C>> apply(SortState<C> state, PlaceStack<C> move) =>
      throw UnsupportedError('placing a stack comes with HS-02');
}
