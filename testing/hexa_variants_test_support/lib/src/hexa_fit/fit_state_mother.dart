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

  /// E-HF-NIVEL with B melted into three single cells, the first one placed
  /// on (0,1), two powers used and an Hourglass started 10 s into the game
  /// (RN-HF-92, RN-HF-93, RN-POD-16).
  static FitState<HexCoord> afterMeltingB() {
    final start = FitStateMother.start();
    final singles = [
      for (var index = 1; index <= 3; index++)
        FitPiece<HexCoord>(
          'B.$index',
          Shape.fromCells(const [HexCoord(0, 0)]),
          FitLevelMother.orange,
        ),
    ];
    return start.copyWith(
      board: start.board.withCells({const HexCoord(0, 1): const PieceId(2)}),
      shapes: [...start.shapes, for (final single in singles) single.shape],
      moves: 1,
      powersUsed: 2,
      freeze: const FitFreeze.of(
        closed: Duration.zero,
        startedAt: Duration(seconds: 10),
        length: Duration(seconds: 20),
      ),
      singles: singles,
      melted: {pieceB},
    );
  }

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
