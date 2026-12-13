// Reference test of the course test architecture (D-176,
// ESTRATEGIA-PRUEBAS §5.1): the test only says what happens, and
// GameUseCasesTestApi builds the game, the use case and their doubles.
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:test/test.dart';

void main() {
  group('RN-COM-33', () {
    test(
      'should_save_the_snapshot_when_the_game_goes_on_after_the_turn',
      () async {
        // Arrange
        final game = GameUseCasesTestApi().givenAGameOf(3);

        // Act
        await game.whenThePlayerPlays(0);

        // Assert
        game
          ..thenTheMoveIsAccepted()
          ..thenTheSavedGameIsTheCurrentOne();
      },
    );
  });

  group('RN-POD-22', () {
    test('should_save_the_rescue_offer_when_the_last_cell_is_filled', () async {
      // Arrange
      final game = GameUseCasesTestApi()
          .givenAGameOf(1)
          .givenRescuePowers()
          .givenPowerFunds(units: 1);

      // Act
      await game.whenThePlayerPlays(0);

      // Assert
      game
        ..thenTheSavedGameIsTheCurrentOne()
        ..thenTheSavedGameOffersRescue();
    });
  });

  group('RN-COM-35', () {
    test('should_delete_the_saved_game_when_the_turn_ends_the_game', () async {
      // Arrange: one cell, so the first move fills the board (defeat)
      final game = GameUseCasesTestApi()
          .givenAGameOf(1)
          .givenAnEarlierSavedGame();

      // Act
      await game.whenThePlayerPlays(0);

      // Assert
      game
        ..thenTheGameIsLost()
        ..thenThereIsNoSavedGame();
    });

    test('should_delete_the_saved_game_when_the_turn_wins_for_good', () async {
      // Arrange
      final game = GameUseCasesTestApi()
          .givenEveryMoveWins()
          .givenAnEarlierSavedGame();

      // Act
      await game.whenThePlayerPlays(0);

      // Assert
      game.thenThereIsNoSavedGame();
    });
  });

  group('D-112', () {
    test(
      'should_neither_save_nor_delete_when_the_player_may_keep_playing',
      () async {
        // Arrange
        final game = GameUseCasesTestApi()
            .givenEveryMoveWins(canKeepPlaying: true)
            .givenAnEarlierSavedGame();

        // Act
        await game.whenThePlayerPlays(0);

        // Assert
        game.thenTheSavedGameIsTheEarlierOne();
      },
    );
  });

  group('RN-COM-21', () {
    test('should_save_nothing_when_the_move_is_rejected', () async {
      // Arrange: the game was saved before the cell was taken
      final game = GameUseCasesTestApi()
          .givenAnEarlierSavedGame()
          .givenTheCellIsTaken(1);

      // Act
      await game.whenThePlayerPlays(1);

      // Assert
      game
        ..thenTheMoveIsRejectedBecauseTheCellIsTaken(1)
        ..thenTheSavedGameIsTheEarlierOne();
    });
  });

  group('D-243', () {
    test('should_save_the_game_for_the_account_when_it_is_active', () async {
      // Arrange
      final game = GameUseCasesTestApi().givenAnAccountSignsIn();

      // Act
      await game.whenThePlayerPlays(0);

      // Assert
      game
        ..thenTheSavedGameIsTheCurrentOne()
        ..thenTheGuestHasNoSavedGame();
    });

    test('should_save_the_game_for_the_profile_that_started_it_when_another_signed_in', () async {
      // Arrange
      final game = (await GameUseCasesTestApi().givenTheGameStarted())
          .givenAnAccountSignsIn();

      // Act
      await game.whenThePlayerPlays(0);

      // Assert
      game.thenTheGuestStillHasItsSavedGame();
    });

    test(
      'should_offer_rescue_when_the_profile_that_started_the_game_can_pay',
      () async {
        // Arrange
        final game =
            (await GameUseCasesTestApi()
                    .givenAGameOf(1)
                    .givenRescuePowers()
                    .givenPowerFunds(units: 1)
                    .givenTheGameStarted())
                .givenAnAccountSignsIn();

        // Act
        await game.whenThePlayerPlays(0);

        // Assert
        game.thenTheGuestIsOfferedRescue();
      },
    );
  });
}
