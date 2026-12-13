import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants_test_support/hexa_variants_test_support.dart';

import '../../../support/hexa_lines_screen_driver.dart';

/// Dragging a piece of the tray onto the board (HL-02): the preview while it
/// moves and the move when it is dropped.
void main() {
  final domino = LinesPieceMother.domino();
  final mono = LinesPieceMother.mono();

  /// The initial state of E-HL-1, used by E-HL-3, with a domino and two
  /// monos in the tray.
  HexaLinesScreenDriver example(WidgetTester tester) => HexaLinesScreenDriver(
    tester,
  ).givenTheGame(LinesStateMother.exampleHl1(tray: [domino, mono, mono]));

  group('HL-02', () {
    testWidgets('should_preview_the_cells_as_valid_when_they_are_free', (
      tester,
    ) async {
      // Arrange
      final screen = example(tester);

      // Act
      await screen.whenThePlayerDrags(0, over: const HexCoord(3, -4));

      // Assert
      screen.thenThePreviewFits({
        const HexCoord(3, -4),
        const HexCoord(4, -4),
      }, domino.color);
    });

    testWidgets('should_preview_the_cells_as_invalid_when_one_is_occupied', (
      tester,
    ) async {
      // Arrange
      final screen = example(tester);

      // Act
      await screen.whenThePlayerDrags(0, over: const HexCoord(2, -4));

      // Assert
      screen.thenThePreviewDoesNotFit({
        const HexCoord(2, -4),
        const HexCoord(3, -4),
      });
    });

    testWidgets('should_preview_only_the_cells_on_the_board_when_one_is_off', (
      tester,
    ) async {
      // Arrange
      final screen = example(tester);

      // Act
      await screen.whenThePlayerDrags(0, over: const HexCoord(4, -4));

      // Assert
      screen.thenThePreviewDoesNotFit({const HexCoord(4, -4)});
    });

    testWidgets('should_place_the_piece_on_the_last_row_of_the_board', (
      tester,
    ) async {
      // Arrange
      final screen = example(tester);

      // Act: the finger, below the piece, is under the board by then.
      await screen.whenThePlayerPlaces(0, at: const HexCoord(-2, 4));

      // Assert
      screen
        ..thenTheCellShows(const HexCoord(-2, 4), domino.color)
        ..thenTheCellShows(const HexCoord(-1, 4), domino.color)
        ..thenTheTrayHasPieces(2);
    });

    testWidgets('should_remove_the_preview_when_the_piece_leaves_the_board', (
      tester,
    ) async {
      // Arrange
      final screen = await example(tester)
          .givenThePlayerIsDragging(0, over: const HexCoord(0, 0));

      // Act
      await screen.whenThePieceLeavesTheBoard();

      // Assert
      screen.thenThereIsNoPreview();
    });

    testWidgets('should_place_the_piece_and_empty_its_slot_when_dropped', (
      tester,
    ) async {
      // Arrange
      final screen = example(tester);

      // Act
      await screen.whenThePlayerPlaces(0, at: const HexCoord(-1, 2));

      // Assert
      screen
        ..thenTheCellShows(const HexCoord(-1, 2), domino.color)
        ..thenTheCellShows(const HexCoord(0, 2), domino.color)
        ..thenThereIsNoPreview()
        ..thenTheTrayHasPieces(2);
    });
  });

  group('E-HL-3', () {
    testWidgets('should_keep_the_board_and_the_piece_when_a_cell_is_occupied', (
      tester,
    ) async {
      // Arrange
      final screen = example(tester);

      // Act
      await screen.whenThePlayerPlaces(0, at: const HexCoord(2, -4));

      // Assert
      screen
        ..thenTheBoardIsUnchanged()
        ..thenThereIsNoPreview()
        ..thenTheTrayHasPieces(3);
    });

    testWidgets('should_keep_the_board_and_the_piece_when_a_cell_is_off', (
      tester,
    ) async {
      // Arrange
      final screen = example(tester);

      // Act
      await screen.whenThePlayerPlaces(0, at: const HexCoord(4, -4));

      // Assert
      screen
        ..thenTheBoardIsUnchanged()
        ..thenTheTrayHasPieces(3);
    });
  });
}
