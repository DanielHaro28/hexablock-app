import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';

import '../support/sync_after_import_test_api.dart';

/// `SyncAfterImport`: what the guest played and the account took is sent
/// right after the import (RN-COM-88, RN-COM-86).
void main() {
  group('RN-COM-88', () {
    test(
      'should_ask_for_a_sync_when_the_import_left_something_to_send',
      () async {
        // Arrange
        final import = SyncAfterImportTestApi().givenTheImportTakes(
          2,
          saved: 1,
        );

        // Act
        await import.whenTheGuestProgressIsImported();

        // Assert
        import
          ..thenASyncWasAsked(1)
          ..thenTheImportAnswered(const Right(GuestImport(taken: 2, saved: 1)));
      },
    );

    test('should_not_ask_for_a_sync_when_the_import_took_nothing', () async {
      // Arrange
      final import = SyncAfterImportTestApi().givenTheImportTakes(0, saved: 0);

      // Act
      await import.whenTheGuestProgressIsImported();

      // Assert
      import
        ..thenASyncWasAsked(0)
        ..thenTheImportAnswered(const Right(GuestImport.nothing));
    });

    test('should_not_ask_for_a_sync_when_the_account_already_beat_everything'
        '_the_import_took', () async {
      // Arrange
      final import = SyncAfterImportTestApi().givenTheImportTakes(2, saved: 0);

      // Act
      await import.whenTheGuestProgressIsImported();

      // Assert
      import
        ..thenASyncWasAsked(0)
        ..thenTheImportAnswered(const Right(GuestImport(taken: 2, saved: 0)));
    });

    test('should_not_ask_for_a_sync_when_the_import_failed', () async {
      // Arrange
      const failure = SessionFailure(expired: true);
      final import = SyncAfterImportTestApi().givenTheImportFails(failure);

      // Act
      await import.whenTheGuestProgressIsImported();

      // Assert
      import
        ..thenASyncWasAsked(0)
        ..thenTheImportAnswered(const Left(failure));
    });
  });
}
