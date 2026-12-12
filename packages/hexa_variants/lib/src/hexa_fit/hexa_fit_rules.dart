import 'package:hexa_engine/hexa_engine.dart';

import 'fit_piece.dart';
import 'fit_state.dart';

/// The moves of Hexa Fit (ARQ-02 §4.2). Sealed, so the rules that forget one
/// do not compile.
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

/// Turn [piece], which is in the tray, by one basic [rotation] (RN-HF-31,
/// RN-COM-14). In 3D the player chooses which of the rotations.
final class RotateFitPiece<C extends Coord> extends FitMove<C> {
  /// A move that turns [piece] by [rotation].
  const RotateFitPiece(this.piece, this.rotation);

  /// The piece to turn.
  final PieceId piece;

  /// The basic rotation of the topology to apply.
  final Rotation rotation;

  @override
  bool operator ==(Object other) =>
      other is RotateFitPiece<C> &&
      other.piece == piece &&
      other.rotation == rotation;

  @override
  int get hashCode => Object.hash(piece, rotation);

  @override
  String toString() => 'RotateFitPiece(${piece.value}, ${rotation.id})';
}

/// Take the placed [piece] back to the tray with the orientation it has
/// (RN-HF-32, RN-HF-34).
final class RemoveFitPiece<C extends Coord> extends FitMove<C> {
  /// A move that takes [piece] off the figure.
  const RemoveFitPiece(this.piece);

  /// The piece to take back.
  final PieceId piece;

  @override
  bool operator ==(Object other) =>
      other is RemoveFitPiece<C> && other.piece == piece;

  @override
  int get hashCode => piece.hashCode;

  @override
  String toString() => 'RemoveFitPiece(${piece.value})';
}

/// Take the placed [piece] to another place of the figure, with its first
/// cell in reading order on [anchor] and the same orientation (RN-HF-33,
/// D-92).
final class MoveFitPiece<C extends Coord> extends FitMove<C> {
  /// A move that takes [piece] to [anchor].
  const MoveFitPiece(this.piece, this.anchor);

  /// The piece to move.
  final PieceId piece;

  /// Where its first cell goes.
  final C anchor;

  @override
  bool operator ==(Object other) =>
      other is MoveFitPiece<C> &&
      other.piece == piece &&
      other.anchor == anchor;

  @override
  int get hashCode => Object.hash(piece, anchor);

  @override
  String toString() => 'MoveFitPiece(${piece.value}, $anchor)';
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

/// [piece] is back in the tray and [cells] are empty again (RN-HF-32).
final class FitPieceRemoved<C extends Coord> extends FitEvent<C> {
  /// [piece] was taken off [cells].
  FitPieceRemoved(this.piece, Set<C> cells) : cells = Set.unmodifiable(cells);

  /// The piece that was taken back.
  final PieceId piece;

  /// The cells it left.
  final Set<C> cells;

  @override
  bool operator ==(Object other) =>
      other is FitPieceRemoved<C> &&
      other.piece == piece &&
      other.cells.length == cells.length &&
      other.cells.containsAll(cells);

  @override
  int get hashCode => Object.hash(piece, Object.hashAllUnordered(cells));

  @override
  String toString() => 'FitPieceRemoved(${piece.value}, $cells)';
}

/// [piece] left [from] and now covers [to] (RN-HF-33).
final class FitPieceMoved<C extends Coord> extends FitEvent<C> {
  /// [piece] went from [from] to [to].
  FitPieceMoved(this.piece, Set<C> from, Set<C> to)
    : from = Set.unmodifiable(from),
      to = Set.unmodifiable(to);

  /// The piece that was moved.
  final PieceId piece;

  /// The cells it covered.
  final Set<C> from;

  /// The cells it covers now.
  final Set<C> to;

  @override
  bool operator ==(Object other) =>
      other is FitPieceMoved<C> &&
      other.piece == piece &&
      other.from.length == from.length &&
      other.from.containsAll(from) &&
      other.to.length == to.length &&
      other.to.containsAll(to);

  @override
  int get hashCode => Object.hash(
    piece,
    Object.hashAllUnordered(from),
    Object.hashAllUnordered(to),
  );

  @override
  String toString() => 'FitPieceMoved(${piece.value}, $from, $to)';
}

/// [piece] now has the orientation [shape] (RN-HF-31).
final class FitPieceRotated<C extends Coord> extends FitEvent<C> {
  /// [piece] was turned into [shape].
  const FitPieceRotated(this.piece, this.shape);

  /// The piece that was turned.
  final PieceId piece;

  /// Its new orientation.
  final Shape<C> shape;

  @override
  bool operator ==(Object other) =>
      other is FitPieceRotated<C> &&
      other.piece == piece &&
      other.shape == shape;

  @override
  int get hashCode => Object.hash(piece, shape);

  @override
  String toString() => 'FitPieceRotated(${piece.value}, $shape)';
}

/// The rules of Hexa Fit: placing a piece of the tray inside the figure,
/// taking it back or moving it, until the figure is covered (RN-HF-30, 32,
/// 33, 50, 51). They need nothing but the state, whose level has the pieces
/// and their modifiers (D-165, RN-HF-100 to 102).
final class HexaFitRules<C extends Coord>
    extends GameRules<C, PieceId, FitMove<C>, FitState<C>> {
  /// The rules.
  const HexaFitRules();

  /// Every piece of the tray on every empty cell where it fits (RN-HF-30).
  /// Taking a placed piece back or moving it is not listed: it is always
  /// possible to take one back, so with it the list would never be empty and
  /// it would stop saying whether anything of the tray fits (RN-HF-51).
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
  /// the figure and empty (RN-HF-30), or, for a turn, unless the piece is in
  /// the tray and the turn changes it (RN-HF-31, D-114), or, for taking a
  /// piece back or moving it, unless the piece is placed and, to move it,
  /// the new cells are in the figure, empty or its own, and not the ones it
  /// already covers (RN-HF-32, 33). An anchored piece cannot be turned,
  /// taken back or moved, and a piece that does not rotate cannot be turned
  /// (RN-HF-100, 102). Nothing changes then (RN-COM-21).
  @override
  RejectionReason? rejectionOf(
    FitState<C> state,
    FitMove<C> move,
  ) => switch (move) {
    PlaceFitPiece(:final piece, :final anchor) =>
      _cellsOf(state, piece, anchor) == null ? const InvalidMove() : null,
    RotateFitPiece(:final piece, :final rotation) =>
      _turnedOf(state, piece, rotation) == null ? const InvalidMove() : null,
    RemoveFitPiece(:final piece) =>
      _placedCellsOf(state, piece).isEmpty || _isAnchored(state, piece)
          ? const InvalidMove()
          : null,
    MoveFitPiece(:final piece, :final anchor) =>
      _movedCellsOf(state, piece, anchor) == null || _isAnchored(state, piece)
          ? const InvalidMove()
          : null,
  };

  /// Covers the cells with the piece and counts one move (RN-HF-30, 61),
  /// frees them and counts one (RN-HF-32, 61), takes the piece to the new
  /// cells and counts one (RN-HF-33, 61), or turns the piece in the tray and
  /// counts none (RN-HF-31, 61).
  @override
  Step<C, FitState<C>> apply(FitState<C> state, FitMove<C> move) {
    switch (move) {
      case RemoveFitPiece(:final piece):
        final cells = _placedCellsOf(state, piece);
        return Step(
          state.copyWith(
            board: state.board.withCells({
              for (final cell in cells) cell: null,
            }),
            moves: state.moves + 1,
          ),
          [FitPieceRemoved(piece, cells)],
        );
      case MoveFitPiece(:final piece, :final anchor):
        final from = _placedCellsOf(state, piece);
        final to = _movedCellsOf(state, piece, anchor)!;
        return Step(
          state.copyWith(
            board: state.board.withCells({
              for (final cell in from) cell: null,
              for (final cell in to) cell: piece,
            }),
            moves: state.moves + 1,
          ),
          [FitPieceMoved(piece, from, to)],
        );
      case RotateFitPiece(:final piece, :final rotation):
        final turned = _turnedOf(state, piece, rotation)!;
        return Step(
          state.copyWith(
            shapes: [
              for (final (index, shape) in state.shapes.indexed)
                index == piece.value ? turned : shape,
            ],
          ),
          [FitPieceRotated(piece, turned)],
        );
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

  /// [piece] turned by [rotation], or `null` if it cannot be turned: it is
  /// not in the tray, the level does not let it turn (RN-HF-102), the
  /// topology does not have that rotation or the piece stays the same
  /// (D-114).
  Shape<C>? _turnedOf(FitState<C> state, PieceId piece, Rotation rotation) {
    final topology = state.board.topology;
    if (!state.tray.contains(piece)) return null;
    if (!state.level.pieces[piece.value].canRotate) return null;
    if (!topology.basicRotations.contains(rotation)) return null;
    final shape = state.shapes[piece.value];
    final turned = topology.rotate(shape, rotation);
    return turned == shape ? null : turned;
  }

  /// Whether [piece], which is placed, has to stay there (RN-HF-100).
  bool _isAnchored(FitState<C> state, PieceId piece) =>
      state.level.pieces[piece.value].isAnchored;

  /// The cells [piece] covers now, or none if it is in the tray or the level
  /// has no such piece.
  Set<C> _placedCellsOf(FitState<C> state, PieceId piece) => {
    for (final MapEntry(:key, :value) in state.board.contents.entries)
      if (value == piece) key,
  };

  /// The cells [piece], which is placed, would cover on [anchor] with the
  /// orientation it has, or `null` if it cannot go there: a cell is outside
  /// the figure or covered by another piece, or they are the cells it
  /// already covers. Its own cells do not count as covered (RN-HF-33).
  Set<C>? _movedCellsOf(FitState<C> state, PieceId piece, C anchor) {
    final current = _placedCellsOf(state, piece);
    if (current.isEmpty) return null;
    final board = state.board;
    final cells = board.topology.place(state.shapes[piece.value], anchor);
    if (cells == null) return null;
    final fits = cells.every(
      (c) => board.contains(c) && (board.cell(c) ?? piece) == piece,
    );
    final stays = cells.length == current.length && cells.containsAll(current);
    return fits && !stays ? cells : null;
  }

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
