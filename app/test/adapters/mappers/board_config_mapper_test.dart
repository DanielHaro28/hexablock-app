import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexablock_app/adapters/mappers/board_config_mapper.dart';

import '../../support/board_config_json_mother.dart';

/// `BoardConfigMapper.boardOf` reads the default board of a variant per
/// cell shape: a pure function, so it is called directly (D-176).
void main() {
  const mapper = BoardConfigMapper();

  group('RN-TOP-11', () {
    test('should_read_the_board_of_the_topology_when_it_is_configured', () {
      // Arrange
      final json = BoardConfigJsonMother.hexagonOfRadius2();

      // Act
      final board = mapper.boardOf(json, 'hex');

      // Assert
      expect(board, ShapeSpec('hexagon', [2]));
    });

    test('should_fail_when_the_topology_has_no_entry', () {
      // Arrange
      final json = BoardConfigJsonMother.hexagonOfRadius2();

      // Act
      void read() => mapper.boardOf(json, 'square');

      // Assert
      expect(read, throwsFormatException);
    });

    test('should_fail_when_the_size_is_not_a_list_of_integers', () {
      // Arrange
      final json = BoardConfigJsonMother.withHexBoard({
        'kind': 'hexagon',
        'size': ['2'],
      });

      // Act
      void read() => mapper.boardOf(json, 'hex');

      // Assert
      expect(read, throwsFormatException);
    });

    test('should_fail_when_there_are_no_topologies', () {
      // Arrange
      final json = BoardConfigJsonMother.withoutTopologies();

      // Act
      void read() => mapper.boardOf(json, 'hex');

      // Assert
      expect(read, throwsFormatException);
    });
  });
}
