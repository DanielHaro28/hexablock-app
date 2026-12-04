import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:test/test.dart';

/// `ContinuePlayingUseCase` keeps playing after a victory that allows it
/// and saves the game (RN-COM-31, D-112).
void main() {
  group('RN-COM-31', () {
    test('should_play_again_when_the_victory_lets_the_player_go_on', () async {
      // Arrange: like reaching the target tile of Hexa Merge (RN-HM-51)
      final game = GameUseCasesTestApi()
          .givenEveryMoveWins(canKeepPlaying: true)
          .givenTheCellIsTaken(0);

      // Act
      await game.whenThePlayerKeepsPlaying();

      // Assert
      game.thenTheGameGoesOnAfterTheVictory();
    });

    test('should_refuse_when_the_victory_ends_the_game', () async {
      // Arrange
      final game = GameUseCasesTestApi()
          .givenEveryMoveWins()
          .givenTheCellIsTaken(0);

      // Act
      await game.whenThePlayerKeepsPlaying();

      // Assert
      game.thenThePlayerCannotKeepPlaying();
    });

    test('should_refuse_when_the_game_is_being_played', () async {
      // Arrange
      final game = GameUseCasesTestApi().givenTheCellIsTaken(0);

      // Act
      await game.whenThePlayerKeepsPlaying();

      // Assert
      game.thenThePlayerCannotKeepPlaying();
    });
  });

  group('D-112', () {
    test('should_save_the_game_when_the_player_keeps_playing', () async {
      // Arrange: the game was saved before the winning move
      final game = GameUseCasesTestApi()
          .givenEveryMoveWins(canKeepPlaying: true)
          .givenAnEarlierSavedGame()
          .givenTheCellIsTaken(0);

      // Act
      await game.whenThePlayerKeepsPlaying();

      // Assert: the saved game has the winning turn
      game.thenTheSavedGameIsTheCurrentOne();
    });

    test(
      'should_leave_the_saved_game_as_it_was_when_the_victory_ends_the_game',
      () async {
        // Arrange: a victory that does not let the player go on
        final game = GameUseCasesTestApi()
            .givenEveryMoveWins()
            .givenAnEarlierSavedGame()
            .givenTheCellIsTaken(0);

        // Act
        await game.whenThePlayerKeepsPlaying();

        // Assert: refused, and nothing saved
        game
          ..thenThePlayerCannotKeepPlaying()
          ..thenTheSavedGameIsTheEarlierOne();
      },
    );
  });

  group('D-37', () {
    test(
      'should_answer_before_the_save_ends_when_the_player_keeps_playing',
      () async {
        // Arrange
        final game = GameUseCasesTestApi()
            .givenEveryMoveWins(canKeepPlaying: true)
            .givenTheCellIsTaken(0)
            .givenSavingTheGameWaits();

        // Act
        await game.whenThePlayerKeepsPlaying();

        // Assert
        game.thenTheGameWentOnBeforeTheSave();
      },
    );
  });
}
