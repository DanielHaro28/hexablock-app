import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:hexa_variants_test_support/hexa_variants_test_support.dart';
import 'package:hexablock_app/adapters/mappers/fit_level_mapper.dart';
import 'package:hexablock_app/adapters/mappers/level_mapper.dart';

import '../../support/level_json_mother.dart';
import '../../support/lines_config_json_mother.dart';

const _null = LevelJsonMother.explicitNull;

/// `FitLevelMapper.fromDefinition` reads the section of a Hexa Fit level
/// and directs the domain's builder (ARQ-02 §11): a pure function, so it is
/// called directly with the examples of [LevelJsonMother] (D-176, D-23).
void main() {
  FitLevel<HexCoord> read(Map<String, Object?> json) =>
      const FitLevelMapper().fromDefinition(
        const LevelMapper().fromJson(json),
        FitLevelMother.topology,
        LinesConfigJsonMother.hexCell,
      );

  group('E-HF-NIVEL', () {
    test('should_read_the_level_of_the_rules_when_it_is_the_example', () {
      // Arrange
      final json = LevelJsonMother.fitHex001();

      // Act
      final level = read(json);

      // Assert
      expect(level, FitLevelMother.level());
    });

    test('should_build_every_level_when_it_is_one_the_app_ships', () {
      // Arrange
      final files = LevelJsonMother.shippedFit();

      // Act
      final levels = [for (final json in files) read(json)];

      // Assert
      expect(
        [for (final level in levels) level.order],
        [for (var number = 1; number <= 15; number++) number],
      );
    });
  });

  group('RN-HF-14', () {
    test('should_read_the_modifier_when_a_piece_is_anchored', () {
      // Arrange
      final json = LevelJsonMother.fitHex001WithPieceA('anchored', true);

      // Act
      final level = read(json);

      // Assert
      expect(level, FitLevelMother.withAnchoredA());
    });

    test('should_read_no_modifier_when_the_flag_is_false', () {
      // Arrange
      final json = LevelJsonMother.fitHex001WithPieceA('anchored', false);

      // Act
      final level = read(json);

      // Assert
      expect(level.pieces.first.modifiers, isEmpty);
    });

    test('should_reject_the_level_when_a_turned_piece_does_not_rotate', () {
      // Arrange
      final json = LevelJsonMother.fitHex001WithPieceA('noRotate', true);

      // Act
      void act() => read(json);

      // Assert
      expect(
        act,
        throwsA(
          isA<InvalidFitLevel>().having(
            (error) => error.problem,
            'problem',
            FitLevelProblem.solutionRotated,
          ),
        ),
      );
    });

    test('should_read_a_spare_piece_when_it_has_no_solution', () {
      // Arrange
      final json = LevelJsonMother.fitHex001WithASparePiece();

      // Act
      final level = read(json);

      // Assert
      expect(level, FitLevelMother.withASparePiece());
    });
  });

  group('SEC-MOB-06', () {
    final broken = <String, Map<String, Object?>>{
      'an unknown field': LevelJsonMother.fitHex001WithVariant('seed', 1),
      'no figure': LevelJsonMother.fitHex001WithVariant('figure', null),
      'a null figure': LevelJsonMother.fitHex001WithVariant('figure', _null),
      'a repeated cell': LevelJsonMother.fitHex001WithVariant('figure', [
        [0, 0],
        [0, 0],
      ]),
      'no pieces': LevelJsonMother.fitHex001WithVariant('pieces', <Object?>[]),
      'a color off the contract': LevelJsonMother.fitHex001WithPieceA(
        'color',
        'black',
      ),
      'a long piece id': LevelJsonMother.fitHex001WithPieceA('id', 'ABCDEFGHI'),
      'an empty shape': LevelJsonMother.fitHex001WithPieceA(
        'shape',
        <Object?>[],
      ),
      'a modifier that is not a boolean': LevelJsonMother.fitHex001WithPieceA(
        'anchored',
        'yes',
      ),
      'an unknown piece field': LevelJsonMother.fitHex001WithPieceA(
        'frozen',
        true,
      ),
      'zero moves': LevelJsonMother.fitHex001WithVariant('starThresholds', {
        'moves': 0,
        'timeMs': 40000,
      }),
      'a solution that is a list': LevelJsonMother.fitHex001WithVariant(
        'solution',
        <Object?>[],
      ),
    };
    for (final MapEntry(key: what, value: json) in broken.entries) {
      test('should_refuse_the_level_when_it_has_$what', () {
        // Act
        void act() => read(json);

        // Assert
        expect(act, throwsFormatException);
      });
    }
  });
}
