import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants/hexa_variants.dart';

/// Valid Hexa Fit levels for the tests, built in one place (D-176;
/// Khorikov, p. 45).
///
/// The default level is E-HF-NIVEL of 02-RN-HEXA-FIT §13: a figure of 6
/// cells covered by an arc and a triangle of 3 cells each, with the
/// thresholds of D-54 for 2 pieces (3 moves, 40 s).
abstract final class FitLevelMother {
  /// The hexagonal topology of every example of 02-RN-HEXA-FIT.
  static const topology = HexTopology();

  /// The id of E-HF-NIVEL.
  static const id = 'fit-hex-001';

  /// The figure of E-HF-NIVEL.
  static const figure = [
    HexCoord(2, -1),
    HexCoord(0, 0),
    HexCoord(1, 0),
    HexCoord(2, 0),
    HexCoord(0, 1),
    HexCoord(1, 1),
  ];

  /// The initial orientation of piece A, an arc of 3 cells.
  static const arc = [HexCoord(0, 0), HexCoord(1, 0), HexCoord(1, 1)];

  /// The initial orientation of piece B, a triangle of 3 cells.
  static const triangle = [HexCoord(0, 0), HexCoord(1, 0), HexCoord(0, 1)];

  /// Where A goes in the reference solution: its shape turned one step.
  static const solutionOfA = [HexCoord(2, -1), HexCoord(2, 0), HexCoord(1, 1)];

  /// Where B goes in the reference solution: its shape as it comes.
  static const solutionOfB = [HexCoord(0, 0), HexCoord(1, 0), HexCoord(0, 1)];

  /// The color of piece A in the level of the contract.
  static const teal = FitColor('teal');

  /// The color of piece B in the level of the contract.
  static const orange = FitColor('orange');

  /// The thresholds of E-HF-NIVEL: 3 moves and 40 seconds.
  static const thresholds = StarThresholds(
    moves: 3,
    time: Duration(seconds: 40),
  );

  /// E-HF-NIVEL.
  static FitLevel<HexCoord> level({String id = id, int order = 1}) =>
      (FitLevelBuilder(topology)
            ..withId(id)
            ..withOrder(order)
            ..withFigure(figure)
            ..withPiece('A', arc, teal)
            ..withPiece('B', triangle, orange)
            ..withSolution('A', solutionOfA)
            ..withSolution('B', solutionOfB)
            ..withStarThresholds(thresholds))
          .build();

  /// A level of three single-cell pieces in a row, for the tests that need
  /// a game still going on after two placements.
  static FitLevel<HexCoord> threeSingles({String id = 'fit-hex-900'}) {
    const row = [HexCoord(0, 0), HexCoord(1, 0), HexCoord(2, 0)];
    final builder = FitLevelBuilder(topology)
      ..withId(id)
      ..withOrder(1)
      ..withFigure(row)
      ..withStarThresholds(
        const StarThresholds(moves: 4, time: Duration(seconds: 60)),
      );
    for (final (index, cell) in row.indexed) {
      builder
        ..withPiece('$index', const [HexCoord(0, 0)], teal)
        ..withSolution('$index', [cell]);
    }
    return builder.build();
  }

  /// A level of two single-cell pieces and a domino, in a row of four
  /// cells: the game still goes on after the two singles are placed, and
  /// the domino (piece 2) is the one that can be turned (E-HF-3).
  static FitLevel<HexCoord> twoSinglesAndADomino({String id = 'fit-hex-901'}) {
    const row = [
      HexCoord(0, 0),
      HexCoord(1, 0),
      HexCoord(2, 0),
      HexCoord(3, 0),
    ];
    return (FitLevelBuilder(topology)
          ..withId(id)
          ..withOrder(1)
          ..withFigure(row)
          ..withStarThresholds(
            const StarThresholds(moves: 4, time: Duration(seconds: 60)),
          )
          ..withPiece('0', const [HexCoord(0, 0)], teal)
          ..withPiece('1', const [HexCoord(0, 0)], teal)
          ..withPiece('2', const [HexCoord(0, 0), HexCoord(1, 0)], orange)
          ..withSolution('0', const [HexCoord(0, 0)])
          ..withSolution('1', const [HexCoord(1, 0)])
          ..withSolution('2', const [HexCoord(2, 0), HexCoord(3, 0)]))
        .build();
  }

  /// The levels [levels] by id: the catalog a factory receives (D-125).
  static Map<String, FitLevel<C>> catalog<C extends Coord>(
    Iterable<FitLevel<C>> levels,
  ) => {for (final level in levels) level.id: level};
}
