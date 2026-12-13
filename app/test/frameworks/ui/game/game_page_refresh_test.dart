import 'package:flutter_test/flutter_test.dart';

import '../../../support/game_page_driver.dart';

void main() {
  group('T-34 · GamePage refresh deduplication', () {
    testWidgets(
      'should_not_replay_event_sound_when_paused_and_resumed_after_a_move',
      (tester) async {
        // Arrange
        final driver = GamePageDriver(tester);
        await driver.givenTheGameOpenedAfterAMove();

        // Act
        await driver.whenPausedAndResumedWithSameBatch();

        // Assert
        driver.thenOnlyTheMoveSoundPlayedOnce();
      },
    );

    testWidgets(
      'should_not_replay_victory_sound_when_victory_state_refreshes',
      (tester) async {
        // Arrange
        final driver = GamePageDriver(tester);
        await driver.givenTheGameWon();

        // Act
        await driver.whenVictoryRefreshesWithSameBatch();

        // Assert
        driver.thenOnlyTheVictorySoundPlayedOnce();
      },
    );

    testWidgets(
      'should_not_replay_defeat_sound_when_defeat_state_refreshes',
      (tester) async {
        // Arrange
        final driver = GamePageDriver(tester);
        await driver.givenTheGameLost();

        // Act
        await driver.whenDefeatRefreshesWithSameBatch();

        // Assert
        driver.thenOnlyTheDefeatSoundPlayedOnce();
      },
    );
  });
}
