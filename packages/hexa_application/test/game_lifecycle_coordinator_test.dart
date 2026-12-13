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

    test(
      'should_warn_once_then_discard_on_retry_when_leave_fails_twice',
      () async {
        // Arrange
        final api = GameLifecycleCoordinatorTestApi()
          ..givenTheRecord(50)
          ..givenSavingRecordFails()
          ..givenLeaveFails();

        // Act 1: first leave fails on saving record -> warn once
        await api.whenLeaving(activeScore: 90);

        // Assert 1
        api
          ..thenLeaveWasBlockedBy(const PersistenceFailure())
          ..thenDiscardWasCalled(0);

        // Act 2: retry leave -> normal removal fails, discard succeeds
        await api.whenLeaving(activeScore: 90);

        // Assert 2
        api
          ..thenLeaveSucceeded()
          ..thenDiscardWasCalled(1);
      },
    );

    test(
      'should_keep_current_game_when_replace_fails',
      () async {
        // Arrange
        final api = GameLifecycleCoordinatorTestApi()..givenStartFails();

        // Act
        await api.whenReplacingWithANewGame(currentScore: 40);

        // Assert
        api.thenReplaceFailedWith(const PersistenceFailure());
      },
    );
  });
}
