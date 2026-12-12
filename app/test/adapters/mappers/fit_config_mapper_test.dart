import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/adapters/mappers/fit_config_mapper.dart';

import '../../support/fit_config_json_mother.dart';

/// `FitConfigMapper.hourglassDurationOf` reads the length of the Hourglass:
/// a pure function, so it is called directly (D-176).
void main() {
  const mapper = FitConfigMapper();

  group('RN-HF-92', () {
    test('should_read_20_seconds_when_the_shipped_file_is_read', () {
      // Arrange
      final json = FitConfigJsonMother.shipped();

      // Act
      final duration = mapper.hourglassDurationOf(json);

      // Assert
      expect(duration, const Duration(seconds: 20));
    });

    test('should_read_other_seconds_when_the_file_changes_them', () {
      // Arrange
      final json = FitConfigJsonMother.withHourglassSeconds(45);

      // Act
      final duration = mapper.hourglassDurationOf(json);

      // Assert (RN-COM-04): a value of the file, not of the code
      expect(duration, const Duration(seconds: 45));
    });

    test('should_refuse_the_file_when_it_has_no_powers', () {
      // Arrange
      final json = FitConfigJsonMother.withoutPowers();

      // Act
      Duration read() => mapper.hourglassDurationOf(json);

      // Assert
      expect(read, throwsFormatException);
    });

    test('should_refuse_the_file_when_the_seconds_are_not_above_zero', () {
      // Arrange
      final zero = FitConfigJsonMother.withHourglassSeconds(0);
      final negative = FitConfigJsonMother.withHourglassSeconds(-5);

      // Act
      Duration readZero() => mapper.hourglassDurationOf(zero);
      Duration readNegative() => mapper.hourglassDurationOf(negative);

      // Assert
      expect(readZero, throwsFormatException);
      expect(readNegative, throwsFormatException);
    });

    test('should_refuse_the_file_when_the_seconds_are_not_a_whole_number', () {
      // Arrange
      final json = FitConfigJsonMother.withHourglassSeconds('20');

      // Act
      Duration read() => mapper.hourglassDurationOf(json);

      // Assert
      expect(read, throwsFormatException);
    });
  });
}
