import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:hexablock_app/adapters/mappers/sort_scoring_mapper.dart';

import '../../support/sort_config_json_mother.dart';

/// `SortScoringMapper.scoringOf` reads the scoring values of Hexa Sort: a
/// pure function, so it is called directly (D-176).
void main() {
  const mapper = SortScoringMapper();

  group('RNF-11', () {
    test('should_read_the_values_of_d_12_when_the_shipped_file_is_read', () {
      // Arrange
      final json = SortConfigJsonMother.shipped();

      // Act
      final scoring = mapper.scoringOf(json);

      // Assert: RN-HS-60.
      expect(scoring.pointsPerTile, 1);
      expect(scoring.pointsPerGoal, 100);
    });

    test('should_read_other_values_when_the_file_changes_them', () {
      // Arrange
      final json = SortConfigJsonMother.withScoring(
        pointsPerTile: 2,
        pointsPerGoal: 50,
      );

      // Act
      final scoring = mapper.scoringOf(json);

      // Assert
      expect(scoring.pointsPerTile, 2);
      expect(scoring.pointsPerGoal, 50);
    });

    test('should_throw_a_format_exception_when_the_scoring_is_missing', () {
      // Arrange
      final json = SortConfigJsonMother.withoutScoring();

      // Act
      SortScoringConfig read() => mapper.scoringOf(json);

      // Assert
      expect(read, throwsFormatException);
    });

    test('should_throw_a_format_exception_when_a_value_is_not_a_number', () {
      // Arrange
      final json = SortConfigJsonMother.withPointsPerGoalThatAreNotANumber();

      // Act
      SortScoringConfig read() => mapper.scoringOf(json);

      // Assert
      expect(read, throwsFormatException);
    });

    test('should_throw_an_argument_error_when_a_value_is_not_positive', () {
      // Arrange
      final json = SortConfigJsonMother.withScoring(pointsPerGoal: 0);

      // Act
      SortScoringConfig read() => mapper.scoringOf(json);

      // Assert
      expect(read, throwsArgumentError);
    });
  });
}
