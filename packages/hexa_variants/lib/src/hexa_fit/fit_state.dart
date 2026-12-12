import 'package:hexa_engine/hexa_engine.dart';

import 'fit_level.dart';
import 'fit_piece.dart';
import 'fit_powers.dart';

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
    this.powersUsed = 0,
    this.eye,
    this.freeze = const FitFreeze(),
    List<FitPiece<C>> singles = const [],
    Set<PieceId> melted = const {},
  }) : shapes = List.unmodifiable(shapes),
       singles = List.unmodifiable(singles),
       melted = Set.unmodifiable(melted),
       pieces = List.unmodifiable([...level.pieces, ...singles]) {
    if (shapes.length != pieces.length) {
      throw ArgumentError.value(shapes.length, 'shapes', 'one per piece');
    }
    if (moves < 0) {
      throw ArgumentError.value(moves, 'moves', 'must not be negative');
    }
    if (powersUsed < 0) {
      throw ArgumentError.value(
        powersUsed,
        'powersUsed',
        'must not be negative',
      );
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

  /// The powers used in this game, which undo does not give back
  /// (RN-POD-12, RN-POD-16).
  final int powersUsed;

  /// What the Bee Eye said, until the next move (RN-HF-91).
  final FitEyeReading? eye;

  /// The time the Hourglass stopped (RN-HF-92).
  final FitFreeze freeze;

  /// The single cells that melted pieces became, after the pieces of the
  /// level: the piece of the level is never changed (D-165, RN-HF-93).
  final List<FitPiece<C>> singles;

  /// The pieces that were melted: they are not in the tray any more
  /// (RN-HF-93). Undoing the melt brings the state back, so the piece
  /// returns whole.
  final Set<PieceId> melted;

  /// Every piece of the game: the ones of the level and the singles of the
  /// melted ones, in the order of [shapes].
  final List<FitPiece<C>> pieces;

  /// The time the player is credited with at [activeTime], with what the
  /// Hourglass stopped taken off (RN-HF-92). The stars and the clock on the
  /// screen use it, never the raw active time.
  Duration playedTime(Duration activeTime) =>
      activeTime - freeze.taken(activeTime);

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
      for (var index = 0; index < pieces.length; index++)
        if (!placed.contains(PieceId(index)) &&
            !melted.contains(PieceId(index)))
          PieceId(index),
    ];
  }

  /// A copy of this state with the given fields changed. The level never
  /// changes during a game (D-165). [clearEye] drops the answer of the Bee
  /// Eye, which `eye: null` cannot say.
  FitState<C> copyWith({
    Board<C, PieceId>? board,
    List<Shape<C>>? shapes,
    int? moves,
    int? powersUsed,
    FitEyeReading? eye,
    bool clearEye = false,
    FitFreeze? freeze,
    List<FitPiece<C>>? singles,
    Set<PieceId>? melted,
  }) => FitState(
    level: level,
    board: board ?? this.board,
    shapes: shapes ?? this.shapes,
    moves: moves ?? this.moves,
    powersUsed: powersUsed ?? this.powersUsed,
    eye: clearEye ? null : eye ?? this.eye,
    freeze: freeze ?? this.freeze,
    singles: singles ?? this.singles,
    melted: melted ?? this.melted,
  );

  @override
  bool operator ==(Object other) =>
      other is FitState<C> &&
      other.level == level &&
      other.board == board &&
      other.moves == moves &&
      other.powersUsed == powersUsed &&
      other.eye == eye &&
      other.freeze == freeze &&
      other.melted.length == melted.length &&
      other.melted.containsAll(melted) &&
      _sameSingles(other.singles) &&
      _sameShapes(other.shapes);

  bool _sameSingles(List<FitPiece<C>> others) {
    if (others.length != singles.length) return false;
    for (var index = 0; index < singles.length; index++) {
      if (others[index] != singles[index]) return false;
    }
    return true;
  }

  bool _sameShapes(List<Shape<C>> others) {
    if (others.length != shapes.length) return false;
    for (var index = 0; index < shapes.length; index++) {
      if (others[index] != shapes[index]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(
    level,
    board,
    moves,
    powersUsed,
    eye,
    freeze,
    Object.hashAllUnordered(melted),
    Object.hashAll(singles),
    Object.hashAll(shapes),
  );

  @override
  String toString() => 'FitState(${level.id}, moves: $moves, $board)';
}
