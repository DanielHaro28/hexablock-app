import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';

import '../support/sync_after_save_test_api.dart';

/// `SyncAfterSave`: a game that saved its progress asks for a sync (RF-72,
/// D-223).
void main() {
  group('D-223', () {
    test('should_ask_for_a_sync_when_the_progress_was_saved', () async {
      // Arrange
      final save = SyncAfterSaveTestApi();

      // Act
      await save.whenTheProgressIsSaved();

      // Assert
      save
        ..thenASyncWasAsked(1)
        ..thenTheSaveAnswered(const Right(1));
    });

    test('should_not_ask_for_a_sync_when_the_save_failed', () async {
      // Arrange
      const failure = PersistenceFailure();
      final save = SyncAfterSaveTestApi().givenTheSaveFails(failure);

      // Act
      await save.whenTheProgressIsSaved();

      // Assert
      save
        ..thenASyncWasAsked(0)
        ..thenTheSaveAnswered(const Left(failure));
    });
  });
}
