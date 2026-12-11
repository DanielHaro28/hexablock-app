import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:hexablock_app/adapters/mappers/merge_config_mapper.dart';

import '../../support/merge_config_json_mother.dart';

/// `MergeConfigMapper.fromJson` reads the configuration of Hexa Merge: a
/// pure function, so it is called directly with the configurations of its
/// Mother (D-176).
void main() {
  const mapper = MergeConfigMapper();

  group('RN-HM-10', () {
    test('should_read_a_board_of_radius_2_when_the_topology_is_hex', () {
      // Arrange
      final json = MergeConfigJsonMother.shipped();

      // Act
      final config = mapper.fromJson(json, 'hex');

      // Assert
      expect(config.board, ShapeSpec(HexTopology.hexagon, const [2]));
    });
  });

  group('RN-HM-21', () {
    test(
      'should_read_a_chance_of_10_percent_when_reading_the_shipped_file',
      () {
        // Arrange
        final json = MergeConfigJsonMother.shipped();

        // Act
        final config = mapper.fromJson(json, 'hex');

        // Assert (D-13)
        expect(config.percentOfFours, 10);
      },
    );

    test('should_refuse_the_file_when_the_chance_is_not_a_number', () {
      // Arrange
      final json = MergeConfigJsonMother.withPercentOfFours('ten');

      // Act
      MergeConfig read() => mapper.fromJson(json, 'hex');

      // Assert
      expect(read, throwsFormatException);
    });

    test(
      'should_refuse_the_game_when_the_chance_is_out_of_range_in_the_file',
      () {
        // Arrange: a number, so the file has the shape; 150 % is no chance
        final config = mapper.fromJson(
          MergeConfigJsonMother.withPercentOfFours(150),
          'hex',
        );

        // Act: the factory is built when the game opens
        HexaMergeFactory<HexCoord> open() =>
            HexaMergeFactory(const HexTopology(), config);

        // Assert
        expect(open, throwsArgumentError);
      },
    );
  });

  group('RN-HM-50', () {
    test('should_read_the_2048_target_when_reading_the_shipped_file', () {
      // Arrange
      final json = MergeConfigJsonMother.shipped();

      // Act
      final config = mapper.fromJson(json, 'hex');

      // Assert
      expect(config.target, 2048);
    });

    test('should_read_another_target_when_the_file_changes_it', () {
      // Arrange (RNF-11)
      final json = MergeConfigJsonMother.withTarget(1024);

      // Act
      final config = mapper.fromJson(json, 'hex');

      // Assert
      expect(config.target, 1024);
    });

    test('should_refuse_the_file_when_there_is_no_target', () {
      // Arrange
      final json = MergeConfigJsonMother.withTarget(null);

      // Act
      MergeConfig read() => mapper.fromJson(json, 'hex');

      // Assert
      expect(read, throwsFormatException);
    });
  });

  group('RNF-11', () {
    test('should_refuse_the_file_when_the_topology_has_no_entry', () {
      // Arrange
      final json = MergeConfigJsonMother.shipped();

      // Act
      MergeConfig read() => mapper.fromJson(json, 'square');

      // Assert
      expect(read, throwsFormatException);
    });

    test('should_refuse_the_file_when_it_has_no_topologies', () {
      // Arrange
      final json = MergeConfigJsonMother.withoutTopologies();

      // Act
      MergeConfig read() => mapper.fromJson(json, 'hex');

      // Assert
      expect(read, throwsFormatException);
    });

    test('should_refuse_the_file_when_the_entry_has_no_board', () {
      // Arrange
      final json = MergeConfigJsonMother.withoutABoard();

      // Act
      MergeConfig read() => mapper.fromJson(json, 'hex');

      // Assert
      expect(read, throwsFormatException);
    });

    test('should_refuse_the_file_when_the_board_size_is_not_a_number', () {
      // Arrange
      final json = MergeConfigJsonMother.withABoardSizeThatIsNotANumber();

      // Act
      MergeConfig read() => mapper.fromJson(json, 'hex');

      // Assert
      expect(read, throwsFormatException);
    });
  });

  group('RN-HM-100', () {
    test('should_read_the_thresholds_when_the_file_has_modifiers', () {
      // Arrange
      final json = MergeConfigJsonMother.withModifiers();

      // Act
      final modifiers = mapper.fromJson(json, 'hex').modifiers;

      // Assert
      expect(
        (
          modifiers?.stoneFromTile,
          modifiers?.maxStones,
          modifiers?.stoneChance,
          modifiers?.sleepFromTile,
          modifiers?.sleepChance,
          modifiers?.sleepSlides,
          modifiers?.flowerFromScore,
          modifiers?.flowerMultiplier,
        ),
        (256, 2, 10, 128, 10, 3, 2000, 2),
      );
    });

    test('should_read_no_modifiers_when_the_file_has_none', () {
      // Arrange
      final json = MergeConfigJsonMother.shipped()..remove('modifiers');

      // Act
      final config = mapper.fromJson(json, 'hex');

      // Assert (RN-MOD-03)
      expect(config.modifiers, isNull);
    });

    test('should_fail_when_a_chance_is_not_a_number', () {
      // Arrange
      final json = MergeConfigJsonMother.withTheModifiers(
        MergeConfigJsonMother.modifiers(stoneChance: 'ten'),
      );

      // Act
      MergeConfig read() => mapper.fromJson(json, 'hex');

      // Assert
      expect(read, throwsFormatException);
    });

    test('should_fail_when_a_chance_is_not_a_percentage', () {
      // Arrange
      final json = MergeConfigJsonMother.withTheModifiers(
        MergeConfigJsonMother.modifiers(stoneChance: 120),
      );

      // Act
      MergeConfig read() => mapper.fromJson(json, 'hex');

      // Assert
      expect(read, throwsFormatException);
    });
  });
}
