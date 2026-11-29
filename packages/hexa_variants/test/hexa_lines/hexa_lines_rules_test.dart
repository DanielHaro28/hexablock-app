import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:test/test.dart';

import '../support/hexa_lines_test_api.dart';
import '../support/lines_piece_mother.dart';
import '../support/lines_state_mother.dart';

void main() {
  final domino = LinesPieceMother.domino();
  final mono = LinesPieceMother.mono();
  final tray = [domino, mono, mono];

  /// A game on the empty board with the tray {domino, mono, mono}.
  HexaLinesTestApi<HexCoord> emptyBoard() => HexaLinesTestApi.onHexagons()
      .givenTheGame(LinesStateMother.state(tray: tray));

  /// The initial state of E-HL-1, used by E-HL-3.
  HexaLinesTestApi<HexCoord> example() => HexaLinesTestApi.onHexagons()
      .givenTheGame(LinesStateMother.exampleHl1(tray: tray));

  group('E-HL-3', () {
    test('should_reject_and_change_nothing_when_a_cell_is_occupied', () {
      // Arrange
      final game = example();

      // Act
      game.whenThePlayerPlaces(0, at: const HexCoord(2, -4));

      // Assert
      game
        ..thenTheMoveIsRejected()
        ..thenNothingChanged();
    });

    test('should_reject_and_change_nothing_when_a_cell_is_off_the_board', () {
      // Arrange
      final game = example();

      // Act
      game.whenThePlayerPlaces(0, at: const HexCoord(4, -4));

      // Assert
      game
        ..thenTheMoveIsRejected()
        ..thenNothingChanged();
    });
  });

  group('RN-HL-30', () {
    test('should_reject_when_the_anchor_is_off_the_board', () {
      // Arrange
      final game = emptyBoard();

      // Act
      game.whenThePlayerChecks(1, at: const HexCoord(5, 0));

      // Assert
      game.thenTheMoveDoesNotFit();
    });

    test('should_reject_when_the_tray_slot_is_empty', () {
      // Arrange
      final game = HexaLinesTestApi.onHexagons().givenTheGame(
        LinesStateMother.state(tray: [null, mono, mono]),
      );

      // Act
      game.whenThePlayerChecks(0, at: const HexCoord(0, 0));

      // Assert
      game.thenTheMoveDoesNotFit();
    });

    test('should_reject_when_the_tray_index_does_not_exist', () {
      // Arrange
      final game = emptyBoard();

      // Act
      game.whenThePlayerChecks(3, at: const HexCoord(0, 0));

      // Assert
      game.thenTheMoveDoesNotFit();
    });
  });

  group('RN-HL-31', () {
    test('should_accept_when_every_cell_is_on_the_board_and_empty', () {
      // Arrange
      final game = example();

      // Act
      game.whenThePlayerChecks(0, at: const HexCoord(3, -4));

      // Assert
      game.thenTheMoveFits();
    });
  });

  group('RN-HL-32', () {
    test('should_fill_the_cells_with_the_piece_color_when_placed', () {
      // Arrange
      final game = emptyBoard();

      // Act
      game.whenThePlayerPlaces(0, at: const HexCoord(-1, 2));

      // Assert
      game
        ..thenTheCellsHave(const [
          HexCoord(-1, 2),
          HexCoord(0, 2),
        ], domino.color)
        ..thenTheNumberOfEmptyCellsIs(LinesStateMother.boardCells - 2);
    });

    test('should_empty_only_its_tray_slot_when_placed', () {
      // Arrange
      final game = emptyBoard();

      // Act
      game.whenThePlayerPlaces(1, at: const HexCoord(0, 0));

      // Assert
      game.thenTheTrayIs([domino, null, mono]);
    });

    test('should_publish_the_placed_cells_when_placed', () {
      // Arrange
      final game = emptyBoard();

      // Act
      game.whenThePlayerPlaces(0, at: const HexCoord(-1, 2));

      // Assert
      game.thenTheEventsAre([
        PiecePlaced<HexCoord>(0, {const HexCoord(-1, 2), const HexCoord(0, 2)}),
      ]);
    });

    test('should_keep_the_generator_and_the_seed_when_placed', () {
      // Arrange
      final game = emptyBoard();

      // Act
      game.whenThePlayerPlaces(2, at: const HexCoord(0, 0));

      // Assert
      game.thenTheGeneratorAndTheSeedAreKept();
    });
  });

  group('RN-HL-30', () {
    test('should_list_slot_by_slot_and_anchors_in_reading_order_when_listing_'
        'moves', () {
      // Arrange: three empty cells; the domino fits only on (0, 0).
      final game = HexaLinesTestApi.onHexagons().givenTheGame(
        LinesStateMother.fullBut(
          {const HexCoord(0, 0), const HexCoord(1, 0), const HexCoord(-4, 4)},
          tray: [domino, mono, null],
        ),
      );

      // Act
      game.whenTheValidMovesAreListed();

      // Assert
      game.thenTheValidMovesAre(const [
        PlacePiece(0, HexCoord(0, 0)),
        PlacePiece(1, HexCoord(0, 0)),
        PlacePiece(1, HexCoord(1, 0)),
        PlacePiece(1, HexCoord(-4, 4)),
      ]);
    });

    test('should_offer_no_move_when_the_tray_is_empty', () {
      // Arrange
      final game = HexaLinesTestApi.onHexagons().givenTheGame(
        LinesStateMother.state(tray: [null, null, null]),
      );

      // Act
      game.whenTheValidMovesAreListed();

      // Assert
      game.thenThereIsNoValidMove();
    });
  });
}
