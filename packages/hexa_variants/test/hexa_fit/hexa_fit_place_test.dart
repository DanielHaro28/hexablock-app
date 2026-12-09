import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:hexa_variants_test_support/hexa_variants_test_support.dart';
import 'package:test/test.dart';

import '../support/hexa_fit_test_api.dart';

void main() {
  const a = FitStateMother.pieceA;
  const b = FitStateMother.pieceB;

  group('E-HF-2', () {
    test('should_reject_b_when_it_needs_a_cell_that_a_covers', () {
      // Arrange
      final fit = HexaFitTestApi.onHexagons().givenTheGame(
        FitStateMother.afterStep4(),
      );

      // Act
      fit.whenThePlayerPlaces(b, const HexCoord(1, 0));

      // Assert
      fit.thenTheMoveIsRejected();
    });

    test('should_reject_b_when_a_cell_is_outside_the_figure', () {
      // Arrange
      final fit = HexaFitTestApi.onHexagons().givenTheGame(
        FitStateMother.afterStep4(),
      );

      // Act
      fit.whenThePlayerPlaces(b, const HexCoord(-1, 0));

      // Assert
      fit.thenTheMoveIsRejected();
    });
  });

  group('RN-HF-30', () {
    test('should_cover_the_cells_when_the_piece_fits', () {
      // Arrange
      final fit = HexaFitTestApi.onHexagons().givenTheGame(
        FitStateMother.start(),
      );

      // Act
      fit.whenThePlayerPlaces(a, const HexCoord(0, 0));

      // Assert
      fit
        ..thenThePieceCovers(a, {
          const HexCoord(0, 0),
          const HexCoord(1, 0),
          const HexCoord(1, 1),
        })
        ..thenTheTrayHas([b])
        ..thenTheMovesAre(1)
        ..thenTheGameGoesOn();
    });

    test('should_reject_the_move_when_the_piece_is_already_placed', () {
      // Arrange
      final fit = HexaFitTestApi.onHexagons().givenTheGame(
        FitStateMother.afterStep4(),
      );

      // Act
      fit.whenThePlayerPlaces(a, const HexCoord(0, 0));

      // Assert
      fit.thenTheMoveIsRejected();
    });

    test('should_reject_the_move_when_the_level_has_no_such_piece', () {
      // Arrange
      final fit = HexaFitTestApi.onHexagons().givenTheGame(
        FitStateMother.start(),
      );

      // Act
      fit.whenThePlayerPlaces(const PieceId(7), const HexCoord(0, 0));

      // Assert
      fit.thenTheMoveIsRejected();
    });
  });

  group('RN-HF-50', () {
    test('should_win_when_the_last_piece_covers_the_figure', () {
      // Arrange
      final fit = HexaFitTestApi.onHexagons().givenTheGame(
        FitStateMother.afterStep4(),
      );

      // Act
      fit.whenThePlayerPlaces(b, const HexCoord(0, 0));

      // Assert
      fit
        ..thenTheGameIsWon()
        ..thenTheMovesAre(3);
    });
  });

  group('RN-HF-51', () {
    test('should_go_on_when_no_piece_of_the_tray_fits', () {
      // Arrange: step 1 of E-HF-1, where B then fits nowhere.
      final fit = HexaFitTestApi.onHexagons().givenTheGame(
        FitStateMother.start(),
      );

      // Act
      fit.whenThePlayerPlaces(a, const HexCoord(0, 0));

      // Assert
      fit
        ..thenThereIsNoValidMove()
        ..thenTheGameGoesOn();
    });
  });
}
