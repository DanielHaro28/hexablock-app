import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_test_support/hexa_test_support.dart';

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

    test('should_give_the_downloaded_levels_of_the_shape_when_a_download_kept_them', () async {
      // Arrange
      final levels = BundledLevelsTestApi()
          .givenADownloadKept('hexa-sort', 'hex', [
            LevelMother.level(
              id: 'sort-hex-101',
              game: 'hexa-sort',
              shape: 'hex',
            ),
            LevelMother.level(
              id: 'sort-any-101',
              game: 'hexa-sort',
              shape: 'any',
            ),
          ], cursor: 'c1')
          .givenADownloadKept('hexa-sort', 'square', [
            LevelMother.level(
              id: 'sort-square-101',
              game: 'hexa-sort',
              shape: 'square',
            ),
          ], cursor: 'c2');

      // Act
      await levels.whenTheDownloadedLevelsAreRead('hexa-sort', 'hex');

      // Assert
      levels
        ..thenTheLevelsAre(['sort-hex-101', 'sort-any-101'])
        ..thenTheCursorIs('c1');
    });

    test('should_give_no_level_when_the_game_has_none_bundled', () async {
      // Arrange
      final levels = BundledLevelsTestApi();

      // Act
      await levels.whenTheBundledLevelsAreRead('hexa-lines', 'hex');

      // Assert
      levels.thenThereAreLevels(0);
    });
  });

  group('SEC-MOB-06', () {
    test('should_fail_when_a_file_in_the_folder_is_of_another_game', () async {
      // Arrange: a Fit level shipped in the folder of Sort.
      final levels = BundledLevelsTestApi().givenTheShippedFiles({
        'assets/levels/hexa-sort/sort-any-001.json':
            BundledLevelsTestApi.sortLevel(),
        'assets/levels/hexa-sort/fit-hex-001.json':
            BundledLevelsTestApi.sortLevel({
              'id': 'fit-hex-001',
              'gameId': 'hexa-fit',
              'topology': 'hex',
            }),
      });

      // Act
      await levels.whenTheBundledLevelsAreRead('hexa-sort', 'hex');

      // Assert
      levels.thenReadingFails();
    });

    test('should_fail_when_a_file_is_not_a_json_object', () async {
      // Arrange
      final levels = BundledLevelsTestApi().givenTheShippedFiles({
        'assets/levels/hexa-sort/sort-any-001.json': '[1, 2, 3]',
      });

      // Act
      await levels.whenTheBundledLevelsAreRead('hexa-sort', 'hex');

      // Assert
      levels.thenReadingFails();
    });

    test(
      'should_skip_the_files_of_other_games_and_other_kinds_when_reading',
      () async {
        // Arrange
        final levels = BundledLevelsTestApi().givenTheShippedFiles({
          'assets/levels/hexa-sort/sort-any-001.json':
              BundledLevelsTestApi.sortLevel(),
          'assets/levels/hexa-sort/README.txt': 'not a level',
          'assets/config/hexa-lines.json': '{}',
        });

        // Act
        await levels.whenTheBundledLevelsAreRead('hexa-sort', 'hex');

        // Assert
        levels.thenTheLevelsAre(['sort-any-001']);
      },
    );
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
