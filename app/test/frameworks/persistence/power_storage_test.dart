import 'package:flutter_test/flutter_test.dart';

import '../../support/power_storage_test_api.dart';

void main() {
  group('RN-POD-13', () {
    test(
      'should_persist_the_spend_and_move_when_the_power_turn_commits',
      () async {
        // Arrange
        final game = await PowerStorageTestApi()
            .givenASavedBoardAndAnOwnedPower();

        // Act
        await game.whenThePlayerUsesThePower();

        // Assert
        await game.thenTheSpendAndSavedMoveWereCommitted();
      },
    );

    test(
      'should_roll_back_the_spend_and_move_when_the_saved_game_write_fails',
      () async {
        // Arrange
        final game =
            await (await PowerStorageTestApi()
                    .givenASavedBoardAndAnOwnedPower())
                .givenTheNewSnapshotCannotBeWritten();

        // Act
        await game.whenThePlayerUsesThePower();

        // Assert
        await game.thenTheSpendAndMoveWereBothRolledBack();
      },
    );

    test(
      'should_preserve_previous_undo_state_when_committing_a_non_board_power',
      () async {
        // Arrange
        final game = await PowerStorageTestApi()
            .givenASavedBoardAndAnOwnedNonBoardPower();

        // Act
        await game.whenThePlayerUsesTheNonBoardPower();

        // Assert
        await game.thenTheNonBoardPowerKeptThePreviousUndoState();
      },
    );
  });
}
