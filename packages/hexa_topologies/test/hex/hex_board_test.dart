import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:test/test.dart';

import '../support/hex_mother.dart';

void main() {
  group('D-07', () {
    test('should_be_a_board_of_hex_coordinates_when_using_the_alias', () {
      // Arrange
      final spec = HexMother.spec(radius: 4);

      // Act
      final board = HexBoard<FakeCell>.of(HexMother.topology, spec);

      // Assert
      expect(board, isA<Board<HexCoord, FakeCell>>());
      expect(board.cells, hasLength(61));
    });

    test('should_hold_contents_in_a_new_board_when_filling_a_hex_board', () {
      // Arrange
      final board = HexMother.board(radius: 2);
      const cell = HexCoord(1, -1);

      // Act
      final filled = board.withCells({cell: const FakeCell('red')});

      // Assert
      expect(filled.cell(cell), const FakeCell('red'));
      expect(board.cell(cell), isNull);
    });
  });
}
