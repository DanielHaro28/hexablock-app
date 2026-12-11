import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:hexa_variants_test_support/hexa_variants_test_support.dart';
import 'package:test/test.dart';

import '../support/hexa_fit_test_api.dart';

void main() {
  const a = FitStateMother.pieceA;
  const b = FitStateMother.pieceB;
  const c = PieceId(2);
  const turn = HexTopology.clockwise;
  const domino = [HexCoord(0, 0), HexCoord(1, 0)];

  group('E-HF-7', () {
    test('should_reject_the_turn_when_the_piece_does_not_rotate', () {
      // Arrange
      final fit = HexaFitTestApi.onHexagons().givenTheLevelIsOpen(
        FitLevelMother.withNoRotateB(),
      );

      // Act
      fit.whenThePlayerRotates(b, turn);

      // Assert
      fit
        ..thenTheMoveIsRejected()
        ..thenNothingCanBeUndone();
    });

    test('should_reject_the_level_when_a_does_not_rotate', () {
      // Arrange
      final fit = HexaFitTestApi.onHexagons().givenTheModifiersOf('A', {
        FitModifier.noRotate,
      });

      // Act
      fit.whenTheLevelIsBuilt();

      // Assert
      fit.thenTheLevelIsRejectedFor(FitLevelProblem.solutionRotated);
    });

    test('should_accept_the_level_when_b_does_not_rotate', () {
      // Arrange
      final fit = HexaFitTestApi.onHexagons().givenTheModifiersOf('B', {
        FitModifier.noRotate,
      });

      // Act
      fit.whenTheLevelIsBuilt();

      // Assert
      fit.thenTheLevelHasAnEmptyFigureOf(6);
    });
  });

  group('RN-HF-100', () {
    test('should_start_with_the_piece_on_its_solution_when_it_is_anchored', () {
      // Arrange
      final fit = HexaFitTestApi.onHexagons();

      // Act
      fit.givenTheLevelIsOpen(FitLevelMother.withAnchoredA());

      // Assert
      fit
        ..thenThePieceIsOn(a, FitLevelMother.solutionOfA.toSet())
        ..thenTheTrayHas(const [b])
        ..thenTheMovesAre(0)
        ..thenNothingCanBeUndone();
    });

    test('should_reject_taking_the_piece_back_when_it_is_anchored', () {
      // Arrange
      final fit = HexaFitTestApi.onHexagons().givenTheLevelIsOpen(
        FitLevelMother.withAnchoredA(),
      );

      // Act
      fit.whenThePlayerRemoves(a);

      // Assert
      fit.thenTheMoveIsRejected();
    });

    test('should_reject_moving_the_piece_when_it_is_anchored', () {
      // Arrange
      final fit = HexaFitTestApi.onHexagons().givenTheLevelIsOpen(
        FitLevelMother.withAnchoredSingle(),
      );

      // Act
      fit.whenThePlayerMoves(a, const HexCoord(1, 0));

      // Assert
      fit.thenTheMoveIsRejected();
    });

    test('should_reject_turning_the_piece_when_it_is_anchored', () {
      // Arrange
      final fit = HexaFitTestApi.onHexagons().givenTheLevelIsOpen(
        FitLevelMother.withAnchoredA(),
      );

      // Act
      fit.whenThePlayerRotates(a, turn);

      // Assert
      fit.thenTheMoveIsRejected();
    });

    test('should_win_when_the_rest_of_the_figure_is_covered', () {
      // Arrange
      final fit = HexaFitTestApi.onHexagons().givenTheLevelIsOpen(
        FitLevelMother.withAnchoredA(),
      );

      // Act
      fit.whenThePlayerPlaces(b, const HexCoord(0, 0));

      // Assert
      fit
        ..thenTheGameIsWon()
        ..thenTheMovesAre(1);
    });
  });

  group('RN-HF-101', () {
    test('should_win_when_the_figure_is_covered_with_a_piece_left_over', () {
      // Arrange
      final fit = HexaFitTestApi.onHexagons()
          .givenTheLevelIsOpen(FitLevelMother.withASparePiece())
          .givenThePlayerRotated(a, turn)
          .givenThePlayerPlaced(a, const HexCoord(2, -1));

      // Act
      fit.whenThePlayerPlaces(b, const HexCoord(0, 0));

      // Assert
      fit
        ..thenTheGameIsWon()
        ..thenTheTrayHas(const [c]);
    });
  });

  group('RN-HF-14', () {
    test('should_accept_the_level_when_a_spare_piece_has_no_solution', () {
      // Arrange
      final fit = HexaFitTestApi.onHexagons()
          .givenAnotherPiece('C', domino)
          .givenTheModifiersOf('C', {FitModifier.spare});

      // Act
      fit.whenTheLevelIsBuilt();

      // Assert
      fit.thenThePiecesAre(const ['A', 'B', 'C']);
    });

    test('should_reject_the_level_when_a_spare_piece_has_a_solution', () {
      // Arrange
      final fit = HexaFitTestApi.onHexagons()
          .givenAnotherPiece('C', domino)
          .givenTheModifiersOf('C', {FitModifier.spare})
          .givenTheSolutionOf('C', domino);

      // Act
      fit.whenTheLevelIsBuilt();

      // Assert
      fit.thenTheLevelIsRejectedFor(FitLevelProblem.solutionPieces);
    });

    test('should_reject_the_level_when_a_piece_is_anchored_and_spare', () {
      // Arrange
      final fit = HexaFitTestApi.onHexagons().givenTheModifiersOf('A', {
        FitModifier.anchored,
        FitModifier.spare,
      });

      // Act
      fit.whenTheLevelIsBuilt();

      // Assert
      fit.thenTheLevelIsRejectedFor(FitLevelProblem.anchoredSpare);
    });

    test('should_reject_the_level_when_there_is_nothing_left_to_place', () {
      // Arrange
      final fit = HexaFitTestApi.onHexagons()
          .givenTheModifiersOf('A', {FitModifier.anchored})
          .givenTheModifiersOf('B', {FitModifier.anchored});

      // Act
      fit.whenTheLevelIsBuilt();

      // Assert
      fit.thenTheLevelIsRejectedFor(FitLevelProblem.nothingToPlace);
    });
  });
}
