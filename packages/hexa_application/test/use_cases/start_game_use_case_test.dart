import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:test/test.dart';

void main() {
  group('D-124', () {
    test(
      'should_create_a_session_with_the_options_when_starting_anew',
      () async {
        // Arrange: the options name a level, so the game shows they arrived
        final game = GameUseCasesTestApi().givenTheLevels({
          'lvl-001': 3,
          'lvl-002': 5,
        });

        // Act
        await game.whenANewGameStarts(level: 'lvl-002');

        // Assert
        game
          ..thenTheGameIsAtLevel('lvl-002')
          ..thenTheGameIsBeingPlayed();
      },
    );
  });

  group('RN-COM-35', () {
    test('should_delete_the_saved_game_when_a_new_game_starts', () async {
      // Arrange: a game one move in was saved
      final game = GameUseCasesTestApi()
          .givenTheCellIsTaken(0)
          .givenAnEarlierSavedGame();

      // Act
      await game.whenANewGameStarts();

      // Assert
      game.thenThereIsNoSavedGame();
    });
  });

  group('RN-COM-35', () {
    test(
      'should_keep_the_saved_game_when_the_new_game_cannot_be_created',
      () async {
        // Arrange
        final game = GameUseCasesTestApi()
            .givenTheCellIsTaken(0)
            .givenAnEarlierSavedGame()
            .givenNewGamesCannotBeCreated();

        // Act
        await game.whenANewGameStarts();

        // Assert
        game
          ..thenStartingFails()
          ..thenTheSavedGameIsTheEarlierOne();
      },
    );
  });

  group('RN-COM-34', () {
    test(
      'should_continue_the_saved_game_paused_when_asked_to_continue',
      () async {
        // Arrange: a game one move in was saved
        final game = GameUseCasesTestApi()
            .givenTheCellIsTaken(0)
            .givenAnEarlierSavedGame();

        // Act
        await game.whenTheSavedGameIsContinued();

        // Assert
        game
          ..thenTheGameGoesOnFromTheSavedOne()
          ..thenTheGameIsPaused();
      },
    );

    test(
      'should_return_a_rule_failure_when_there_is_no_game_to_continue',
      () async {
        // Arrange
        final game = GameUseCasesTestApi();

        // Act
        await game.whenTheSavedGameIsContinued();

        // Assert
        game.thenThereIsNoGameToContinue();
      },
    );
  });
}
