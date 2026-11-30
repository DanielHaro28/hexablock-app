import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:hexablock_app/adapters/mappers/lines_config_mapper.dart';

import '../../support/lines_config_json_mother.dart';

/// `LinesConfigMapper.fromJson` reads the configuration of Hexa Lines: a
/// pure function, so it is called directly with the configurations of its
/// Mother (D-176).
void main() {
  const mapper = LinesConfigMapper();
  const hexCell = LinesConfigJsonMother.hexCell;

  /// The 8 families of RN-HL-23, in the order of the table: base shape,
  /// weight and color.
  const families = [
    ([(0, 0)], 5, 'red'),
    ([(0, 0), (1, 0)], 10, 'orange'),
    ([(0, 0), (1, 0), (2, 0)], 15, 'yellow'),
    ([(0, 0), (1, 0), (1, 1)], 15, 'green'),
    ([(0, 0), (1, 0), (0, 1)], 15, 'teal'),
    ([(0, 0), (1, 0), (2, 0), (3, 0)], 15, 'blue'),
    ([(0, 0), (1, 0), (0, 1), (1, 1)], 15, 'purple'),
    ([(0, 0), (1, 0), (2, 0), (3, 0), (4, 0)], 10, 'pink'),
  ];

  group('RN-HL-10', () {
    test('should_read_a_board_of_radius_4_when_the_topology_is_hex', () {
      // Arrange
      final json = LinesConfigJsonMother.shipped();

      // Act
      final config = mapper.fromJson(json, 'hex', hexCell);

      // Assert
      expect(config.board, ShapeSpec(HexTopology.hexagon, const [4]));
      expect(const HexTopology().cellsOf(config.board), hasLength(61));
    });
  });

  group('RN-HL-23', () {
    test('should_read_the_8_families_when_the_topology_is_hex', () {
      // Arrange
      final json = LinesConfigJsonMother.shipped();

      // Act
      final catalog = mapper.fromJson(json, 'hex', hexCell).catalog;

      // Assert
      expect(catalog, hasLength(families.length));
    });

    for (final (index, (cells, weight, color)) in families.indexed) {
      test(
        'should_read_family_${index + 1}_${color}_in_the_order_of_the_table',
        () {
          // Arrange
          final json = LinesConfigJsonMother.shipped();

          // Act
          final family = mapper.fromJson(json, 'hex', hexCell).catalog[index];

          // Assert
          expect(
            (family.shape, family.weight, family.color),
            (
              Shape.fromCells([for (final (q, r) in cells) HexCoord(q, r)]),
              weight,
              PieceColor(color),
            ),
          );
        },
      );
    }

    test('should_build_a_working_factory_when_given_the_configuration', () {
      // Arrange
      final config = mapper.fromJson(
        LinesConfigJsonMother.shipped(),
        'hex',
        hexCell,
      );
      final factory = HexaLinesFactory(const HexTopology(), config);

      // Act
      final session = factory.createSession(NewGameOptions(seed: 1));
      addTearDown(session.engine.close);

      // Assert
      expect(session.engine.state.tray.nonNulls, hasLength(3));
    });
  });

  group('RNF-11', () {
    test('should_read_the_scoring_values_of_rn_hl_61_and_63', () {
      // Arrange
      final json = LinesConfigJsonMother.shipped();

      // Act
      final scoring = mapper.fromJson(json, 'hex', hexCell).scoring;

      // Assert
      expect(scoring.pointsPerLineCell, 5);
      expect(scoring.maxStreakMultiplier, 3);
    });

    test('should_throw_a_format_exception_when_the_scoring_is_missing', () {
      // Arrange
      final json = LinesConfigJsonMother.withoutScoring();

      // Act
      LinesConfig<HexCoord> read() => mapper.fromJson(json, 'hex', hexCell);

      // Assert
      expect(read, throwsFormatException);
    });

    test('should_throw_an_argument_error_when_a_scoring_value_is_invalid', () {
      // Arrange
      final json = LinesConfigJsonMother.withScoring(pointsPerLineCell: 0);

      // Act
      LinesConfig<HexCoord> read() => mapper.fromJson(json, 'hex', hexCell);

      // Assert
      expect(read, throwsArgumentError);
    });
  });

  group('D-132', () {
    test('should_throw_a_format_exception_when_the_topology_is_missing', () {
      // Arrange
      final json = LinesConfigJsonMother.shipped();

      // Act
      LinesConfig<HexCoord> read() => mapper.fromJson(json, 'square', hexCell);

      // Assert
      expect(read, throwsFormatException);
    });

    test('should_throw_a_format_exception_when_a_cell_is_not_numbers', () {
      // Arrange
      final json = LinesConfigJsonMother.withACellThatIsNotANumber();

      // Act
      LinesConfig<HexCoord> read() => mapper.fromJson(json, 'hex', hexCell);

      // Assert
      expect(read, throwsFormatException);
    });

    test('should_throw_a_format_exception_when_a_family_is_malformed', () {
      // Arrange
      final json = LinesConfigJsonMother.withAMalformedFamily();

      // Act
      LinesConfig<HexCoord> read() => mapper.fromJson(json, 'hex', hexCell);

      // Assert
      expect(read, throwsFormatException);
    });
  });
}
