import 'package:flutter_test/flutter_test.dart';

import '../../../support/decoupled_board_driver.dart';

void main() {
  group('T-34 · Decoupled common BoardView', () {
    testWidgets(
      'should_report_tapped_cell_key_when_tapped_near_cell_edge',
      (tester) async {
        // Arrange
        final driver = DecoupledBoardDriver(tester);

        // Act
        await driver.whenThePlayerTapsNearEdgeOf('1,1');

        // Assert
        driver.thenTappedCellsAre(['1,1']);
      },
    );

    testWidgets(
      'should_ignore_tap_when_outside_all_cells',
      (tester) async {
        // Arrange
        final driver = DecoupledBoardDriver(tester);

        // Act
        await driver.whenThePlayerTapsOutsideAllCells();

        // Assert
        driver.thenTappedCellsAre(const []);
      },
    );

    testWidgets(
      'should_compute_anchor_center_and_grip_when_dragging_cells',
      (tester) async {
        // Arrange
        final driver = DecoupledBoardDriver(tester);
        const pieceCells = ['0,0', '1,0'];

        // Act
        driver.whenDraggingPiece(pieceCells);

        // Assert
        driver.thenDragAnchorIsCenteredOnFirstCell(pieceCells);
      },
    );
  });
}
