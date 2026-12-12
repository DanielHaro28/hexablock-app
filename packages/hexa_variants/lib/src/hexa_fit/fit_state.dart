import 'package:hexa_engine/hexa_engine.dart';

import 'fit_level.dart';
import 'fit_piece.dart';

/// The state of a Hexa Fit game (ARQ-02 §4.2): immutable, so a turn returns
/// a new one.
///
/// It keeps the [level] it is played on, with its figure, pieces and
/// thresholds, so a saved game goes on with that version even if the server
/// updates the level (D-165, RN-COM-115). The [board] is the figure, each
/// cell empty or covered by a piece (RN-HF-01); [shapes] has the current
/// orientation of every piece (RN-HF-31, 32), and [moves] the moves that
/// count for the stars (RN-HF-61).
final class FitState<C extends Coord>
    implements GameState<C, PieceId>, ILevelBased {
  /// A state of [level] with [board], the orientation of each piece in
  /// [shapes] (in the order of the level) and [moves] moves.
  ///
  /// Throws an [ArgumentError] if [shapes] does not have one shape per
  /// piece or [moves] is negative.
  FitState({
    required this.level,
    required this.board,
    required List<Shape<C>> shapes,
    this.moves = 0,
  }) : shapes = List.unmodifiable(shapes) {
    if (shapes.length != level.pieces.length) {
      throw ArgumentError.value(shapes.length, 'shapes', 'one per piece');
    }
    if (moves < 0) {
      throw ArgumentError.value(moves, 'moves', 'must not be negative');
    }
  }

  /// The start of [level]: every piece in the tray in its initial
  /// orientation (RN-HF-20), except the anchored ones, already on the cells
  /// and with the orientation of the reference solution (RN-HF-100).
  FitState.start(FitLevel<C> level)
    : this(
        level: level,
        board: level.figure.withCells({
          for (final (index, piece) in level.pieces.indexed)
            if (piece.isAnchored)
              for (final cell in level.solution[piece.name]!)
                cell: PieceId(index),
        }),
        shapes: [
          for (final piece in level.pieces)
            piece.isAnchored
                ? level.figure.topology.normalize(
                    Shape.fromCells(level.solution[piece.name]!),
                  )
                : piece.shape,
        ],
      );

  /// The level being played, as it was when the game started (D-165).
  final FitLevel<C> level;

  @override
  final Board<C, PieceId> board;

  /// The current orientation of each piece, in the order of the level.
  final List<Shape<C>> shapes;

  /// The moves that count for the stars (RN-HF-61).
  final int moves;

  /// Hexa Fit has no score (RN-HF-60): its attempts are compared by stars,
  /// time and moves.
  @override
  int get score => 0;

  @override
  String get levelId => level.id;

  /// The pieces still in the tray, in the order of the level (RN-HF-20).
  List<PieceId> get tray {
    final placed = board.contents.values.toSet();
    return [
      for (var index = 0; index < level.pieces.length; index++)
        if (!placed.contains(PieceId(index))) PieceId(index),
    ];
  }

  /// A copy of this state with the given fields changed. The level never
  /// changes during a game (D-165).
  FitState<C> copyWith({
    Board<C, PieceId>? board,
    List<Shape<C>>? shapes,
    int? moves,
  }) => FitState(
    level: level,
    board: board ?? this.board,
    shapes: shapes ?? this.shapes,
    moves: moves ?? this.moves,
  );

  @override
  bool operator ==(Object other) =>
      other is FitState<C> &&
      other.level == level &&
      other.board == board &&
      other.moves == moves &&
      _sameShapes(other.shapes);

  bool _sameShapes(List<Shape<C>> others) {
    if (others.length != shapes.length) return false;
    for (var index = 0; index < shapes.length; index++) {
      if (others[index] != shapes[index]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(level, board, moves, Object.hashAll(shapes));

  @override
  String toString() => 'FitState(${level.id}, moves: $moves, $board)';
}
