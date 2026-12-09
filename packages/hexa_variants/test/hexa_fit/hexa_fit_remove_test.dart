import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:hexa_variants_test_support/hexa_variants_test_support.dart';
import 'package:test/test.dart';

import '../support/hexa_fit_test_api.dart';

void main() {
  const a = FitStateMother.pieceA;
  const b = FitStateMother.pieceB;

  group('RN-HF-32', () {
    test('should_return_the_piece_to_the_tray_when_it_is_removed', () {
      // Arrange
      final fit = HexaFitTestApi.onHexagons().givenTheGame(
        FitStateMother.afterStep4(),
      );

      // Act
      fit.whenThePlayerRemoves(a);

      // Assert
      fit
        ..thenTheTrayHas([a, b])
        ..thenTheGameGoesOn();
    });

    test('should_leave_its_cells_empty_when_the_piece_is_removed', () {
      // Arrange
      final fit = HexaFitTestApi.onHexagons().givenTheGame(
        FitStateMother.afterStep4(),
      );

      // Act
      fit.whenThePlayerRemoves(a);

      // Assert
      fit.thenTheCellsAreEmpty(FitLevelMother.solutionOfA.toSet());
    });

    test('should_keep_the_orientation_when_the_piece_is_removed', () {
      // Arrange
      final fit = HexaFitTestApi.onHexagons().givenTheGame(
        FitStateMother.afterStep4(),
      );

      // Act
      fit.whenThePlayerRemoves(a);

      // Assert
      fit.thenThePieceHasTheOrientation(a, {
        const HexCoord(0, 0),
        const HexCoord(0, 1),
        const HexCoord(-1, 2),
      });
    });

    test(
      'should_place_it_on_the_same_cells_when_it_was_removed_and_placed',
      () {
        // Arrange
        final fit = HexaFitTestApi.onHexagons().givenTheGame(
          FitStateMother.afterStep4(),
        )..whenThePlayerRemoves(a);

        // Act
        fit.whenThePlayerPlaces(a, const HexCoord(2, -1));

        // Assert
        fit.thenThePieceCovers(a, FitLevelMother.solutionOfA.toSet());
      },
    );

    test('should_report_the_piece_and_its_cells_when_it_is_removed', () {
      // Arrange
      final fit = HexaFitTestApi.onHexagons().givenTheGame(
        FitStateMother.afterStep4(),
      );

      // Act
      fit.whenThePlayerRemoves(a);

      // Assert
      fit.thenTheTurnReports(
        FitPieceRemoved(a, FitLevelMother.solutionOfA.toSet()),
      );
    });

    test('should_be_equal_when_two_removals_are_of_the_same_piece', () {
      // Arrange
      const first = RemoveFitPiece<HexCoord>(a);
      const same = RemoveFitPiece<HexCoord>(a);
      const other = RemoveFitPiece<HexCoord>(b);

      // Assert
      expect(first, same);
      expect(first.hashCode, same.hashCode);
      expect(first, isNot(other));
      expect(first.toString(), contains('0'));
    });

    test('should_be_equal_when_two_events_remove_the_same_cells', () {
      // Arrange
      final first = FitPieceRemoved(a, {const HexCoord(0, 0)});
      final same = FitPieceRemoved(a, {const HexCoord(0, 0)});

      // Assert
      expect(first, same);
      expect(first.hashCode, same.hashCode);
      expect(first, isNot(FitPieceRemoved(b, {const HexCoord(0, 0)})));
      expect(first, isNot(FitPieceRemoved(a, {const HexCoord(1, 0)})));
      expect(first.toString(), contains('0'));
    });

    test('should_reject_the_move_when_the_piece_is_in_the_tray', () {
      // Arrange
      final fit = HexaFitTestApi.onHexagons().givenTheGame(
        FitStateMother.start(),
      );

      // Act
      fit.whenThePlayerRemoves(a);

      // Assert
      fit.thenTheMoveIsRejected();
    });

    test('should_reject_the_move_when_the_level_has_no_such_piece', () {
      // Arrange
      final fit = HexaFitTestApi.onHexagons().givenTheGame(
        FitStateMother.afterStep4(),
      );

      // Act
      fit.whenThePlayerRemoves(const PieceId(7));

      // Assert
      fit.thenTheMoveIsRejected();
    });
  });

  group('RN-HF-61', () {
    test('should_count_one_move_when_a_piece_is_removed', () {
      // Arrange
      final fit = HexaFitTestApi.onHexagons().givenTheGame(
        FitStateMother.afterStep4(),
      );

      // Act
      fit.whenThePlayerRemoves(a);

      // Assert
      fit.thenTheMovesAre(3);
    });
  });
}
