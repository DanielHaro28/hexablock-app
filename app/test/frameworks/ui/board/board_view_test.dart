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
}
