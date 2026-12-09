import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:test/test.dart';

import '../support/hexa_fit_test_api.dart';

void main() {
  group('E-HF-NIVEL', () {
    test('should_build_an_empty_figure_when_the_level_is_the_example', () {
      // Arrange
      final fit = HexaFitTestApi.onHexagons();

      // Act
      fit.whenTheLevelIsBuilt();

      // Assert
      fit
        ..thenTheLevelHasAnEmptyFigureOf(6)
        ..thenThePiecesAre(['A', 'B'])
        ..thenTheThresholdsAre(moves: 3, time: const Duration(seconds: 40));
    });

    test('should_fail_a_when_piece_b_has_4_cells', () {
      // Arrange
      final fit = HexaFitTestApi.onHexagons().givenTheShapeOf('B', const [
        HexCoord(0, 0),
        HexCoord(1, 0),
        HexCoord(0, 1),
        HexCoord(1, 1),
      ]);

      // Act
      fit.whenTheLevelIsBuilt();

      // Assert
      fit.thenTheLevelIsRejectedFor(FitLevelProblem.area);
    });

    test('should_fail_d_when_the_solution_leaves_the_figure', () {
      // Arrange
      final fit = HexaFitTestApi.onHexagons().givenTheSolutionOf('A', const [
        HexCoord(3, 0),
        HexCoord(2, 0),
        HexCoord(1, 1),
      ]);

      // Act
      fit.whenTheLevelIsBuilt();

      // Assert
      fit.thenTheLevelIsRejectedFor(FitLevelProblem.solutionOutsideFigure);
    });

    test('should_fail_f_when_the_solution_puts_a_straight_line', () {
      // Arrange: B takes the other three cells, as check_contracts.py does,
      // so only (f) is broken.
      final fit = HexaFitTestApi.onHexagons()
          .givenTheSolutionOf('A', const [
            HexCoord(0, 0),
            HexCoord(1, 0),
            HexCoord(2, 0),
          ])
          .givenTheSolutionOf('B', const [
            HexCoord(0, 1),
            HexCoord(1, 1),
            HexCoord(2, -1),
          ]);

      // Act
      fit.whenTheLevelIsBuilt();

      // Assert
      fit.thenTheLevelIsRejectedFor(FitLevelProblem.solutionShape);
    });
  });

  group('RN-HF-12', () {
    test('should_reject_the_level_when_a_piece_has_7_cells', () {
      // Arrange: a figure of 7 cells and one piece that covers it.
      const hexagon = [
        HexCoord(0, -1),
        HexCoord(1, -1),
        HexCoord(-1, 0),
        HexCoord(0, 0),
        HexCoord(1, 0),
        HexCoord(-1, 1),
        HexCoord(0, 1),
      ];
      final fit = HexaFitTestApi.onHexagons()
          .givenTheFigure([...hexagon, const HexCoord(2, -1)])
          .givenTheShapeOf('A', hexagon)
          .givenTheShapeOf('B', const [HexCoord(0, 0)]);

      // Act
      fit.whenTheLevelIsBuilt();

      // Assert
      fit.thenTheLevelIsRejectedFor(FitLevelProblem.pieceSize);
    });

    test('should_reject_the_level_when_a_piece_is_not_connected', () {
      // Arrange
      final fit = HexaFitTestApi.onHexagons().givenTheShapeOf('A', const [
        HexCoord(0, 0),
        HexCoord(1, 0),
        HexCoord(4, 0),
      ]);

      // Act
      fit.whenTheLevelIsBuilt();

      // Assert
      fit.thenTheLevelIsRejectedFor(FitLevelProblem.pieceNotConnected);
    });

    test('should_reject_the_level_when_two_pieces_share_a_name', () {
      // Arrange: three pieces that add up to the figure.
      final fit = HexaFitTestApi.onHexagons()
          .givenTheShapeOf('B', const [HexCoord(0, 0), HexCoord(1, 0)])
          .givenAnotherPiece('B', const [HexCoord(0, 0)]);

      // Act
      fit.whenTheLevelIsBuilt();

      // Assert
      fit.thenTheLevelIsRejectedFor(FitLevelProblem.repeatedPiece);
    });

    test('should_reject_the_level_when_a_piece_has_no_solution', () {
      // Arrange
      final fit = HexaFitTestApi.onHexagons().givenNoSolutionOf('B');

      // Act
      fit.whenTheLevelIsBuilt();

      // Assert
      fit.thenTheLevelIsRejectedFor(FitLevelProblem.solutionPieces);
    });

    test('should_reject_the_level_when_the_solution_has_an_unknown_piece', () {
      // Arrange
      final fit = HexaFitTestApi.onHexagons().givenTheSolutionOf('C', const [
        HexCoord(0, 0),
      ]);

      // Act
      fit.whenTheLevelIsBuilt();

      // Assert
      fit.thenTheLevelIsRejectedFor(FitLevelProblem.solutionPieces);
    });

    test('should_reject_the_level_when_two_solutions_overlap', () {
      // Arrange
      final fit = HexaFitTestApi.onHexagons().givenTheSolutionOf('B', const [
        HexCoord(0, 0),
        HexCoord(1, 0),
        HexCoord(1, 1),
      ]);

      // Act
      fit.whenTheLevelIsBuilt();

      // Assert
      fit.thenTheLevelIsRejectedFor(FitLevelProblem.solutionOverlap);
    });

    test('should_reject_the_level_when_a_solution_has_other_cell_count', () {
      // Arrange
      final fit = HexaFitTestApi.onHexagons()
          .givenTheSolutionOf('A', const [HexCoord(2, -1), HexCoord(2, 0)])
          .givenTheSolutionOf('B', const [
            HexCoord(0, 0),
            HexCoord(1, 0),
            HexCoord(0, 1),
            HexCoord(1, 1),
          ]);

      // Act
      fit.whenTheLevelIsBuilt();

      // Assert
      fit.thenTheLevelIsRejectedFor(FitLevelProblem.solutionSize);
    });
  });

  group('RN-HF-63', () {
    test('should_reject_the_level_when_the_moves_are_below_the_pieces', () {
      // Arrange
      final fit = HexaFitTestApi.onHexagons().givenTheThresholds(
        moves: 1,
        time: const Duration(seconds: 40),
      );

      // Act
      fit.whenTheLevelIsBuilt();

      // Assert
      fit.thenTheLevelIsRejectedFor(FitLevelProblem.starThresholds);
    });

    test('should_accept_the_level_when_the_moves_equal_the_pieces', () {
      // Arrange
      final fit = HexaFitTestApi.onHexagons().givenTheThresholds(
        moves: 2,
        time: const Duration(seconds: 40),
      );

      // Act
      fit.whenTheLevelIsBuilt();

      // Assert
      fit.thenTheThresholdsAre(moves: 2, time: const Duration(seconds: 40));
    });

    test('should_reject_the_level_when_the_time_is_zero', () {
      // Arrange
      final fit = HexaFitTestApi.onHexagons().givenTheThresholds(
        moves: 3,
        time: Duration.zero,
      );

      // Act
      fit.whenTheLevelIsBuilt();

      // Assert
      fit.thenTheLevelIsRejectedFor(FitLevelProblem.starThresholds);
    });
  });

  group('RN-HF-11', () {
    test('should_normalize_a_piece_when_it_comes_away_from_the_origin', () {
      // Arrange: the arc of A, moved (RN-COM-15).
      final fit = HexaFitTestApi.onHexagons().givenTheShapeOf('A', const [
        HexCoord(2, 3),
        HexCoord(3, 3),
        HexCoord(3, 4),
      ]);

      // Act
      fit.whenTheLevelIsBuilt();

      // Assert
      fit.thenThePieceHasTheCells('A', {
        const HexCoord(0, 0),
        const HexCoord(1, 0),
        const HexCoord(1, 1),
      });
    });

    test('should_reject_the_level_when_the_figure_has_no_cell', () {
      // Arrange
      final fit = HexaFitTestApi.onHexagons().givenTheFigure(const []);

      // Act
      fit.whenTheLevelIsBuilt();

      // Assert
      fit.thenTheLevelIsRejectedFor(FitLevelProblem.figure);
    });

    test('should_reject_the_level_when_a_part_was_never_given', () {
      // Arrange
      final fit = HexaFitTestApi.onHexagons().givenNoThresholds();

      // Act
      fit.whenTheLevelIsBuilt();

      // Assert
      fit.thenTheLevelIsRejectedFor(FitLevelProblem.incomplete);
    });
  });

  group('RNF-04', () {
    test('should_build_the_level_when_the_cells_have_two_types', () {
      // Arrange
      final fit = HexaFitTestApi.onTwoCellTypes().givenTheThresholds(
        moves: 1,
        time: const Duration(seconds: 20),
      );

      // Act
      fit.whenTheLevelIsBuilt();

      // Assert
      fit
        ..thenTheLevelHasAnEmptyFigureOf(2)
        ..thenThePieceHasTheCells('A', {
          const FakeCoord(0, 0),
          const FakeCoord(1, 0),
        });
    });
  });
}
