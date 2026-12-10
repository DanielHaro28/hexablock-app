import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_test_support/hexa_test_support.dart';

import '../../support/database_migration_test_api.dart';

/// An update of the app migrates the database of the version before it
/// without losing what the device kept (ARQ-04 §6, RNF-35).
void main() {
  group('ARQ-04 §6', () {
    test(
      'should_have_the_current_schema_when_a_version_1_database_is_updated',
      () async {
        // Arrange
        final database = DatabaseMigrationTestApi();

        // Act
        await database.whenTheAppIsUpdated();

        // Assert
        database.thenTheSchemaIsTheCurrentOne();
      },
    );
  });

  group('RNF-35', () {
    test(
      'should_keep_the_progress_when_a_version_1_database_is_updated',
      () async {
        // Arrange
        final database = DatabaseMigrationTestApi().givenTheGuestHasARecord(
          'hexa-lines',
          'hex',
          1240,
        );

        // Act
        await database.whenTheAppIsUpdated();

        // Assert
        await database.thenTheGuestKeepsTheRecord('hexa-lines', 'hex', 1240);
      },
    );
  });

  group('D-202', () {
    test('should_keep_the_downloaded_levels_and_cursor_when_a_version_1_database_is_updated', () async {
      // Arrange
      final database = DatabaseMigrationTestApi().givenADownloadKept(
        'hex',
        LevelMother.level(id: 'sort-hex-101', game: 'hexa-sort', shape: 'hex'),
        cursor: 'c1',
      );

      // Act
      await database.whenTheAppIsUpdated();

      // Assert
      await database.thenTheDeviceKeeps('hexa-sort', 'hex', [
        'sort-hex-101',
      ], cursor: 'c1');
    });
  });

  group('D-263', () {
    test(
      'should_have_the_current_schema_when_a_version_2_database_is_updated',
      () async {
        // Arrange
        final database = DatabaseMigrationTestApi().givenADatabaseOfVersion2();

        // Act
        await database.whenTheAppIsUpdated();

        // Assert
        database.thenTheSchemaIsTheCurrentOne();
      },
    );

    test(
      'should_start_without_spends_when_a_version_2_database_is_updated',
      () async {
        // Arrange
        final database = DatabaseMigrationTestApi().givenADatabaseOfVersion2();

        // Act
        await database.whenTheAppIsUpdated();

        // Assert
        await database.thenTheGuestHasNoSpendsYet();
      },
    );
  });
}
