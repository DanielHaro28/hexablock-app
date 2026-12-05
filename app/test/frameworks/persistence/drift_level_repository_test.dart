import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_test_support/hexa_test_support.dart';

import '../../support/downloaded_levels_test_api.dart';
import '../../support/level_json_mother.dart';

/// `DriftLevelRepository` gives the bundled levels and keeps the downloaded
/// ones with the cursor of each game and shape (ARQ-04 §5, D-201, D-202).
void main() {
  group('RN-COM-75', () {
    test(
      'should_give_the_downloaded_levels_of_the_shape_and_any_when_reading',
      () async {
        // Arrange
        final levels = DownloadedLevelsTestApi()
            .givenADownloadKept('hexa-sort', 'hex', [
              LevelMother.level(
                id: 'sort-hex-101',
                order: 2,
                game: 'hexa-sort',
                shape: 'hex',
              ),
              LevelMother.level(
                id: 'sort-any-101',
                order: 1,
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
        levels.thenTheLevelsAre(['sort-any-101', 'sort-hex-101']);
      },
    );

    test('should_give_the_cursor_of_the_shape_when_reading', () async {
      // Arrange
      final levels = DownloadedLevelsTestApi()
          .givenADownloadKept('hexa-sort', 'hex', [
            LevelMother.level(
              id: 'sort-hex-101',
              game: 'hexa-sort',
              shape: 'hex',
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
      await levels.whenTheDownloadedLevelsAreRead('hexa-sort', 'square');

      // Assert
      levels.thenTheCursorIs('c2');
    });

    test('should_give_the_bundled_levels_when_reading_them', () async {
      // Arrange: D-28 bundles six Sort levels for any shape.
      final levels = DownloadedLevelsTestApi();

      // Act
      await levels.whenTheBundledLevelsAreRead('hexa-sort', 'square');

      // Assert
      levels.thenThereAreLevels(6);
    });

    test(
      'should_refuse_the_download_when_a_level_is_of_another_shape',
      () async {
        // Arrange
        final levels = DownloadedLevelsTestApi();

        // Act
        await levels.whenADownloadKeeps('hexa-sort', 'hex', [
          LevelMother.level(
            id: 'sort-hex-101',
            game: 'hexa-sort',
            shape: 'hex',
          ),
          LevelMother.level(
            id: 'sort-square-101',
            game: 'hexa-sort',
            shape: 'square',
          ),
        ], cursor: 'c1');

        // Assert
        levels.thenItIsRefused();
        await levels.thenTheDeviceKeeps('hexa-sort', 'hex', [], cursor: null);
      },
    );
  });

  group('RN-COM-77', () {
    test('should_give_no_cursor_when_the_shape_never_downloaded', () async {
      // Arrange
      final levels = DownloadedLevelsTestApi();

      // Act
      await levels.whenTheDownloadedLevelsAreRead('hexa-sort', 'hex');

      // Assert
      levels
        ..thenTheLevelsAre([])
        ..thenTheCursorIs(null);
    });

    test(
      'should_keep_the_cursor_of_the_last_page_when_two_were_kept',
      () async {
        // Arrange
        final levels = DownloadedLevelsTestApi().givenADownloadKept(
          'hexa-sort',
          'hex',
          [
            LevelMother.level(
              id: 'sort-hex-101',
              game: 'hexa-sort',
              shape: 'hex',
            ),
          ],
          cursor: 'c1',
        );

        // Act
        await levels.whenADownloadKeeps('hexa-sort', 'hex', [
          LevelMother.level(
            id: 'sort-hex-102',
            order: 2,
            game: 'hexa-sort',
            shape: 'hex',
          ),
        ], cursor: 'c2');

        // Assert
        await levels.thenTheDeviceKeeps('hexa-sort', 'hex', [
          'sort-hex-101',
          'sort-hex-102',
        ], cursor: 'c2');
      },
    );
  });

  group('RN-COM-72', () {
    test('should_replace_the_level_when_a_newer_version_is_kept', () async {
      // Arrange
      final levels = DownloadedLevelsTestApi().givenADownloadKept(
        'hexa-sort',
        'hex',
        [
          LevelMother.level(
            id: 'sort-hex-101',
            game: 'hexa-sort',
            shape: 'hex',
          ),
        ],
        cursor: 'c1',
      );
      final newer = LevelMother.level(
        id: 'sort-hex-101',
        order: 5,
        version: 2,
        game: 'hexa-sort',
        shape: 'hex',
      );

      // Act
      await levels.whenADownloadKeeps('hexa-sort', 'hex', [
        newer,
      ], cursor: 'c2');

      // Assert
      await levels.thenTheDeviceKeepsTheLevels('hexa-sort', 'hex', [newer]);
    });
  });

  group('D-201', () {
    test(
      'should_keep_neither_the_levels_nor_the_cursor_when_the_cursor_fails',
      () async {
        // Arrange
        final levels = DownloadedLevelsTestApi()
            .givenTheDatabaseRejectsTheCursor();

        // Act
        await levels.whenADownloadKeeps('hexa-sort', 'hex', [
          LevelMother.level(
            id: 'sort-hex-101',
            game: 'hexa-sort',
            shape: 'hex',
          ),
        ], cursor: 'c1');

        // Assert
        levels.thenItFailsWithAPersistenceException();
        await levels.thenTheDeviceKeeps('hexa-sort', 'hex', [], cursor: null);
      },
    );
  });

  group('D-202', () {
    test('should_read_the_level_it_kept_when_a_download_kept_it', () async {
      // Arrange
      final kept = LevelJsonMother.sortHex007Level();
      final levels = DownloadedLevelsTestApi().givenADownloadKept(
        'hexa-sort',
        'hex',
        [kept],
        cursor: 'c1',
      );

      // Act
      await levels.whenTheDownloadedLevelsAreRead('hexa-sort', 'hex');

      // Assert
      levels.thenTheLevelsReadAre([kept]);
    });

    test(
      'should_keep_the_downloaded_levels_when_the_app_is_reopened',
      () async {
        // Arrange
        final levels = DownloadedLevelsTestApi().givenADownloadKept(
          'hexa-sort',
          'hex',
          [
            LevelMother.level(
              id: 'sort-hex-101',
              game: 'hexa-sort',
              shape: 'hex',
            ),
          ],
          cursor: 'c1',
        );

        // Act
        await levels.whenTheAppIsReopened();

        // Assert
        await levels.thenTheDeviceKeeps('hexa-sort', 'hex', [
          'sort-hex-101',
        ], cursor: 'c1');
      },
    );
  });

  group('SEC-MOB-06', () {
    test('should_skip_a_kept_level_when_it_is_broken', () async {
      // Arrange
      final levels = DownloadedLevelsTestApi()
          .givenADownloadKept('hexa-sort', 'hex', [
            LevelMother.level(
              id: 'sort-hex-101',
              game: 'hexa-sort',
              shape: 'hex',
            ),
            LevelMother.level(
              id: 'sort-hex-102',
              game: 'hexa-sort',
              shape: 'hex',
            ),
          ], cursor: 'c1')
          .givenTheKeptLevelIsBroken('sort-hex-101');

      // Act
      await levels.whenTheDownloadedLevelsAreRead('hexa-sort', 'hex');

      // Assert
      levels.thenTheLevelsAre(['sort-hex-102']);
    });

    test('should_skip_a_kept_level_when_its_columns_say_another_shape_than_its_json', () async {
      // Arrange: the query finds it among the levels for any shape.
      final levels = DownloadedLevelsTestApi()
          .givenADownloadKept('hexa-sort', 'hex', [
            LevelMother.level(
              id: 'sort-hex-101',
              game: 'hexa-sort',
              shape: 'hex',
            ),
            LevelMother.level(
              id: 'sort-hex-102',
              game: 'hexa-sort',
              shape: 'hex',
            ),
          ], cursor: 'c1')
          .givenTheKeptLevelMovedTo('sort-hex-101', 'any');

      // Act
      await levels.whenTheDownloadedLevelsAreRead('hexa-sort', 'square');

      // Assert
      levels.thenTheLevelsAre([]);
    });

    test('should_skip_a_kept_level_when_its_columns_say_another_order_than_its_json', () async {
      // Arrange
      final levels = DownloadedLevelsTestApi()
          .givenADownloadKept('hexa-sort', 'hex', [
            LevelMother.level(
              id: 'sort-hex-101',
              game: 'hexa-sort',
              shape: 'hex',
            ),
            LevelMother.level(
              id: 'sort-hex-102',
              game: 'hexa-sort',
              shape: 'hex',
            ),
          ], cursor: 'c1')
          .givenTheKeptLevelRenumbered('sort-hex-101', order: 9, version: 1);

      // Act
      await levels.whenTheDownloadedLevelsAreRead('hexa-sort', 'hex');

      // Assert
      levels.thenTheLevelsAre(['sort-hex-102']);
    });

    test('should_skip_a_kept_level_when_its_columns_say_another_version_than_its_json', () async {
      // Arrange
      final levels = DownloadedLevelsTestApi()
          .givenADownloadKept('hexa-sort', 'hex', [
            LevelMother.level(
              id: 'sort-hex-101',
              game: 'hexa-sort',
              shape: 'hex',
            ),
            LevelMother.level(
              id: 'sort-hex-102',
              game: 'hexa-sort',
              shape: 'hex',
            ),
          ], cursor: 'c1')
          .givenTheKeptLevelRenumbered('sort-hex-101', order: 1, version: 3);

      // Act
      await levels.whenTheDownloadedLevelsAreRead('hexa-sort', 'hex');

      // Assert
      levels.thenTheLevelsAre(['sort-hex-102']);
    });
  });

  group('D-39', () {
    test(
      'should_fail_with_a_persistence_exception_when_the_database_is_broken',
      () async {
        // Arrange
        final levels = DownloadedLevelsTestApi().givenTheDatabaseIsBroken();

        // Act
        await levels.whenTheDownloadedLevelsAreRead('hexa-sort', 'hex');

        // Assert
        levels.thenItFailsWithAPersistenceException();
      },
    );
  });
}
