import 'package:flutter_test/flutter_test.dart';

import '../../support/level_json_mother.dart';
import '../../support/level_mapper_mother.dart';

/// `LevelMapper.fromJson` reads the common part of a level of the contract:
/// a pure function, so it is called directly with the examples of its
/// Mother (D-176, D-23).
void main() {
  final mapper = LevelMapperMother.ofTheApp();

  group('RN-COM-70', () {
    test('should_read_the_common_part_when_the_level_is_the_example', () {
      // Arrange
      final json = LevelJsonMother.sortAny001();

      // Act
      final level = mapper.fromJson(json);

      // Assert
      expect(level.id, 'sort-any-001');
      expect(level.gameId, 'hexa-sort');
      expect(level.topology, 'any');
      expect(level.order, 1);
      expect(level.version, 1);
      expect(level.name, {'es': 'Primer orden', 'en': 'First sort'});
    });

    test('should_keep_the_variant_section_as_data_when_reading', () {
      // Arrange
      final json = LevelJsonMother.sortHex007();

      // Act
      final level = mapper.fromJson(json);

      // Assert
      expect(level.variant['goals'], 8);
      expect(level.variant['initialStacks'], isA<List<Object?>>());
    });

    test('should_write_the_json_it_read_when_writing_a_level', () {
      // Arrange: what a downloaded level keeps on the device (D-202).
      final json = LevelJsonMother.sortHex007();
      final level = mapper.fromJson(json);

      // Act
      final written = mapper.toJson(level);

      // Assert
      expect(written, json);
    });
  });

  group('SEC-MOB-06', () {
    final broken = <String, Map<String, Object?> Function()>{
      'the id breaks the pattern of the contract': () =>
          LevelJsonMother.sortAny001With('id', 'sort-any-1'),
      'the id is not of its game': () =>
          LevelJsonMother.sortAny001With('id', 'fit-any-001'),
      'the id only starts like its game': () =>
          LevelJsonMother.sortAny001With('id', 'sorts-any-001'),
      'the game is not played by levels': () =>
          LevelJsonMother.sortAny001With('gameId', 'hexa-lines'),
      'the game is missing': () =>
          LevelJsonMother.sortAny001With('gameId', null),
      'the game did not register its levels': LevelJsonMother.fillAny001,
      'a fit level is for any shape': LevelJsonMother.fitAny,
      'the topology is unknown': () =>
          LevelJsonMother.sortAny001With('topology', 'circle'),
      'the order is 0': () => LevelJsonMother.sortAny001With('order', 0),
      'the order is not a number': () =>
          LevelJsonMother.sortAny001With('order', '1'),
      'the version is 0': () => LevelJsonMother.sortAny001With('version', 0),
      'the name has no English': () =>
          LevelJsonMother.sortAny001With('name', {'es': 'Primer orden'}),
      'a name is longer than 40 characters': () =>
          LevelJsonMother.sortAny001With('name', {
            'es': 'Primer orden',
            'en': 'x' * 41,
          }),
      'the variant section is missing': () =>
          LevelJsonMother.sortAny001With('variant', null),
      'it has a field the contract does not know': () =>
          LevelJsonMother.sortAny001With('author', 'someone'),
    };
    for (final MapEntry(key: condition, value: json) in broken.entries) {
      test(
        'should_refuse_the_level_when_${condition.replaceAll(' ', '_')}',
        () {
          // Arrange
          final level = json();

          // Act
          void read() => mapper.fromJson(level);

          // Assert
          expect(read, throwsFormatException);
        },
      );
    }
  });

  group('D-232', () {
    test('should_read_the_level_when_a_fifth_game_registered_its_family', () {
      // Arrange: no game list of the mapper changes (#372)
      final fifth = LevelMapperMother.withAFifthGame();
      final json = LevelJsonMother.fillAny001();

      // Act
      final level = fifth.fromJson(json);

      // Assert
      expect(level.id, 'fill-any-001');
      expect(level.gameId, LevelMapperMother.fillGameId);
      expect(level.topology, 'any');
    });
  });
}
