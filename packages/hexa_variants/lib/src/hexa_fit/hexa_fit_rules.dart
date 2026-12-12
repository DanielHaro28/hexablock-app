import 'package:hexa_engine/hexa_engine.dart';

import 'fit_piece.dart';
import 'fit_powers.dart';
import 'fit_solver.dart';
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

/// Use the Bee Eye on what is placed (RN-HF-91). It moves nothing.
final class FitEye<C extends Coord> extends FitMove<C> {
  /// A move that uses the Bee Eye.
  const FitEye();

  @override
  bool operator ==(Object other) => other is FitEye<C>;

  @override
  int get hashCode => (FitEye).hashCode;

  @override
  String toString() => 'FitEye()';
}

/// Use the Hourglass at the active time [at], which the screen reads from
/// the timer: the rules keep no clock (RN-HF-92).
final class FitHourglass<C extends Coord> extends FitMove<C> {
  /// A move that uses the Hourglass when [at] of active time had been
  /// played.
  const FitHourglass(this.at);

  /// The active time the player had when they used it.
  final Duration at;

  @override
  bool operator ==(Object other) => other is FitHourglass<C> && other.at == at;

  @override
  int get hashCode => Object.hash(FitHourglass, at);

  @override
  String toString() => 'FitHourglass($at)';
}

/// Melt [piece], which is in the tray, into single cells (RN-HF-93).
final class FitMelt<C extends Coord> extends FitMove<C> {
  /// A move that melts [piece].
  const FitMelt(this.piece);

  /// The piece of the tray to melt.
  final PieceId piece;

  @override
  bool operator ==(Object other) => other is FitMelt<C> && other.piece == piece;

  @override
  int get hashCode => Object.hash(FitMelt, piece);

  @override
  String toString() => 'FitMelt(${piece.value})';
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

/// A power did its work: [power] is the one used, [eye] what the Bee Eye
/// said and [singles] the pieces a melted one became (RN-HF-91, 93).
final class FitPowerApplied<C extends Coord> extends FitEvent<C> {
  /// [power] was used.
  FitPowerApplied(this.power, {this.eye, List<PieceId> singles = const []})
    : singles = List.unmodifiable(singles);

  /// The power that was used.
  final PowerSpec power;

  /// What the Bee Eye said, if it was the one used.
  final FitEyeReading? eye;

  /// The single cells a melted piece became, if Melt was the one used.
  final List<PieceId> singles;

  @override
  bool operator ==(Object other) =>
      other is FitPowerApplied<C> &&
      other.power == power &&
      other.eye == eye &&
      other.singles.length == singles.length &&
      [for (var i = 0; i < singles.length; i++) other.singles[i] == singles[i]]
          .every((same) => same);

  @override
  int get hashCode => Object.hash(power, eye, Object.hashAll(singles));

  @override
  String toString() => 'FitPowerApplied(${power.id}, $eye, $singles)';
}

/// The rules of Hexa Fit: placing a piece of the tray inside the figure,
/// taking it back or moving it, until the figure is covered (RN-HF-30, 32,
/// 33, 50, 51). They need nothing but the state, whose level has the pieces
/// and their modifiers (D-165, RN-HF-100 to 102).
///
/// They also play the three powers (RN-HF-90 to 93): at most [_maxPowers] a
/// game (RN-POD-10), and the Hourglass stops the time for
/// [_hourglassDuration]. Hexa Fit has no rescue, since it has no defeat
/// (RN-POD-23).
final class HexaFitRules<C extends Coord>
    extends GameRules<C, PieceId, FitMove<C>, FitState<C>>
    implements IPowerCapable<FitState<C>, FitMove<C>> {
  /// The rules, with the limit of powers a game and the length of the
  /// Hourglass that the configuration gives (RN-COM-04).
  const HexaFitRules({
    int maxPowers = 0,
    Duration hourglassDuration = Duration.zero,
  }) : // A private field cannot be a named parameter.
       // ignore: prefer_initializing_formals
       _maxPowers = maxPowers,
       // ignore: prefer_initializing_formals
       _hourglassDuration = hourglassDuration;

  final int _maxPowers;
  final Duration _hourglassDuration;

  @override
  List<PowerSpec> availablePowers(FitState<C> state) => FitPowerSpecs.all;

  @override
  int maxPowers(FitState<C> state) => _maxPowers;

  @override
  int powersUsed(FitState<C> state) => state.powersUsed;

  @override
  List<PowerSpec> rescuePowers(FitState<C> state) => const [];

  @override
  PowerSpec? powerOf(FitMove<C> move) => switch (move) {
    FitEye<C>() => FitPowerSpecs.eye,
    FitHourglass<C>() => FitPowerSpecs.hourglass,
    FitMelt<C>() => FitPowerSpecs.melt,
    _ => null,
  };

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
  ///
  /// A power is [InvalidMove] when the game used its limit (RN-POD-10) or
  /// when it would change nothing (RN-POD-04): the Bee Eye without a placed
  /// piece that is not anchored, the Hourglass while one is running, and
  /// Melt on a piece that is not in the tray or has one cell.
  @override
  RejectionReason? rejectionOf(FitState<C> state, FitMove<C> move) {
    if (powerOf(move) != null && state.powersUsed >= _maxPowers) {
      return const InvalidMove();
    }
    final valid = switch (move) {
      PlaceFitPiece(:final piece, :final anchor) =>
        _cellsOf(state, piece, anchor) != null,
      RotateFitPiece(:final piece, :final rotation) =>
        _turnedOf(state, piece, rotation) != null,
      RemoveFitPiece(:final piece) =>
        _placedCellsOf(state, piece).isNotEmpty && !_isAnchored(state, piece),
      MoveFitPiece(:final piece, :final anchor) =>
        _movedCellsOf(state, piece, anchor) != null &&
            !_isAnchored(state, piece),
      FitEye<C>() => _hasFreePlacedPiece(state),
      FitHourglass(:final at) =>
        _hourglassDuration > Duration.zero &&
            !at.isNegative &&
            !state.freeze.isRunningAt(at),
      FitMelt(:final piece) => _canMelt(state, piece),
    };
    return valid ? null : const InvalidMove();
  }

  /// Whether some piece is placed and the level lets it move (RN-HF-91).
  bool _hasFreePlacedPiece(FitState<C> state) => state.board.contents.values
      .any((piece) => !state.pieces[piece.value].isAnchored);

  /// Whether [piece] is in the tray and has 2 or more cells (RN-HF-93).
  bool _canMelt(FitState<C> state, PieceId piece) =>
      state.tray.contains(piece) && state.shapes[piece.value].cells.length >= 2;

  /// Covers the cells with the piece and counts one move (RN-HF-30, 61),
  /// frees them and counts one (RN-HF-32, 61), takes the piece to the new
  /// cells and counts one (RN-HF-33, 61), or turns the piece in the tray and
  /// counts none (RN-HF-31, 61).
  @override
  Step<C, FitState<C>> apply(FitState<C> state, FitMove<C> move) {
    switch (move) {
      case FitEye<C>():
        final reading = readTheEye(state);
        return Step(
          state.copyWith(powersUsed: state.powersUsed + 1, eye: reading),
          [FitPowerApplied(FitPowerSpecs.eye, eye: reading)],
        );
      case FitHourglass(:final at):
        return Step(
          state.copyWith(
            powersUsed: state.powersUsed + 1,
            freeze: state.freeze.startedAtTime(at, _hourglassDuration),
          ),
          [FitPowerApplied(FitPowerSpecs.hourglass)],
        );
      case FitMelt(:final piece):
        return _melt(state, piece);
      default:
        final step = _applyBoardMove(state, move);
        // The answer of the Bee Eye lasts until the next move (RN-HF-91).
        return state.eye == null
            ? step
            : Step(step.state.copyWith(clearEye: true), step.events);
    }
  }

  /// Changes [piece] for one single cell of its color for each cell it had
  /// (RN-HF-93). The singles come after the pieces of the level, so the
  /// level of the game stays as it was (D-165); the piece is kept in the
  /// state as melted, and undoing the turn brings the whole state back.
  ///
  /// A cell of a topology with two cell types gives a single of its own
  /// type, since the single is taken from the cell of the piece.
  Step<C, FitState<C>> _melt(FitState<C> state, PieceId piece) {
    final topology = state.board.topology;
    final source = state.pieces[piece.value];
    final cells = topology.inReadingOrder(state.shapes[piece.value].cells);
    final base = state.pieces.length;
    final singles = [
      for (final (index, cell) in cells.indexed)
        FitPiece<C>(
          '${source.name}.${index + 1}',
          topology.normalize(Shape.fromCells([cell])),
          source.color,
          modifiers: source.isSpare ? const {FitModifier.spare} : const {},
        ),
    ];
    return Step(
      state.copyWith(
        powersUsed: state.powersUsed + 1,
        singles: [...state.singles, ...singles],
        shapes: [...state.shapes, for (final single in singles) single.shape],
        melted: {...state.melted, piece},
        clearEye: true,
      ),
      [
        FitPowerApplied(
          FitPowerSpecs.melt,
          singles: [
            for (var index = 0; index < singles.length; index++)
              PieceId(base + index),
          ],
        ),
      ],
    );
  }

  Step<C, FitState<C>> _applyBoardMove(FitState<C> state, FitMove<C> move) {
    switch (move) {
      case FitEye<C>() || FitHourglass<C>() || FitMelt<C>():
        throw StateError('a power is not a board move: $move');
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
    if (!state.pieces[piece.value].canRotate) return null;
    if (!topology.basicRotations.contains(rotation)) return null;
    final shape = state.shapes[piece.value];
    final turned = topology.rotate(shape, rotation);
    return turned == shape ? null : turned;
  }

  /// Whether [piece], which is placed, has to stay there (RN-HF-100).
  bool _isAnchored(FitState<C> state, PieceId piece) =>
      state.pieces[piece.value].isAnchored;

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

/// Maps the power the player chose and its target to a typed turn (RN-POD-41):
/// Melt takes the [PieceId] of the tray piece that was tapped, and the
/// Hourglass takes the active time from [activeTime], which only the
/// screen's timer knows (RN-HF-92). Without a timer it builds no Hourglass,
/// since a made-up time would credit seconds that were never stopped.
FitMove<C>? fitPowerMoveOf<C extends Coord>(
  String id,
  Object? target, {
  required Duration? Function() activeTime,
}) => switch ((id, target)) {
  ('fit-eye', null) => FitEye<C>(),
  ('fit-hourglass', null) => switch (activeTime()) {
    final time? => FitHourglass<C>(time),
    null => null,
  },
  ('fit-melt', final int piece) => FitMelt<C>(PieceId(piece)),
  _ => null,
};
