import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants/hexa_variants.dart';

import 'fit_level_mother.dart';

/// Valid Hexa Fit states for the tests, built in one place (D-176).
abstract final class FitStateMother {
  /// Piece A of E-HF-NIVEL.
  static const pieceA = PieceId(0);

  /// Piece B of E-HF-NIVEL.
  static const pieceB = PieceId(1);

  /// The start of [level], by default E-HF-NIVEL.
  static FitState<HexCoord> start([FitLevel<HexCoord>? level]) =>
      FitState.start(level ?? FitLevelMother.level());

  /// E-HF-NIVEL after step 4 of E-HF-1: A, turned one step, covers
  /// (2,−1), (2,0) and (1,1) after 2 moves. B is in the tray.
  static FitState<HexCoord> afterStep4() {
    final start = FitStateMother.start();
    return start.copyWith(
      board: start.board.withCells({
        for (final cell in FitLevelMother.solutionOfA) cell: pieceA,
      }),
      shapes: [
        Shape.fromCells(const [
          HexCoord(0, 0),
          HexCoord(0, 1),
          HexCoord(-1, 2),
        ]),
        start.shapes[1],
      ],
      moves: 2,
    );
  }
}
