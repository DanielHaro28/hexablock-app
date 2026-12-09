import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:hexa_variants_test_support/hexa_variants_test_support.dart';
import 'package:test/test.dart';

/// Hexa Fit as a test sees it (D-176, ESTRATEGIA-PRUEBAS §5.1).
///
/// A test only says what happens: `given…` changes one piece of a valid
/// level and returns this API so the calls chain, `when…` builds the level
/// and `then…` checks what is visible afterwards. This class drives the
/// [FitLevelBuilder], so a constructor that changes is fixed here and in no
/// test (Martin, cap. 28, p. 252).
///
/// The level starts as E-HF-NIVEL of [FitLevelMother].
final class HexaFitTestApi<C extends Coord> {
  HexaFitTestApi._(
    this._topology, {
    required List<C> figure,
    required Map<String, List<C>> pieces,
    required Map<String, List<C>> solution,
  }) : _figure = List.of(figure),
       _pieces = [
         for (final MapEntry(:key, :value) in pieces.entries) (key, value),
       ],
       _solution = Map.of(solution);

  /// Hexa Fit on hexagons, starting from E-HF-NIVEL.
  static HexaFitTestApi<HexCoord> onHexagons() => HexaFitTestApi._(
    FitLevelMother.topology,
    figure: FitLevelMother.figure,
    pieces: const {'A': FitLevelMother.arc, 'B': FitLevelMother.triangle},
    solution: const {
      'A': FitLevelMother.solutionOfA,
      'B': FitLevelMother.solutionOfB,
    },
  );

  /// Hexa Fit on a grid with two cell types (like triangles ▲ and ▼),
  /// with one domino that covers a figure of two cells (RNF-04, D-25).
  static HexaFitTestApi<FakeCoord> onTwoCellTypes() => HexaFitTestApi._(
    const FakeCheckeredTopology(),
    figure: const [FakeCoord(1, 1), FakeCoord(2, 1)],
    pieces: const {
      'A': [FakeCoord(0, 0), FakeCoord(1, 0)],
    },
    solution: const {
      'A': [FakeCoord(1, 1), FakeCoord(2, 1)],
    },
  );

  final GridTopology<C> _topology;
  List<C> _figure;
  final List<(String, List<C>)> _pieces;
  final Map<String, List<C>> _solution;
  StarThresholds? _thresholds = FitLevelMother.thresholds;
  final String _id = FitLevelMother.id;
  final int _order = 1;

  FitLevel<C>? _level;
  InvalidFitLevel? _rejection;

  /// The figure of the level is [cells].
  HexaFitTestApi<C> givenTheFigure(List<C> cells) {
    _figure = cells;
    return this;
  }

  /// The piece [name] has the cells [shape] instead of its own.
  HexaFitTestApi<C> givenTheShapeOf(String name, List<C> shape) {
    final index = _pieces.indexWhere((piece) => piece.$1 == name);
    _pieces[index] = (name, shape);
    return this;
  }

  /// The level has one more piece, [name] with [shape].
  HexaFitTestApi<C> givenAnotherPiece(String name, List<C> shape) {
    _pieces.add((name, shape));
    return this;
  }

  /// The reference solution puts [name] on [cells].
  HexaFitTestApi<C> givenTheSolutionOf(String name, List<C> cells) {
    _solution[name] = cells;
    return this;
  }

  /// The reference solution says nothing about [name].
  HexaFitTestApi<C> givenNoSolutionOf(String name) {
    _solution.remove(name);
    return this;
  }

  /// The thresholds are [moves] and [time].
  HexaFitTestApi<C> givenTheThresholds({
    required int moves,
    required Duration time,
  }) {
    _thresholds = StarThresholds(moves: moves, time: time);
    return this;
  }

  /// The level was never given its star thresholds.
  HexaFitTestApi<C> givenNoThresholds() {
    _thresholds = null;
    return this;
  }

  /// The level is built with its builder.
  void whenTheLevelIsBuilt() {
    final builder = FitLevelBuilder(_topology)..withFigure(_figure);
    builder
      ..withId(_id)
      ..withOrder(_order);
    if (_thresholds case final thresholds?) {
      builder.withStarThresholds(thresholds);
    }
    for (final (name, shape) in _pieces) {
      builder.withPiece(name, shape, FitLevelMother.teal);
    }
    _solution.forEach(builder.withSolution);
    try {
      _level = builder.build();
    } on InvalidFitLevel catch (rejection) {
      _rejection = rejection;
    }
  }

  /// The level was built, with a figure of [cells] cells and no piece on
  /// it.
  void thenTheLevelHasAnEmptyFigureOf(int cells) {
    expect(_rejection, isNull);
    expect(_level!.figure.cells, hasLength(cells));
    expect(_level!.figure.contents, isEmpty);
  }

  /// The pieces of the level are called [names], in that order.
  void thenThePiecesAre(List<String> names) {
    expect([for (final piece in _level!.pieces) piece.name], names);
  }

  /// The piece [name] of the level has the cells [cells].
  void thenThePieceHasTheCells(String name, Set<C> cells) {
    final piece = _level!.pieces.singleWhere((piece) => piece.name == name);
    expect(piece.shape.cells, cells);
  }

  /// The level keeps the thresholds [moves] and [time].
  void thenTheThresholdsAre({required int moves, required Duration time}) {
    expect(_level!.thresholds, StarThresholds(moves: moves, time: time));
  }

  /// The level was rejected because of [problem].
  void thenTheLevelIsRejectedFor(FitLevelProblem problem) {
    expect(_level, isNull);
    expect(_rejection?.problem, problem);
  }
}
