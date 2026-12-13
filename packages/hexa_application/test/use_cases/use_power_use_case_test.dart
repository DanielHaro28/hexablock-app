import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:test/test.dart';

void main() {
  group('D-243', () {
    test('should_refuse_a_power_when_another_profile_takes_over', () async {
      // Arrange
      final game = await GameUseCasesTestApi()
          .givenAGameOf(2)
          .givenRescuePowers()
          .givenTheCellIsTaken(0)
          .givenPowerFunds(units: 1)
          .givenTheGameStarted();
      game.givenAnAccountSignsIn();

      // Act
      await game.whenThePlayerUsesPower();

      // Assert
      await game.thenNeitherPlayerSpentAPower();
    });
  });

  group('E-POD-1', () {
    test(
      'should_spend_inventory_then_honey_when_using_the_same_power',
      () async {
        // Arrange
        final game = GameUseCasesTestApi()
            .givenAGameOf(4)
            .givenRescuePowers(limit: 3)
            .givenTheCellIsTaken(0)
            .givenTheCellIsTaken(1)
            .givenTheCellIsTaken(2)
            .givenPowerFunds(jars: 40, units: 1);

        // Act
        await game.whenThePlayerTriesThreePowers();

        // Assert
        await game.thenInventoryWasSpentBeforeHoney();
      },
    );
  });

  group('E-POD-3', () {
    test('should_return_to_play_when_an_owned_rescue_power_is_used', () async {
      // Arrange
      final game = await GameUseCasesTestApi()
          .givenAGameOf(1)
          .givenRescuePowers()
          .givenPowerFunds(units: 1)
          .givenThePlayerIsOfferedRescue();

      // Act
      await game.whenThePlayerUsesPower();

      // Assert
      game.thenThePowerRestoredPlay();
    });

    test('should_end_directly_when_no_rescue_power_is_affordable', () async {
      // Arrange
      final game = GameUseCasesTestApi()
          .givenAGameOf(1)
          .givenRescuePowers()
          .givenPowerFunds(jars: 5);

      // Act
      await game.whenThePlayerPlays(0);

      // Assert
      game
        ..thenTheGameEndedDirectly()
        ..thenThereIsNoSavedGame();
    });

    test('should_end_when_the_last_rescue_does_not_restore_play', () async {
      // Arrange
      final game = await GameUseCasesTestApi()
          .givenAGameOf(1)
          .givenRescuePowers()
          .givenTheLastRescueOnlyWaits()
          .givenThePlayerIsOfferedRescue();

      // Act
      await game.whenThePlayerUsesTheLastRescue();

      // Assert
      await game.thenTheLastRescueWasSpentAndTheGameEnded();
    });

    test('should_end_when_the_player_leaves_an_offered_rescue', () async {
      // Arrange
      final game = await GameUseCasesTestApi()
          .givenAGameOf(1)
          .givenRescuePowers()
          .givenPowerFunds(units: 1)
          .givenThePlayerIsOfferedRescue();

      // Act
      await game.whenThePlayerLeaves();

      // Assert
      game
        ..thenTheRescueEnded()
        ..thenThereIsNoSavedGame();
    });
  });

  group('RN-POD-13', () {
    test(
      'should_leave_the_wallet_untouched_when_the_target_is_invalid',
      () async {
        // Arrange
        final game = GameUseCasesTestApi().givenRescuePowers().givenPowerFunds(
          units: 1,
        );

        // Act
        await game.whenThePlayerUsesPower();

        // Assert
        await game.thenTheInvalidPowerWasFree();
      },
    );

    test(
      'should_leave_the_board_untouched_when_the_spend_cannot_be_written',
      () async {
        // Arrange
        final game = GameUseCasesTestApi()
            .givenRescuePowers()
            .givenTheCellIsTaken(0)
            .givenPowerFunds(units: 1)
            .givenTheSpendCannotBeWritten();

        // Act
        await game.whenThePlayerUsesPower();

        // Assert
        await game.thenThePowerDidNotCommit();
      },
    );

    test(
      'should_leave_the_wallet_untouched_when_the_power_turn_throws',
      () async {
        // Arrange
        final game = GameUseCasesTestApi()
            .givenRescuePowers()
            .givenTheCellIsTaken(0)
            .givenPowerFunds(units: 1)
            .givenThePowerTurnThrows();

        // Act
        await game.whenThePlayerUsesPower();

        // Assert
        await game.thenThePowerDidNotCommit();
      },
    );
  });

  group('RN-POD-12', () {
    for (final units in [0, 1]) {
      test(
        'should_keep_the_spend_and_use_when_undone_with_${units}_units',
        () async {
          // Arrange
          final game = await GameUseCasesTestApi()
              .givenRescuePowers()
              .givenTheGameCanUndo()
              .givenPowerFunds(jars: 40, units: units)
              .givenThePlayerUsedAPaidPower();

          // Act
          await game.whenThePlayerUndoes();

          // Assert
          await game.thenUndoKeptThePowerSpend(jars: units == 0 ? 35 : 0);
        },
      );
    }
  });

  group('RN-ECO-37', () {
    test('should_refuse_a_power_when_playing_without_saving', () async {
      // Arrange
      final game = GameUseCasesTestApi()
          .givenRescuePowers()
          .givenTheCellIsTaken(0)
          .givenPowerFunds(units: 1)
          .givenTheGameDoesNotSave();

      // Act
      await game.whenThePlayerUsesPower();

      // Assert
      await game.thenThePowerWasBlockedWithoutSaving();
    });
  });
}
