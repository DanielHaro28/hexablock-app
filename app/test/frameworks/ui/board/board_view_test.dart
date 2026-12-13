import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_topologies/hexa_topologies.dart';

import '../../../support/board_view_driver.dart';

void main() {
  group('ARQ-02 §3.2', () {
    testWidgets('should_report_the_cell_when_the_player_taps_it', (
      tester,
    ) async {
      // Arrange
      final board = BoardViewDriver(tester);

      // Act
      await board.whenThePlayerTaps(const HexCoord(-2, 3));

      // Assert
      board.thenTheReportedCellsAre(const [HexCoord(-2, 3)]);
    });

    testWidgets('should_report_nothing_when_the_tap_is_off_the_board', (
      tester,
    ) async {
      // Arrange
      final board = BoardViewDriver(tester);

      // Act
      await board.whenThePlayerTapsOffTheBoard();

      // Assert
      board.thenNoCellIsReported();
    });
  });

  group('T-26 · BoardView overlay, hidden cells and Z-order', () {
    testWidgets('should_hide_moving_cells_when_hiddenCells_is_provided', (
      tester,
    ) async {
      // Arrange
      const hidden = HexCoord(0, 0);
      const visible = HexCoord(1, 0);
      final board = BoardViewDriver(tester).givenHiddenCells({hidden});

      // Act
      await board.whenTheBoardIsShown(cells: {hidden: 'A', visible: 'B'});

      // Assert
      board
        ..thenTheCellWasPaintedWith(hidden, null)
        ..thenTheCellWasPaintedWith(visible, 'B');
    });

    testWidgets('should_paint_cells_in_ascending_dy_order', (tester) async {
      // Arrange
      final board = BoardViewDriver(tester);

      // Act
      await board.whenTheBoardIsShown();

      // Assert
      board.thenCellsWerePaintedInZOrder();
    });

    testWidgets('should_paint_overlay_when_overlayPainter_is_provided', (
      tester,
    ) async {
      // Arrange
      final board = BoardViewDriver(tester).givenAnOverlayPainter();

      // Act
      await board.whenTheBoardIsShown();

      // Assert
      board.thenTheOverlayWasPainted();
    });

    testWidgets('should_report_tapped_cell_when_verticalScale_is_set', (
      tester,
    ) async {
      // Arrange
      final board = BoardViewDriver(tester).givenVerticalScale(0.75);

      // Act
      await board.whenThePlayerTaps(const HexCoord(-1, 2));

      // Assert
      board.thenTheReportedCellsAre(const [HexCoord(-1, 2)]);
    });
  });

  group('WEB-01 · pointer-to-cell mapping on resize and mouse', () {
    testWidgets(
      'should_report_clicked_cell_when_board_is_resized_and_clicked_with_mouse',
      (tester) async {
        // Arrange
        final board = await BoardViewDriver(tester).givenTheBoardIsShown();

        // Act
        await board.whenResizedAndClickedWithMouse(
          const Size(520, 560),
          const HexCoord(2, -1),
        );

        // Assert
        board.thenTheReportedCellsAre(const [HexCoord(2, -1)]);
      },
    );
  });
}
