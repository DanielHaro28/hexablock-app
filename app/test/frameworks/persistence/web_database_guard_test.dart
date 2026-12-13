import 'package:flutter_test/flutter_test.dart';

import '../../support/web_database_guard_test_api.dart';

void main() {
  group('WEB-01 · Drift web storage guard', () {
    test(
      'should_throw_persistence_exception_when_web_storage_is_in_memory',
      () {
        // Arrange
        final guard = WebDatabaseGuardTestApi();

        // Act
        guard.whenCheckingInMemoryStorage();

        // Assert
        guard.thenItRejectedWithPersistenceException();
      },
    );

    for (final backend in WebDatabaseGuardTestApi.persistentBackends) {
      test('should_allow_storage_when_web_storage_is_$backend', () {
        // Arrange
        final guard = WebDatabaseGuardTestApi();

        // Act
        guard.whenCheckingPersistentStorage(backend);

        // Assert
        guard.thenItAllowedStorage();
      });
    }

    test(
      'should_use_relative_base_uris_when_building_web_database_options',
      () {
        // Arrange
        final guard = WebDatabaseGuardTestApi();

        // Act
        guard.whenBuildingWebOptions();

        // Assert
        guard
          ..thenItAllowedStorage()
          ..thenResourceUrisAreRelative();
      },
    );

    test(
      'should_reject_in_memory_storage_when_web_database_options_onResult_runs',
      () {
        // Arrange
        final guard = WebDatabaseGuardTestApi();

        // Act
        guard.whenBuildingWebOptions(inMemory: true);

        // Assert
        guard.thenItRejectedWithPersistenceException();
      },
    );
  });
}
