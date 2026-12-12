import 'package:flutter_test/flutter_test.dart';

import '../../support/game_end_test_api.dart';

void main() {
  group('RN-COM-35 · RNF-35', () {
    for (final keepPlaying in [true, false]) {
      test(
        'should_preserve_the_attempt_when_another_profile_chooses_to_${keepPlaying ? 'continue' : 'leave'}',
        () async {
          // Arrange
          final game = await GameEndTestApi().givenOneTurnBeforeVictory(
            canContinue: true,
          );

          // Act
          await game.whenSwitchingBeforePayment(keepPlaying: keepPlaying);

          // Assert
          await game.thenTheAttemptRemainsUncharged();
        },
      );
    }

    for (final paid in [false, true]) {
      test(
        'should_recover_the_attempt_when_${paid ? 'paid' : 'ordinary'}_victory_fails',
        () async {
          // Arrange
          final game = await GameEndTestApi().givenOneTurnBeforeVictory();
          await game.givenRecordWriteFails();

          // Act
          await game.whenWinningAndReopening(paid: paid);

          // Assert
          await game.thenTheAttemptRemainsUncharged();
        },
      );
    }

    test(
      'should_commit_once_when_the_screen_closes_during_a_paid_win',
      () async {
        // Arrange
        final game = await GameEndTestApi().givenOneTurnBeforeVictory();

        // Act
        await game.whenWinningAndReopening(paid: true);

        // Assert
        await game.thenTheVictoryIsDurableOnce();
      },
    );
  });

  group('D-112', () {
    test(
      'should_recover_without_charging_when_a_paid_win_awaits_a_choice',
      () async {
        // Arrange
        final game = await GameEndTestApi().givenOneTurnBeforeVictory(
          canContinue: true,
        );

        // Act
        await game.whenWinningAndReopening(paid: true);

        // Assert
        await game.thenTheAttemptRemainsUncharged();
      },
    );
    test('should_charge_once_when_replacing_a_paid_win', () async {
      // Arrange
      final game = await GameEndTestApi().givenOneTurnBeforeVictory(
        canContinue: true,
      );

      // Act
      await game.whenReplacingAPaidVictory();

      // Assert
      await game.thenTheVictoryIsDurableOnce();
    });

    test('should_charge_once_when_continuing_a_paid_win', () async {
      // Arrange
      final game = await GameEndTestApi().givenOneTurnBeforeVictory(
        canContinue: true,
      );

      // Act
      await game.whenWinningAndChoosing(keepPlaying: true);

      // Assert
      await game.thenThePaidBoardWasSavedOnce();
    });
    test('should_charge_once_when_leaving_a_paid_win', () async {
      // Arrange
      final game = await GameEndTestApi().givenOneTurnBeforeVictory(
        canContinue: true,
      );

      // Act
      await game.whenWinningAndChoosing(keepPlaying: false);

      // Assert
      await game.thenTheVictoryIsDurableOnce();
    });
  });
  group('D-216', () {
    test(
      'should_preserve_the_attempt_when_the_screen_closes_during_pause',
      () async {
        // Arrange
        final game = await GameEndTestApi().givenOneTurnBeforeVictory();

        // Act
        await game.whenClosingDuringTheExitPause();

        // Assert
        await game.thenTheAttemptRemainsUncharged();
      },
    );

    test(
      'should_discard_the_game_when_leaving_again_after_a_record_warning',
      () async {
        // Arrange
        final game = await GameEndTestApi().givenOneTurnBeforeVictory();
        await game.givenRecordWriteFails();

        // Act
        await game.whenLeavingTwiceAfterAWarning();

        // Assert
        await game.thenTheBoardWasDiscarded();
      },
    );
  });

  group('RN-POD-22 · RN-COM-35', () {
    test(
      'should_roll_back_the_record_when_leaving_a_paused_rescue_fails',
      () async {
        // Arrange
        final game = await GameEndTestApi().givenOneTurnBeforeVictory(
          rescue: true,
        );
        await game.givenRemovalFails();

        // Act
        await game.whenLeavingRescueAndReopening();

        // Assert
        await game.thenTheAttemptRemainsUncharged();
      },
    );
    test(
      'should_keep_only_the_record_when_a_queued_save_precedes_final_defeat',
      () async {
        // Arrange
        final game = await GameEndTestApi().givenOneTurnBeforeVictory(
          defeat: true,
        );

        // Act
        await game.whenFinishingOverAnEarlierQueuedSave();

        // Assert
        await game.thenTheResultReplacedTheBoard();
      },
    );
  });
  group('D-112', () {
    test(
      'should_keep_the_previous_turn_when_victory_offers_to_continue',
      () async {
        // Arrange
        final game = await GameEndTestApi().givenOneTurnBeforeVictory(
          canContinue: true,
        );

        // Act
        await game.whenWinningAndReopening();

        // Assert
        await game.thenTheAttemptRemainsUncharged();
      },
    );
  });
}
