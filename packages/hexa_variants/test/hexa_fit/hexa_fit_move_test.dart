import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:hexa_variants_test_support/hexa_variants_test_support.dart';
import 'package:test/test.dart';

import '../support/hexa_fit_test_api.dart';

void main() {
  const a = FitStateMother.pieceA;
  const b = FitStateMother.pieceB;
  const turn = HexTopology.clockwise;

  // Three pieces of one cell on a row (0,0) (1,0) (2,0).
  const first = PieceId(0);
  const second = PieceId(1);
  HexaFitTestApi<HexCoord> singles() => HexaFitTestApi.onHexagons()
      .givenTheGame(FitStateMother.start(FitLevelMother.threeSingles()));

  group('RN-HF-33', () {
    test('should_cover_the_new_cell_and_free_the_old_one_when_it_is_moved', () {
      // Arrange
      final fit = singles().givenThePlayerPlaced(first, const HexCoord(0, 0));

      // Act
      fit.whenThePlayerMoves(first, const HexCoord(2, 0));

      // Assert
      fit
        ..thenThePieceCovers(first, {const HexCoord(2, 0)})
        ..thenTheCellsAreEmpty({const HexCoord(0, 0)})
        ..thenTheGameGoesOn();
    });

    test('should_keep_the_orientation_when_the_piece_is_moved', () {
      // Arrange: B turned one step covers (1,0) (1,1) (0,1).
      final fit = HexaFitTestApi.onHexagons()
          .givenTheGame(FitStateMother.start())
          .givenThePlayerRotated(b, turn)
          .givenThePlayerPlaced(b, const HexCoord(1, 0));

      // Act
      fit.whenThePlayerMoves(b, const HexCoord(2, -1));

      // Assert
      fit
        ..thenThePieceCovers(b, {
          const HexCoord(2, -1),
          const HexCoord(2, 0),
          const HexCoord(1, 0),
        })
        ..thenThePieceHasTheOrientation(b, {
          const HexCoord(0, 0),
          const HexCoord(0, 1),
          const HexCoord(-1, 1),
        });
    });

    test('should_reject_the_move_when_a_cell_is_covered_by_another_piece', () {
      // Arrange
      final fit = singles()
          .givenThePlayerPlaced(first, const HexCoord(0, 0))
          .givenThePlayerPlaced(second, const HexCoord(1, 0));

      // Act
      fit.whenThePlayerMoves(first, const HexCoord(1, 0));

      // Assert: the piece stays where it was.
      fit
        ..thenTheMoveIsRejected()
        ..thenThePieceIsOn(first, {const HexCoord(0, 0)})
        ..thenTheMovesAre(2);
    });

    test('should_report_where_the_piece_was_and_where_it_is_when_moved', () {
      // Arrange
      final fit = singles().givenThePlayerPlaced(first, const HexCoord(0, 0));

      // Act
      fit.whenThePlayerMoves(first, const HexCoord(2, 0));

      // Assert
      fit.thenTheTurnReports(
        FitPieceMoved(first, {const HexCoord(0, 0)}, {const HexCoord(2, 0)}),
      );
    });

    test(
      'should_be_equal_when_two_moves_take_the_same_piece_to_the_same_cell',
      () {
        // Arrange
        const move = MoveFitPiece(first, HexCoord(2, 0));

        // Assert
        expect(move, const MoveFitPiece(first, HexCoord(2, 0)));
        expect(
          move.hashCode,
          const MoveFitPiece(first, HexCoord(2, 0)).hashCode,
        );
        expect(move, isNot(const MoveFitPiece(second, HexCoord(2, 0))));
        expect(move, isNot(const MoveFitPiece(first, HexCoord(1, 0))));
        expect(move.toString(), contains('2'));
      },
    );

    test(
      'should_be_equal_when_two_events_move_a_piece_between_the_same_cells',
      () {
        // Arrange
        final event = FitPieceMoved(
          first,
          {const HexCoord(0, 0)},
          {const HexCoord(2, 0)},
        );

        // Assert
        expect(
          event,
          FitPieceMoved(first, {const HexCoord(0, 0)}, {const HexCoord(2, 0)}),
        );
        expect(
          event.hashCode,
          FitPieceMoved(
            first,
            {const HexCoord(0, 0)},
            {const HexCoord(2, 0)},
          ).hashCode,
        );
        expect(
          event,
          isNot(
            FitPieceMoved(
              first,
              {const HexCoord(1, 0)},
              {const HexCoord(2, 0)},
            ),
          ),
        );
        expect(
          event,
          isNot(
            FitPieceMoved(
              first,
              {const HexCoord(0, 0)},
              {const HexCoord(1, 0)},
            ),
          ),
        );
        expect(event.toString(), contains('0'));
      },
    );

    test('should_reject_the_move_when_a_cell_is_outside_the_figure', () {
      // Arrange
      final fit = singles().givenThePlayerPlaced(first, const HexCoord(0, 0));

      // Act
      fit.whenThePlayerMoves(first, const HexCoord(3, 0));

      // Assert
      fit.thenTheMoveIsRejected();
    });

    test('should_reject_the_move_when_the_piece_is_in_the_tray', () {
      // Arrange
      final fit = HexaFitTestApi.onHexagons().givenTheGame(
        FitStateMother.start(),
      );

      // Act
      fit.whenThePlayerMoves(a, const HexCoord(0, 0));

      // Assert
      fit.thenTheMoveIsRejected();
    });

    test(
      'should_reject_the_move_when_the_piece_is_taken_where_it_already_is',
      () {
        // Arrange
        final fit = singles().givenThePlayerPlaced(first, const HexCoord(0, 0));

        // Act
        fit.whenThePlayerMoves(first, const HexCoord(0, 0));

        // Assert
        fit.thenTheMoveIsRejected();
      },
    );
  });

  group('Casos borde de §12', () {
    test('should_move_when_the_new_position_overlaps_the_piece_itself', () {
      // Arrange: B covers (0,0) (1,0) (0,1).
      final fit = HexaFitTestApi.onHexagons()
          .givenTheGame(FitStateMother.start())
          .givenThePlayerPlaced(b, const HexCoord(0, 0));

      // Act: the new cells (1,0) (2,0) (1,1) share (1,0) with the old ones.
      fit.whenThePlayerMoves(b, const HexCoord(1, 0));

      // Assert
      fit
        ..thenThePieceCovers(b, {
          const HexCoord(1, 0),
          const HexCoord(2, 0),
          const HexCoord(1, 1),
        })
        ..thenTheCellsAreEmpty({const HexCoord(0, 0), const HexCoord(0, 1)});
    });

    test('should_reject_the_turn_when_the_piece_is_placed', () {
      // Arrange
      final fit = HexaFitTestApi.onHexagons().givenTheGame(
        FitStateMother.afterStep4(),
      );

      // Act
      fit.whenThePlayerRotates(a, turn);

      // Assert
      fit.thenTheMoveIsRejected();
    });
  });

  group('RN-HF-61', () {
    test('should_count_one_move_when_a_piece_is_moved', () {
      // Arrange
      final fit = singles().givenThePlayerPlaced(first, const HexCoord(0, 0));

      // Act
      fit.whenThePlayerMoves(first, const HexCoord(2, 0));

      // Assert
      fit.thenTheMovesAre(2);
    });
  });
}
