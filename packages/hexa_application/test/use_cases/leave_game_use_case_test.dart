import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:test/test.dart';

/// `LeaveGameUseCase` removes the saved game of the game the player leaves
/// (RN-COM-35, D-216).
void main() {
  group('RN-COM-35', () {
    test('should_remove_the_saved_game_when_the_player_leaves', () async {
      // Arrange
      final game = GameUseCasesTestApi()
          .givenTheCellIsTaken(0)
          .givenAnEarlierSavedGame();

      // Act
      await game.whenThePlayerLeaves();

      // Assert
      game.thenThereIsNoSavedGame();
    });

    test('should_not_write_it_back_when_a_save_was_waiting', () async {
      // Arrange
      final game = GameUseCasesTestApi()
          .givenTheCellIsTaken(0)
          .givenSavingTheGameWaits()
          .givenAnEarlierSavedGame();
      await game.whenThePlayerLeaves();

      // Act
      await game.whenTheWaitingSavesAreWritten();

      // Assert
      game.thenThereIsNoSavedGame();
    });
  });

  group('D-243', () {
    test(
      'should_keep_the_game_of_the_guest_when_an_account_leaves_its_own',
      () async {
        // Arrange
        final game = GameUseCasesTestApi()
            .givenAnEarlierSavedGame()
            .givenAnAccountSignsIn();

        // Act
        await game.whenThePlayerLeaves();

        // Assert
        game.thenTheGuestStillHasItsSavedGame();
      },
    );
  });

  group('T-32 · rescue exit', () {
    test(
      'should_end_rescue_without_fabricating_a_move_when_leaving_from_rescue',
      () async {
        // Arrange
        final game = await GameUseCasesTestApi()
            .givenAGameOf(1)
            .givenRescuePowers()
            .givenPowerFunds(jars: 100)
            .givenThePlayerReachedRescue();

        // Act
        await game.whenThePlayerEndsRescue();

        // Assert
        game.thenTheRescueEndedInGameOver();
      },
    );
  });
}
