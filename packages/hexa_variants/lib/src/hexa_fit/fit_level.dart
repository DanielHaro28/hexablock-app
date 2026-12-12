import 'package:hexa_engine/hexa_engine.dart';

import 'fit_piece.dart';

/// The two star thresholds of a level (RN-HF-62): `m` [moves] and `t`
/// [time].
///
/// Plain data: [FitLevelBuilder] checks that they make sense (RN-HF-63).
final class StarThresholds {
  /// Up to [moves] moves earn a star, and up to [time] another.
  const StarThresholds({required this.moves, required this.time});

  /// The most moves that still earn the star of the moves (`m`).
  final int moves;

  /// The most active time that still earns the star of the time (`t`).
  final Duration time;

  @override
  bool operator ==(Object other) =>
      other is StarThresholds && other.moves == moves && other.time == time;

  @override
  int get hashCode => Object.hash(moves, time);

  @override
  String toString() => 'StarThresholds($moves moves, $time)';
}

/// A valid Hexa Fit level (RN-HF-11): the figure to cover, its pieces in
/// their initial orientation, with their modifiers, and its star thresholds.
///
/// Only [FitLevelBuilder] makes one, so a level that exists passed
/// RN-HF-12 and RN-HF-14. Immutable and compared by value, so the state that keeps it
/// still compares by value (D-165).
final class FitLevel<C extends Coord> {
  FitLevel._({
    required this.id,
    required this.order,
    required this.figure,
    required List<FitPiece<C>> pieces,
    required this.thresholds,
    required Map<String, Set<C>> solution,
  }) : pieces = List.unmodifiable(pieces),
       solution = Map.unmodifiable({
         for (final MapEntry(:key, :value) in solution.entries)
           key: Set<C>.unmodifiable(value),
       });

  /// The `id` of the level contract (D-47), such as `fit-hex-001`.
  final String id;

  /// Its place in the list of levels (RN-COM-70), the number the player
  /// reads.
  final int order;

  /// The figure to cover, with every cell empty (RN-HF-10).
  final Board<C, PieceId> figure;

  /// The pieces, in the order of the level (RN-HF-20): a [PieceId] is a
  /// place in this list.
  final List<FitPiece<C>> pieces;

  /// What earns the stars of the moves and the time.
  final StarThresholds thresholds;

  /// The reference solution: the cells each piece covers, by its name. A
  /// spare piece has none (RN-HF-14). It
  /// proves that the level can be solved, and a saved game keeps it so that
  /// the level can be checked again when it is read (D-165). It is never
  /// shown to the player (RN-HF-13).
  final Map<String, Set<C>> solution;

  @override
  bool operator ==(Object other) =>
      other is FitLevel<C> &&
      other.id == id &&
      other.order == order &&
      other.figure == figure &&
      other.thresholds == thresholds &&
      _samePieces(other.pieces) &&
      _sameSolution(other.solution);

  bool _sameSolution(Map<String, Set<C>> others) =>
      others.length == solution.length &&
      solution.entries.every((entry) {
        final cells = others[entry.key];
        return cells != null &&
            cells.length == entry.value.length &&
            cells.containsAll(entry.value);
      });

  bool _samePieces(List<FitPiece<C>> others) {
    if (others.length != pieces.length) return false;
    for (var i = 0; i < pieces.length; i++) {
      if (others[i] != pieces[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode =>
      Object.hash(id, order, figure, thresholds, Object.hashAll(pieces));

  @override
  String toString() => 'FitLevel($id, ${pieces.length} pieces)';
}

/// Why a Hexa Fit level was rejected (RN-HF-12).
enum FitLevelProblem {
  /// The id, the order, the figure or the thresholds were never given.
  incomplete,

  /// The figure has no cell.
  figure,

  /// (a) The cells of the pieces that are not spare do not add up to those
  /// of the figure (RN-HF-14).
  area,

  /// (b) A piece does not have 1 to 6 cells.
  pieceSize,

  /// (b) The cells of a piece are not connected.
  pieceNotConnected,

  /// (c) Two pieces have the same name.
  repeatedPiece,

  /// (d) The solution misses a piece or names one the level does not have,
  /// or one that is spare (RN-HF-14).
  solutionPieces,

  /// (d) A cell of the solution is not in the figure.
  solutionOutsideFigure,

  /// (d) Two pieces of the solution share a cell.
  solutionOverlap,

  /// (e) A piece does not take as many cells as its shape has.
  solutionSize,

  /// (f) The cells of a piece are not an orientation of its shape, moved.
  solutionShape,

  /// (g) Fewer moves than pieces, or no time (RN-HF-63).
  starThresholds,

  /// A piece is anchored and spare at once (RN-HF-14).
  anchoredSpare,

  /// (h) A piece that cannot turn is turned in the solution (RN-HF-14).
  solutionRotated,

  /// (i) Every piece is anchored or spare, so there is nothing to place
  /// (RN-HF-14).
  nothingToPlace,
}

/// A Hexa Fit level that breaks RN-HF-12, and the [problem] it has.
///
/// An exception, not an error: a level comes from outside the app (bundled
/// or downloaded, RN-COM-71, SEC-MOB-06), so it can be wrong without a
/// programming mistake.
final class InvalidFitLevel implements Exception {
  /// The level [levelId] (if it had one) is rejected because of [problem].
  const InvalidFitLevel(this.levelId, this.problem);

  /// The id the level declared, if any.
  final String? levelId;

  /// Which validation failed.
  final FitLevelProblem problem;

  @override
  String toString() => 'InvalidFitLevel($levelId, ${problem.name})';
}

/// Builds a Hexa Fit level step by step and validates it at the end
/// (Builder, ARQ-02 §11, RN-HF-12).
///
/// The JSON mapper of the app is the director, and the validator of the
/// downloaded levels uses the same builder (D-19). Every step returns this
/// builder, so the steps chain.
final class FitLevelBuilder<C extends Coord> {
  /// A builder of levels on [topology].
  FitLevelBuilder(this._topology);

  /// The most cells a piece can have (RN-HF-12 b).
  static const maxPieceCells = 6;

  final GridTopology<C> _topology;
  String? _id;
  int? _order;
  Set<C>? _figure;
  StarThresholds? _thresholds;
  final List<(String, Set<C>, FitColor, Set<FitModifier>)> _pieces = [];
  final Map<String, Set<C>> _solution = {};

  /// The level is [id].
  FitLevelBuilder<C> withId(String id) {
    _id = id;
    return this;
  }

  /// The level is number [order] in the list.
  FitLevelBuilder<C> withOrder(int order) {
    _order = order;
    return this;
  }

  /// The figure to cover has exactly [cells].
  FitLevelBuilder<C> withFigure(Iterable<C> cells) {
    _figure = Set.of(cells);
    return this;
  }

  /// The next piece is [name], with [cells] in its initial orientation,
  /// drawn in [color] and with [modifiers] (RN-HF-14).
  FitLevelBuilder<C> withPiece(
    String name,
    Iterable<C> cells,
    FitColor color, {
    Set<FitModifier> modifiers = const {},
  }) {
    _pieces.add((name, Set.of(cells), color, Set.of(modifiers)));
    return this;
  }

  /// The reference solution puts the piece [name] on [cells].
  FitLevelBuilder<C> withSolution(String name, Iterable<C> cells) {
    _solution[name] = Set.of(cells);
    return this;
  }

  /// The level gives its stars with [thresholds].
  FitLevelBuilder<C> withStarThresholds(StarThresholds thresholds) {
    _thresholds = thresholds;
    return this;
  }

  /// The level, once every step was given and RN-HF-12 and RN-HF-14 hold.
  ///
  /// Throws an [InvalidFitLevel] with the first problem found: modifiers
  /// that do not go together, then (a) to (g) of RN-HF-12, then (h) and (i)
  /// of RN-HF-14. That every cell of the figure is covered (d) follows from
  /// (a), (e) and no cell outside or repeated.
  FitLevel<C> build() {
    final (id, order, figure, thresholds) = (_id, _order, _figure, _thresholds);
    if (id == null || order == null || figure == null || thresholds == null) {
      throw InvalidFitLevel(id, FitLevelProblem.incomplete);
    }
    _check(id, figure.isNotEmpty, FitLevelProblem.figure);
    var area = 0;
    for (final (_, cells, _, modifiers) in _pieces) {
      _check(
        id,
        !modifiers.containsAll(const [FitModifier.anchored, FitModifier.spare]),
        FitLevelProblem.anchoredSpare,
      );
      if (!modifiers.contains(FitModifier.spare)) area += cells.length;
    }
    _check(id, area == figure.length, FitLevelProblem.area);
    for (final (_, cells, _, _) in _pieces) {
      _check(
        id,
        cells.isNotEmpty && cells.length <= maxPieceCells,
        FitLevelProblem.pieceSize,
      );
      _check(id, _connected(cells), FitLevelProblem.pieceNotConnected);
    }
    final names = {for (final (name, _, _, _) in _pieces) name};
    _check(id, names.length == _pieces.length, FitLevelProblem.repeatedPiece);
    _checkSolution(id, figure);
    _check(
      id,
      thresholds.moves >= _pieces.length && thresholds.time > Duration.zero,
      FitLevelProblem.starThresholds,
    );
    for (final (name, cells, _, modifiers) in _inTheFigure) {
      if (!modifiers.contains(FitModifier.noRotate)) continue;
      _check(
        id,
        _normalized(_solution[name]!) == _normalized(cells),
        FitLevelProblem.solutionRotated,
      );
    }
    _check(
      id,
      _inTheFigure.any((piece) => !piece.$4.contains(FitModifier.anchored)),
      FitLevelProblem.nothingToPlace,
    );
    return FitLevel._(
      id: id,
      order: order,
      figure: Board<C, PieceId>(_topology, figure),
      pieces: [
        for (final (name, cells, color, modifiers) in _pieces)
          FitPiece(name, _normalized(cells), color, modifiers: modifiers),
      ],
      thresholds: thresholds,
      solution: _solution,
    );
  }

  /// The pieces that go in the figure: all but the spare ones (RN-HF-14).
  Iterable<(String, Set<C>, FitColor, Set<FitModifier>)> get _inTheFigure =>
      _pieces.where((piece) => !piece.$4.contains(FitModifier.spare));

  Shape<C> _normalized(Set<C> cells) =>
      _topology.normalize(Shape.fromCells(cells));

  /// (d), (e) and (f), in that order for the whole solution.
  void _checkSolution(String id, Set<C> figure) {
    final names = {for (final (name, _, _, _) in _inTheFigure) name};
    _check(
      id,
      _solution.length == names.length && names.every(_solution.containsKey),
      FitLevelProblem.solutionPieces,
    );
    final covered = <C>{};
    for (final cells in _solution.values) {
      _check(
        id,
        cells.every(figure.contains),
        FitLevelProblem.solutionOutsideFigure,
      );
      for (final cell in cells) {
        _check(id, covered.add(cell), FitLevelProblem.solutionOverlap);
      }
    }
    for (final (name, cells, _, _) in _inTheFigure) {
      _check(
        id,
        _solution[name]!.length == cells.length,
        FitLevelProblem.solutionSize,
      );
    }
    for (final (name, cells, _, _) in _inTheFigure) {
      final placed = _normalized(_solution[name]!);
      _check(
        id,
        _topology.orientations(Shape.fromCells(cells)).contains(placed),
        FitLevelProblem.solutionShape,
      );
    }
  }

  /// Whether every cell of [cells] is reached from the first one through
  /// neighbors that are also in it (RN-COM-11).
  bool _connected(Set<C> cells) {
    final reached = <C>{cells.first};
    final pending = [cells.first];
    while (pending.isNotEmpty) {
      for (final neighbor in _topology.neighbors(pending.removeLast())) {
        if (cells.contains(neighbor) && reached.add(neighbor)) {
          pending.add(neighbor);
        }
      }
    }
    return reached.length == cells.length;
  }

  static void _check(String id, bool holds, FitLevelProblem problem) {
    if (!holds) throw InvalidFitLevel(id, problem);
  }
}
