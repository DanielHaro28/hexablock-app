import 'package:hexa_engine/hexa_engine.dart';

import 'fit_piece.dart';
import 'fit_state.dart';

/// The moves of Hexa Fit (ARQ-02 §4.2). Sealed, so the rules that forget one
/// do not compile. Moving, removing and rotating a piece come with their
/// stories (HF-03, HF-04).
sealed class FitMove<C extends Coord> {
  const FitMove();
}

/// Take [piece] from the tray and put it with its first cell in reading
/// order on [anchor] (RN-HF-30, D-92).
final class PlaceFitPiece<C extends Coord> extends FitMove<C> {
  /// A move that places [piece] on [anchor].
  const PlaceFitPiece(this.piece, this.anchor);

  /// The piece to place.
  final PieceId piece;

  /// Where its first cell goes.
  final C anchor;

  @override
  bool operator ==(Object other) =>
      other is PlaceFitPiece<C> &&
      other.piece == piece &&
      other.anchor == anchor;

  @override
  int get hashCode => Object.hash(piece, anchor);

  @override
  String toString() => 'PlaceFitPiece(${piece.value}, $anchor)';
}

/// What a Hexa Fit turn did, for the screen, the sound and the analytics
/// (RN-HF §11, RN-COM-25).
sealed class FitEvent<C extends Coord> extends GameEvent<C> {
  const FitEvent();
}

/// [piece] now covers [cells] (RN-HF-30).
final class FitPiecePlaced<C extends Coord> extends FitEvent<C> {
  /// [piece] was placed on [cells].
  FitPiecePlaced(this.piece, Set<C> cells) : cells = Set.unmodifiable(cells);

  /// The piece that was placed.
  final PieceId piece;

  /// The cells it covers.
  final Set<C> cells;

  @override
  bool operator ==(Object other) =>
      other is FitPiecePlaced<C> &&
      other.piece == piece &&
      other.cells.length == cells.length &&
      other.cells.containsAll(cells);

  @override
  int get hashCode => Object.hash(piece, Object.hashAllUnordered(cells));

  @override
  String toString() => 'FitPiecePlaced(${piece.value}, $cells)';
}

/// The rules of Hexa Fit: placing a piece of the tray inside the figure
/// until it is covered (RN-HF-30, 50, 51). They need nothing but the state,
/// whose level has the pieces (D-165).
final class HexaFitRules<C extends Coord>
    extends GameRules<C, PieceId, FitMove<C>, FitState<C>> {
  /// The rules.
  const HexaFitRules();

  /// Every piece of the tray on every empty cell where it fits (RN-HF-30).
  /// Lazy, so asking whether there is one stops at the first.
  @override
  Iterable<FitMove<C>> validMoves(FitState<C> state) sync* {
    for (final piece in state.tray) {
      for (final anchor in state.board.emptyCells) {
        final move = PlaceFitPiece<C>(piece, anchor);
        if (isValid(state, move)) yield move;
      }
    }
  }

  /// [InvalidMove] unless the piece is in the tray and all its cells are in
  /// the figure and empty (RN-HF-30); nothing changes then (RN-COM-21).
  @override
  RejectionReason? rejectionOf(FitState<C> state, FitMove<C> move) =>
      switch (move) {
        PlaceFitPiece(:final piece, :final anchor) =>
          _cellsOf(state, piece, anchor) == null ? const InvalidMove() : null,
      };

  /// Covers the cells with the piece and counts one move (RN-HF-30, 61).
  @override
  Step<C, FitState<C>> apply(FitState<C> state, FitMove<C> move) {
    switch (move) {
      case PlaceFitPiece(:final piece, :final anchor):
        final cells = _cellsOf(state, piece, anchor)!;
        return Step(
          state.copyWith(
            board: state.board.withCells({
              for (final cell in cells) cell: piece,
            }),
            moves: state.moves + 1,
          ),
          [FitPiecePlaced(piece, cells)],
        );
    }
  }

  /// A victory when the figure is covered (RN-HF-50). Hexa Fit has no
  /// defeat: a piece can always be taken back or the level restarted
  /// (RN-HF-51).
  @override
  GameOutcome evaluate(FitState<C> state) =>
      state.board.isFull ? const Victory() : const Ongoing();

  /// The cells [piece] would cover on [anchor], or `null` if it cannot go
  /// there.
  Set<C>? _cellsOf(FitState<C> state, PieceId piece, C anchor) {
    if (!state.tray.contains(piece)) return null;
    final board = state.board;
    final cells = board.topology.place(state.shapes[piece.value], anchor);
    if (cells == null) return null;
    return cells.every((c) => board.contains(c) && board.cell(c) == null)
        ? cells
        : null;
  }
}
