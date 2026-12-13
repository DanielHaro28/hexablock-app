import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:test/test.dart';

void main() {
  group('T-38 · GameLifecycleCoordinator', () {
    test(
      'should_preserve_saved_game_record_when_starting_new_game_over_saved',
      () async {
        // Arrange
        final api = GameLifecycleCoordinatorTestApi()
          ..givenTheRecord(100)
          ..givenASavedGameWith(score: 250);

        // Act
        await api.whenStartingANewGame();

        // Assert
        api.thenStartSucceededAndSavedRecordIs(250);
      },
    );

    test('should_warn_once_without_discard_when_first_leave_fails', () async {
      // Arrange
      final api = GameLifecycleCoordinatorTestApi()
        ..givenTheRecord(50)
        ..givenSavingRecordFails()
        ..givenLeaveFails();

      // Act
      await api.whenLeaving(activeScore: 90);

      // Assert
      api
        ..thenLeaveWasBlockedBy(const PersistenceFailure())
        ..thenDiscardWasCalled(0);
    });

    test('should_discard_on_retry_when_leave_fails_after_warning', () async {
      // Arrange
      final api = GameLifecycleCoordinatorTestApi()
        ..givenTheRecord(50)
        ..givenSavingRecordFails()
        ..givenLeaveFails()
        ..givenLeaveWarnedOnce(activeScore: 90);

      // Act
      await api.whenLeaving(activeScore: 90);

      // Assert
      api
        ..thenLeaveSucceeded()
        ..thenDiscardWasCalled(1);
    });

    test(
      'should_preserve_failure_on_retry_when_discard_command_is_absent',
      () async {
        // Arrange
        final api = GameLifecycleCoordinatorTestApi()
          ..givenTheRecord(50)
          ..givenSavingRecordFails()
          ..givenLeaveFails()
          ..givenNoDiscardCommand()
          ..givenLeaveWarnedOnce(activeScore: 90);

        // Act
        await api.whenLeaving(activeScore: 90);

        // Assert
        api
          ..thenLeaveWasBlockedBy(const PersistenceFailure())
          ..thenLeaveWasCalled(1)
          ..thenDiscardWasCalled(0);
      },
    );

    test('should_keep_current_game_when_replace_fails', () async {
      // Arrange
      final api = GameLifecycleCoordinatorTestApi()
        ..givenAnActiveGame()
        ..givenStartFails();

      // Act
      await api.whenReplacingWithANewGame(currentScore: 40);

      // Assert
      api
        ..thenReplaceFailedWith(const PersistenceFailure())
        ..thenCurrentGameRemainedPlayable();
    });

    test(
      'should_cancel_leave_without_calling_leave_game_when_session_is_inactive',
      () async {
        // Arrange
        final api = GameLifecycleCoordinatorTestApi()
          ..givenHandlesCompletion(true)
          ..givenSessionIsInactive();

        // Act
        await api.whenLeaving(activeScore: 20);

        // Assert
        api
          ..thenLeaveWasCancelled()
          ..thenLeaveWasCalled(0)
          ..thenDiscardWasCalled(0);
      },
    );
  });
}
