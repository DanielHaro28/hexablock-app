import 'package:flutter_test/flutter_test.dart';

import '../../support/game_end_test_api.dart';

void main() {
  group('RN-COM-35 · RNF-35', () {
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
