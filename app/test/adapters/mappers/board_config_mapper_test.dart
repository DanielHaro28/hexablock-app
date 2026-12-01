import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexablock_app/adapters/mappers/board_config_mapper.dart';

/// `BoardConfigMapper.boardOf` reads the default board of a variant per
/// cell shape: a pure function, so it is called directly (D-176).
void main() {
  const mapper = BoardConfigMapper();

  Map<String, Object?> configWith(Object? board) => {
    'gameId': 'hexa-sort',
    'topologies': {
      'hex': {'board': board},
    },
  };

  group('RN-TOP-11', () {
    test('should_read_the_board_of_the_topology_when_it_is_configured', () {
      // Arrange
      final json = configWith({
        'kind': 'hexagon',
        'size': [2],
      });

      // Act
      final board = mapper.boardOf(json, 'hex');

      // Assert
      expect(board, ShapeSpec('hexagon', [2]));
    });

    test('should_fail_when_the_topology_has_no_entry', () {
      // Arrange
      final json = configWith({
        'kind': 'hexagon',
        'size': [2],
      });

      // Act
      void read() => mapper.boardOf(json, 'square');

      // Assert
      expect(read, throwsFormatException);
    });

    test('should_fail_when_the_size_is_not_a_list_of_integers', () {
      // Arrange
      final json = configWith({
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
      const json = <String, Object?>{'gameId': 'hexa-sort'};

      // Act
      void read() => mapper.boardOf(json, 'hex');

      // Assert
      expect(read, throwsFormatException);
    });
  });
}
