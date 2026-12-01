import 'package:flutter_test/flutter_test.dart';

import '../../support/bundled_levels_test_api.dart';

void main() {
  group('RN-HS-72', () {
    test(
      'should_have_at_least_10_levels_when_hexa_sort_is_played_on_hexagons',
      () async {
        // Arrange
        final levels = BundledLevelsTestApi();

        // Act
        await levels.whenTheBundledLevelsAreRead('hexa-sort', 'hex');

        // Assert
        levels
          ..thenThereAreAtLeastLevels(10)
          ..thenEveryLevelIsOf('hexa-sort')
          ..thenNoTwoLevelsShareAnIdOrAnOrder();
      },
    );
  });

  group('RN-COM-75', () {
    test(
      'should_give_only_the_levels_of_the_shape_and_any_when_reading',
      () async {
        // Arrange
        final levels = BundledLevelsTestApi();

        // Act
        await levels.whenTheBundledLevelsAreRead('hexa-sort', 'hex');

        // Assert
        levels.thenEveryLevelIsFor({'hex', 'any'});
      },
    );

    test(
      'should_give_only_the_levels_for_any_shape_when_none_is_for_squares',
      () async {
        // Arrange: D-28 bundles six Sort levels for any shape.
        final levels = BundledLevelsTestApi();

        // Act
        await levels.whenTheBundledLevelsAreRead('hexa-sort', 'square');

        // Assert
        levels
          ..thenThereAreLevels(6)
          ..thenEveryLevelIsFor({'any'});
      },
    );

    test('should_give_no_level_when_the_game_has_none_bundled', () async {
      // Arrange
      final levels = BundledLevelsTestApi();

      // Act
      await levels.whenTheBundledLevelsAreRead('hexa-lines', 'hex');

      // Assert
      levels.thenThereAreLevels(0);
    });
  });

  group('RN-HS-12', () {
    test('should_be_valid_levels_when_hexa_sort_ships_them', () async {
      // Arrange
      final levels = BundledLevelsTestApi();

      // Act
      await levels.whenTheBundledLevelsAreRead('hexa-sort', 'hex');

      // Assert
      levels.thenEveryLevelIsAValidSortLevelOnHexagons();
    });
  });
}
